{
  lib,
  pkgs,
  terminal,
  theme,
  ...
}:
let
  fonts = import ./fonts.nix;
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  # Sheprd は fallback の日本語を等倍で描くので、半角 0.5em・全角 1em の
  # PlemolJP を使い、2 セルを全角幅に揃える。
  # font-size は Ghostty が pt、Sheprd が論理 px で、PlemolJP の半角は
  # Meslo (0.6em) より細い。dahlia で読みやすい大きさを実測して係数にしている
  # （係数は HackGen 時のもの）。
  family = "PlemolJP Console NF";
  sizeScale = if isLinux then 1.5 else 1.125;
  lineHeight = if isLinux then 1.1 else 1.43;
  # braille 用の DejaVu Sans は Linux の fontconfig が Unifont を選ぶ問題の回避策。
  # darwin には DejaVu Sans が入っておらず、指定すると未インストール警告が出る。
  fallbackFonts = lib.optional isLinux fonts.braille ++ [ fonts.sans ];
in
{
  # darwin は sheprd cask（homebrew 側）で入れる。
  home.packages = lib.optionals isLinux [ pkgs.sheprd ];

  # Sheprd は GUI から設定を保存すると config-gpui.local.toml を書き換える。
  # Nix 管理にすると symlink で読み取り専用になるため、GUI 側の変更は反映されない。
  # 変えたい値はここに書くこと。terminal のフォントは Ghostty と揃える。
  xdg.configFile."herdr/config-gpui.local.toml".text = ''
    layout = "comfortable-rounded"
    remove_merged_worktrees = true
    theme = "${theme.sheprd}"
    # 淡い補助文字（ブランチ名など）を背景から 4.5:1 まで離す。
    contrast = "high"

    [terminal]
    family = "${family}"
    size = ${toString (terminal.font.size * sizeScale)}
    line_height = ${toString lineHeight}
    # fallback を指定すると Nerd Font の自動フォールバックは効かなくなるが、
    # 主フォントが Nerd Font 入りなのでアイコンは出る。
    fallback = [ ${lib.concatMapStringsSep ", " (f: ''"${f}"'') fallbackFonts} ]

    # blur は Hyprland のウィンドウ blur に任せる。Sheprd 側の blur は KDE の
    # blur protocol 経由でしか効かないので指定しない。
    [backdrop]
    opacity = ${toString terminal.background.opacity}

    [remote]
    enabled = true
  ''
  # 既定の DejaVu 系・12 だと小さく、日本語を含むタブ名やサイドバーが読みにくい。
  # Noto Sans CJK JP の Regular は細くて薄く見えたので、端末と同じ PlemolJP にする。
  # darwin は既定の .SystemUIFont が読めるので指定しない。
  + lib.optionalString isLinux ''

    [ui]
    family = "${family}"
    size = 16

    [tabs]
    family = "${family}"
    size = 16

    [sidebar]
    family = "${family}"
    size = 16
  ''
  # darwin のサイドバーは既定の Menlo 12 だと小さいので、端末と同じフォントにして
  # 大きくする。サイズは macOS の実機で見て 14 にした。
  + lib.optionalString (!isLinux) ''

    [sidebar]
    family = "${family}"
    size = 14
  '';
}
