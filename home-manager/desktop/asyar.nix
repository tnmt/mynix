{ pkgs, ... }:
{
  # Wayland ではアプリがグローバルショートカットを取れないため、
  # hyprland/keybinds.nix の bind から asyar-summon で前面に出す。
  # darwin は asyar cask（homebrew 側）で入れる。
  home.packages = [ pkgs.asyar ];
}
