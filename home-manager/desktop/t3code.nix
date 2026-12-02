{ lib, pkgs, ... }:
let
  userdata = ".t3/userdata";

  # T3 Code はこれらの JSON をアプリ自身が書き込む (ウィンドウ位置、UI で変えた
  # 設定など)。ファイルごと管理すると読み取り専用 symlink になって保存できない
  # ため、宣言したキーだけを jq で収束させる。
  mergeJson = pkgs.writeShellApplication {
    name = "t3code-merge-json";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
    ];
    text = ''
      file="$HOME/${userdata}/$1"
      patch="$2"
      mkdir -p "$(dirname "$file")"

      if [ -s "$file" ]; then
        tmp="$(mktemp)"
        jq --argjson patch "$patch" '. + $patch' "$file" >"$tmp"
        cat "$tmp" >"$file"
        rm -f "$tmp"
      else
        echo "$patch" >"$file"
      fi
    '';
  };

  merge = file: patch: ''
    $DRY_RUN_CMD ${lib.getExe mergeJson} ${lib.escapeShellArg file} ${lib.escapeShellArg (builtins.toJSON patch)}
  '';

  fontSize = 18;
in
{
  home.activation.t3codeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # 内蔵サーバーを起動せず、リモートの T3 Code サーバーだけに繋ぐ。
    ${merge "desktop-settings.json" { localEnvironmentEnabled = false; }}
    ${merge "client-settings.json" {
      fontSizeInterface = 20;
      fontSizePrompt = fontSize;
      fontSizeCode = fontSize;
      fontSizeTerminal = fontSize;
    }}
  '';
}
