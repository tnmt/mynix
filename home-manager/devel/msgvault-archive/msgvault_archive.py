"""msgvault のメールを wallabag にアーカイブする。

ルール (rules.toml) ごとに msgvault を検索し、メール HTML を本文として wallabag に登録する。
LLM を介さない決定的な処理で、メール本文は wallabag に渡す以外に使わない。
ログには本文・件名・送信者を出さない (メッセージ ID と結果のみ)。
"""

import argparse
import datetime
import html
import html.parser
import http.client
import json
import os
import re
import subprocess
import sys
import tomllib
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

USER_AGENT = "msgvault-archive"
MAX_HOPS = 5
MAX_FAILURES = 3
# 数時間の障害でメールを取りこぼさないよう、回数に加えて経過日数も打ち切りの条件にする
GIVE_UP_AFTER = datetime.timedelta(days=7)
SEARCH_PAGE = 100
SEARCH_MAX_PAGES = 50
MAX_CONTENT_BYTES = 5 * 1024 * 1024
PAGE_READ_BYTES = 512 * 1024
HTTP_TIMEOUT = 20


class ArchiveError(Exception):
    pass


def config_dir():
    return Path(os.environ.get("XDG_CONFIG_HOME", Path.home() / ".config"))


def state_dir():
    return Path(os.environ.get("XDG_STATE_HOME", Path.home() / ".local/state"))


# ---- ルール ----------------------------------------------------------------


def load_rules(path):
    with open(path, "rb") as f:
        data = tomllib.load(f)
    rules = []
    for r in data.get("rule", []):
        for key in ("name", "query", "since", "url_pattern", "resolve_hosts"):
            if key not in r:
                raise ArchiveError(f"rule is missing '{key}': {r.get('name', '?')}")
        rules.append(
            {
                "name": r["name"],
                "query": r["query"],
                # 初回に全件を取り込まないよう、起点の日付を必須にする
                "since": r["since"],
                "url_pattern": re.compile(r["url_pattern"]),
                "resolve_hosts": set(r["resolve_hosts"]),
                "strip_query": r.get("strip_query", True),
                "exists_queries": r.get("exists_queries", []),
                "title": r.get("title", "page"),
                "tags": r.get("tags", []),
                "archive": r.get("archive", False),
                "max_per_run": r.get("max_per_run", 10),
            }
        )
    return rules


# ---- 処理済みの記録 ----------------------------------------------------------


class State:
    def __init__(self, path):
        self.path = Path(path)
        self.data = {"done": {}, "skipped": {}, "failed": {}}
        if self.path.exists():
            self.data.update(json.loads(self.path.read_text()))

    def seen(self, key):
        return key in self.data["done"] or key in self.data["skipped"]

    def mark_done(self, key, entry_id):
        self.data["done"][key] = {"entry": entry_id, "at": now()}
        self.data["failed"].pop(key, None)

    def mark_failed(self, key, error):
        prev = self.data["failed"].get(key, {})
        n = prev.get("count", 0) + 1
        first = prev.get("first") or prev.get("at") or now()
        self.data["failed"][key] = {"count": n, "error": error, "first": first, "at": now()}
        age = datetime.datetime.now().astimezone() - datetime.datetime.fromisoformat(first)
        if n >= MAX_FAILURES and age >= GIVE_UP_AFTER:
            self.mark_skipped(key, f"gave up after {n} failures: {error}")

    def mark_skipped(self, key, reason):
        self.data["skipped"][key] = {"reason": reason, "at": now()}

    def retry(self):
        # 登録済みだったメールは戻さない (wallabag で削除した記事が復活しないように)
        keys = [k for k, v in self.data["skipped"].items() if v["reason"] != "already in wallabag"]
        for k in keys:
            del self.data["skipped"][k]
        self.data["failed"] = {}
        return len(keys)

    def save(self):
        self.path.parent.mkdir(parents=True, exist_ok=True)
        tmp = self.path.with_suffix(".tmp")
        tmp.write_text(json.dumps(self.data, indent=1, sort_keys=True))
        tmp.replace(self.path)


def now():
    return datetime.datetime.now().astimezone().isoformat(timespec="seconds")


# ---- msgvault --------------------------------------------------------------


def msgvault_json(*args):
    p = subprocess.run(["msgvault", *args], capture_output=True, text=True)
    if p.returncode != 0:
        raise ArchiveError(f"msgvault {args[0]} failed (exit {p.returncode})")
    return json.loads(p.stdout)


def search(rule):
    query = f"{rule['query']} after:{rule['since']}"
    hits = []
    for page in range(SEARCH_MAX_PAGES):
        got = msgvault_json(
            "search", query, "--json", "-n", str(SEARCH_PAGE), "--offset", str(page * SEARCH_PAGE)
        )
        hits.extend(got)
        if len(got) < SEARCH_PAGE:
            break
    # 古い順に処理する (上限で切れても、次回に新しい側が残る)
    return sorted(hits, key=lambda m: m["sent_at"])


def fetch_message(msg_id):
    return msgvault_json("show-message", str(msg_id), "--json")


# ---- HTML ------------------------------------------------------------------


class _Links(html.parser.HTMLParser):
    def __init__(self):
        super().__init__()
        self.links = []

    def handle_starttag(self, tag, attrs):
        if tag == "a":
            href = dict(attrs).get("href")
            if href and href not in self.links:
                self.links.append(href)


def extract_links(body_html):
    p = _Links()
    p.feed(body_html)
    return p.links


# wallabag が content をそのまま表示しても安全なように、許可したタグと属性だけで組み立て直す
ALLOWED_TAGS = frozenset(
    "a abbr article b blockquote br caption cite code col colgroup dd del div dl dt em figcaption "
    "figure h1 h2 h3 h4 h5 h6 hr i img ins li ol p pre q s section small span strong sub sup "
    "table tbody td tfoot th thead tr u ul".split()
)
ALLOWED_ATTRS = frozenset(("href", "src", "alt", "title", "width", "height", "colspan", "rowspan"))
ALLOWED_SCHEMES = frozenset(("http", "https", "mailto"))
VOID_TAGS = frozenset(("br", "col", "hr", "img"))
# 中身のテキストごと捨てるタグ
DROPPED_TAGS = frozenset(("script", "style", "title", "iframe", "object", "noscript", "template", "svg", "math"))


def _safe_url(value):
    scheme = re.match(r"([a-zA-Z][\w+.-]*):", re.sub(r"[\x00-\x20]+", "", value))
    return not scheme or scheme.group(1).lower() in ALLOWED_SCHEMES


class _Sanitizer(html.parser.HTMLParser):
    def __init__(self):
        super().__init__()
        self.out = []
        self._dropped = []

    def handle_starttag(self, tag, attrs):
        if tag in DROPPED_TAGS:
            self._dropped.append(tag)
        if self._dropped or tag not in ALLOWED_TAGS:
            return
        a = {k: v or "" for k, v in attrs if k in ALLOWED_ATTRS}
        # 開封トラッキング用の 1px 画像は、wallabag が表示時に取得してしまうので除く
        if tag == "img" and any(a.get(k, "").strip() in ("1", "1px") for k in ("width", "height")):
            return
        for k in ("href", "src"):
            if k in a and not _safe_url(a[k]):
                del a[k]
        rendered = "".join(f' {k}="{html.escape(v)}"' for k, v in a.items())
        self.out.append(f"<{tag}{rendered}>")

    def handle_endtag(self, tag):
        if tag in self._dropped:
            del self._dropped[self._dropped.index(tag):]
        elif not self._dropped and tag in ALLOWED_TAGS and tag not in VOID_TAGS:
            self.out.append(f"</{tag}>")

    def handle_data(self, data):
        if not self._dropped:
            self.out.append(html.escape(data, quote=False))


def clean_content(body_html):
    p = _Sanitizer()
    p.feed(body_html)
    p.close()
    content = "".join(p.out).strip()
    if len(content.encode()) > MAX_CONTENT_BYTES:
        raise ArchiveError("content too large")
    return content


# ---- URL 解決 --------------------------------------------------------------


class _NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


_opener = urllib.request.build_opener(_NoRedirect)


def ascii_url(url):
    return urllib.parse.quote(url, safe=":/?#[]@!$&'()*+,;=%")


def head_location(url):
    """リダイレクト先を返す。リダイレクトしないなら None、一時的なエラーなら ArchiveError。"""
    for method in ("HEAD", "GET"):
        req = urllib.request.Request(ascii_url(url), method=method, headers={"User-Agent": USER_AGENT})
        try:
            with _opener.open(req, timeout=HTTP_TIMEOUT):
                return None
        except urllib.error.HTTPError as e:
            loc = e.headers.get("Location")
            if e.code in (301, 302, 303, 307, 308) and loc:
                return urllib.parse.urljoin(url, loc)
            if method == "HEAD" and e.code in (405, 501):
                continue
            if e.code in (408, 425, 429) or e.code >= 500:
                raise ArchiveError(f"link check -> {e.code}") from None
            return None


def host_of(url):
    return urllib.parse.urlsplit(url).hostname or ""


def normalize(url, strip_query):
    parts = urllib.parse.urlsplit(url)
    query = "" if strip_query else parts.query
    return urllib.parse.urlunsplit((parts.scheme, parts.netloc, parts.path, query, ""))


def resolve_article_url(rule, links, head=head_location):
    """メール内のリンクから、url_pattern に合う記事 URL を探す。

    resolve_hosts のホストだけ、リダイレクトを辿る。それ以外のリンクには
    アクセスしない (メール内の任意の URL を取得しないため)。
    """
    for link in links:
        try:
            found = follow_link(rule, link, head)
        except (ValueError, http.client.HTTPException):
            # 壊れたリンクは、そのリンクだけを飛ばす
            continue
        if found:
            return found
    return None


def follow_link(rule, url, head):
    for _ in range(MAX_HOPS + 1):
        if not url.startswith("https://"):
            break
        candidate = normalize(url, rule["strip_query"])
        if rule["url_pattern"].match(candidate):
            return candidate
        if host_of(url) not in rule["resolve_hosts"]:
            break
        url = head(url)
        if not url:
            break
    return None


class _Title(html.parser.HTMLParser):
    def __init__(self):
        super().__init__()
        self.og = None
        self.title = ""
        self._in_title = False

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == "meta" and a.get("property") == "og:title" and a.get("content"):
            self.og = a["content"]
        if tag == "title":
            self._in_title = True

    def handle_endtag(self, tag):
        if tag == "title":
            self._in_title = False

    def handle_data(self, data):
        if self._in_title:
            self.title += data


def page_title(url, host_allowed):
    if host_of(url) not in host_allowed:
        return None
    try:
        req = urllib.request.Request(ascii_url(url), headers={"User-Agent": USER_AGENT})
        with _opener.open(req, timeout=HTTP_TIMEOUT) as r:
            raw = r.read(PAGE_READ_BYTES).decode("utf-8", "replace")
    except (OSError, ValueError, http.client.HTTPException):
        return None
    p = _Title()
    try:
        p.feed(raw)
    except Exception:
        return None
    return (p.og or p.title or "").strip() or None


# ---- wallabag --------------------------------------------------------------


class Wallabag:
    def __init__(self, cfg):
        self.base = cfg["url"].rstrip("/")
        self.cfg = cfg
        self.token = None

    @classmethod
    def from_env(cls):
        keys = ("url", "client_id", "client_secret", "username", "password")
        path = config_dir() / "wallabag-cli/config.json"
        cfg = json.loads(path.read_text()) if path.exists() else {}
        for k in keys:
            v = os.environ.get(f"WALLABAG_{k.upper()}")
            if v:
                cfg[k] = v
        missing = [k for k in keys if not cfg.get(k)]
        if missing:
            raise ArchiveError(f"wallabag config missing: {', '.join(missing)}")
        return cls(cfg)

    def _request(self, method, path, body=None, form=None):
        headers = {"User-Agent": USER_AGENT}
        data = None
        if form is not None:
            data = urllib.parse.urlencode(form).encode()
        elif body is not None:
            data = json.dumps(body).encode()
            headers["Content-Type"] = "application/json"
        if self.token:
            headers["Authorization"] = f"Bearer {self.token}"
        req = urllib.request.Request(self.base + path, data=data, method=method, headers=headers)
        try:
            with urllib.request.urlopen(req, timeout=HTTP_TIMEOUT) as r:
                return json.loads(r.read())
        except urllib.error.HTTPError as e:
            raise ArchiveError(f"wallabag {method} {path.split('?')[0]} -> {e.code}") from None

    def login(self):
        c = self.cfg
        res = self._request(
            "POST",
            "/oauth/v2/token",
            form={
                "grant_type": "password",
                "client_id": c["client_id"],
                "client_secret": c["client_secret"],
                "username": c["username"],
                "password": c["password"],
            },
        )
        self.token = res["access_token"]

    def exists(self, url):
        q = urllib.parse.urlencode({"url": url})
        return bool(self._request("GET", f"/api/entries/exists.json?{q}").get("exists"))

    def create(self, url, title, content, tags, archive):
        body = {"url": url, "title": title, "content": content}
        if tags:
            body["tags"] = ",".join(tags)
        if archive:
            body["archive"] = 1
        return self._request("POST", "/api/entries.json", body=body)["id"]


# ---- 本体 ------------------------------------------------------------------


def process(rule, msg, wallabag, state, dry_run, verbose):
    """1 通を処理して、結果 (archived / exists / skipped / failed) を返す。"""
    key = f"{rule['name']}:{msg['id']}"
    full = fetch_message(msg["id"])
    body_html = full.get("body_html") or ""
    if not body_html.strip():
        state.mark_skipped(key, "no html body")
        return "skipped"
    url = resolve_article_url(rule, extract_links(body_html))
    if not url:
        state.mark_skipped(key, "no article url")
        return "skipped"
    if verbose:
        print(f"  url: {url}")
    # 手動保存 (ブラウザ拡張など) の URL にはクエリが付くことがあるので、その形も照合する
    sep = "&" if "?" in url else "?"
    variants = [url] + [f"{url}{sep}{q}" for q in rule["exists_queries"]]
    if any(wallabag.exists(v) for v in variants):
        state.mark_skipped(key, "already in wallabag")
        return "exists"
    title = None
    if rule["title"] == "page":
        title = page_title(url, rule["resolve_hosts"])
    title = title or full.get("subject") or url
    content = clean_content(body_html)
    if verbose:
        print(f"  title: {title}")
    if dry_run:
        return "would-archive"
    entry_id = wallabag.create(url, title, content, rule["tags"], rule["archive"])
    state.mark_done(key, entry_id)
    return "archived"


def describe(error):
    # 想定外の例外のメッセージには URL や本文の断片が入りうるので、型名だけを出す
    if isinstance(error, (ArchiveError, OSError)):
        return str(error)[:200]
    return type(error).__name__


def cmd_run(args):
    rules = load_rules(args.rules)
    if args.rule:
        rules = [r for r in rules if r["name"] == args.rule]
        if not rules:
            raise ArchiveError(f"no such rule: {args.rule}")
    state = State(args.state)
    wallabag = Wallabag.from_env()
    wallabag.login()
    failed = 0
    for rule in rules:
        limit = rule["max_per_run"] if args.limit is None else args.limit
        try:
            todo = [m for m in search(rule) if not state.seen(f"{rule['name']}:{m['id']}")]
        except Exception as e:
            failed += 1
            print(f"[{rule['name']}] search error: {describe(e)}", file=sys.stderr)
            continue
        print(f"[{rule['name']}] {len(todo)} pending (limit {limit})")
        for msg in todo[:limit]:
            try:
                result = process(rule, msg, wallabag, state, args.dry_run, args.verbose)
            # 1 通の失敗で後続のメールが止まらないようにする
            except Exception as e:
                result = "failed"
                failed += 1
                print(f"  id={msg['id']} error: {describe(e)}", file=sys.stderr)
                state.mark_failed(f"{rule['name']}:{msg['id']}", describe(e))
            else:
                print(f"  id={msg['id']} {result}")
            if not args.dry_run:
                state.save()
    return 1 if failed else 0


def cmd_status(args):
    state = State(args.state)
    retrying = [k for k in state.data["failed"] if not state.seen(k)]
    print(f"done {len(state.data['done'])}, skipped {len(state.data['skipped'])}, retrying {len(retrying)}")
    reasons = {}
    for v in state.data["skipped"].values():
        reasons[v["reason"]] = reasons.get(v["reason"], 0) + 1
    for reason, n in sorted(reasons.items()):
        print(f"  skipped: {reason} x{n}")
    return 0


def cmd_retry(args):
    state = State(args.state)
    n = state.retry()
    state.save()
    print(f"{n} skipped messages will be processed again")
    return 0


def main(argv=None):
    p = argparse.ArgumentParser(prog="msgvault-archive", description=__doc__)
    p.add_argument("--rules", default=str(config_dir() / "msgvault-archive/rules.toml"))
    p.add_argument("--state", default=str(state_dir() / "msgvault-archive/state.json"))
    sub = p.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("run", help="検索して wallabag に登録する")
    r.add_argument("--dry-run", action="store_true", help="登録せず、結果だけ表示する")
    r.add_argument("--rule")
    r.add_argument("--limit", type=int, help="1 ルールあたりの上限 (既定は rule の max_per_run)")
    r.add_argument("-v", "--verbose", action="store_true", help="記事 URL を表示する")
    r.set_defaults(func=cmd_run)
    s = sub.add_parser("status", help="処理済みの件数")
    s.set_defaults(func=cmd_status)
    t = sub.add_parser("retry", help="skip したメールを再処理の対象に戻す")
    t.set_defaults(func=cmd_retry)
    args = p.parse_args(argv)
    try:
        return args.func(args)
    except (ArchiveError, OSError, ValueError, KeyError, http.client.HTTPException) as e:
        print(f"error: {describe(e)}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
