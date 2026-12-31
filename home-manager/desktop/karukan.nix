{ pkgs, ... }:
{
  # karukan はシステム辞書を同梱せず、無いとモデル推論だけの語彙になる。
  xdg.dataFile."karukan-im/dict.bin".source = "${pkgs.fcitx5-karukan.dictionary}/dict.bin";
}
