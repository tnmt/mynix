{ pkgs, ... }:
let
  vncDahlia = pkgs.writeShellApplication {
    name = "vnc-dahlia";
    text = builtins.readFile ./scripts/vnc-dahlia;
  };
in
{
  imports = [
    ../desktop/claude-desktop
    ../desktop/sheprd.nix
  ];

  # macOS 標準の BSD sed は `sed -i 's/a/b/' file` が失敗する (-i に拡張子引数が必須)。
  # Claude Code など GNU sed 構文を前提にするツール向けに、PATH 上の sed を GNU sed にする。
  home.packages = [
    vncDahlia
    pkgs.gnused
  ];
}
