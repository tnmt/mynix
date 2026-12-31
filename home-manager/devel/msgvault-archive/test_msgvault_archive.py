import re
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import msgvault_archive as ma

RULE = {
    "name": "t",
    "url_pattern": re.compile(r"^https://example\.com/[\w-]+/n/n\w+$"),
    "resolve_hosts": {"link.example.com", "example.com"},
    "strip_query": True,
    "exists_queries": ["from=email"],
    "title": "subject",
    "tags": ["x"],
    "archive": False,
}

HTML = (
    '<html><head><style>p{}</style></head><body><p>hello</p>'
    '<img src="https://t.example.net/p.gif" width="1" height="1">'
    '<img src="https://img.example.net/a.png" width="600">'
    '<script>alert(1)</script></body></html>'
)


class Links(unittest.TestCase):
    def test_extract_links_dedups(self):
        self.assertEqual(
            ma.extract_links('<a href="https://a/">x</a><a href="https://a/">y</a><a>z</a>'),
            ["https://a/"],
        )

    def test_clean_content(self):
        c = ma.clean_content(HTML)
        self.assertIn("hello", c)
        self.assertNotIn("script", c)
        self.assertNotIn("style", c)
        self.assertNotIn("t.example.net", c)
        self.assertIn("img.example.net", c)


class TrackingPixel(unittest.TestCase):
    def test_only_one_pixel_images_are_removed(self):
        for gone in ('<img src=a width="1" height="1">', '<img src=a height=1>', "<img src=a width='1px'>"):
            self.assertEqual(ma.clean_content(f"<body>{gone}</body>"), "", gone)
        for kept in ('<img src=a width="100">', '<img src=a width="150" height="120">', '<img src=a width="1200">'):
            self.assertEqual(ma.clean_content(f"<body>{kept}</body>"), kept, kept)


class Resolve(unittest.TestCase):
    def head(self, table):
        calls = []

        def f(url):
            calls.append(url)
            return table.get(url)

        f.calls = calls
        return f

    def test_follows_chain_and_strips_query(self):
        head = self.head(
            {
                "https://link.example.com/a": "https://example.com/notes/n1",
                "https://example.com/notes/n1": "https://example.com/u/n/n1?from=email",
            }
        )
        got = ma.resolve_article_url(RULE, ["https://link.example.com/a"], head)
        self.assertEqual(got, "https://example.com/u/n/n1")

    def test_does_not_touch_other_hosts(self):
        head = self.head({})
        got = ma.resolve_article_url(RULE, ["https://x.com/foo", "http://link.example.com/a"], head)
        self.assertIsNone(got)
        self.assertEqual(head.calls, [])

    def test_hop_limit(self):
        table = {f"https://example.com/{i}": f"https://example.com/{i + 1}" for i in range(20)}
        got = ma.resolve_article_url(RULE, ["https://example.com/0"], self.head(table))
        self.assertIsNone(got)

    def test_picks_first_match(self):
        head = self.head(
            {
                "https://link.example.com/a": "https://example.com/u/n/n1",
                "https://link.example.com/b": "https://example.com/u/n/n2",
            }
        )
        got = ma.resolve_article_url(RULE, ["https://link.example.com/a", "https://link.example.com/b"], head)
        self.assertEqual(got, "https://example.com/u/n/n1")


class FakeWallabag:
    def __init__(self, existing=()):
        self.existing = set(existing)
        self.created = []

    def exists(self, url):
        return url in self.existing

    def create(self, url, title, content, tags, archive):
        self.created.append((url, title, tags, archive))
        return 99


class Process(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.state = ma.State(Path(self.tmp.name) / "s.json")

    def tearDown(self):
        self.tmp.cleanup()

    def run_process(self, full, wb, dry=False):
        with mock.patch.object(ma, "fetch_message", return_value=full), mock.patch.object(
            ma,
            "resolve_article_url",
            return_value="https://example.com/u/n/n1",
        ):
            return ma.process(RULE, {"id": 7}, wb, self.state, dry, False)

    def full(self):
        return {"body_html": HTML, "subject": "subj"}

    def test_archives_and_records(self):
        wb = FakeWallabag()
        self.assertEqual(self.run_process(self.full(), wb), "archived")
        self.assertEqual(wb.created, [("https://example.com/u/n/n1", "subj", ["x"], False)])
        self.assertTrue(self.state.seen("t:7"))

    def test_dry_run_writes_nothing(self):
        wb = FakeWallabag()
        self.assertEqual(self.run_process(self.full(), wb, dry=True), "would-archive")
        self.assertEqual(wb.created, [])
        self.assertFalse(self.state.seen("t:7"))

    def test_existing_entry_is_skipped(self):
        wb = FakeWallabag(existing=["https://example.com/u/n/n1"])
        self.assertEqual(self.run_process(self.full(), wb), "exists")
        self.assertEqual(wb.created, [])
        self.assertTrue(self.state.seen("t:7"))

    def test_existing_entry_with_query_variant_is_skipped(self):
        wb = FakeWallabag(existing=["https://example.com/u/n/n1?from=email"])
        self.assertEqual(self.run_process(self.full(), wb), "exists")
        self.assertEqual(wb.created, [])

    def test_no_html_is_skipped(self):
        self.assertEqual(self.run_process({"body_html": "", "subject": "s"}, FakeWallabag()), "skipped")

    def test_repeated_failures_are_given_up(self):
        for _ in range(ma.MAX_FAILURES - 1):
            self.state.mark_failed("t:7", "boom")
        self.assertFalse(self.state.seen("t:7"))
        self.state.mark_failed("t:7", "boom")
        self.assertTrue(self.state.seen("t:7"))

    def test_state_roundtrip(self):
        self.state.mark_done("a:1", 5)
        self.state.save()
        self.assertTrue(ma.State(self.state.path).seen("a:1"))



class Search(unittest.TestCase):
    def test_pages_until_exhausted_and_sorts_oldest_first(self):
        rule = {"query": "q", "since": "2026-01-01"}
        pages = [
            [{"id": i, "sent_at": f"2026-02-{i % 28 + 1:02d}"} for i in range(ma.SEARCH_PAGE)],
            [{"id": 1000, "sent_at": "2026-01-02"}],
        ]
        with mock.patch.object(ma, "msgvault_json", side_effect=pages) as m:
            got = ma.search(rule)
        self.assertEqual(len(got), ma.SEARCH_PAGE + 1)
        self.assertEqual(got[0]["id"], 1000)
        self.assertEqual(m.call_count, 2)


if __name__ == "__main__":
    unittest.main()
