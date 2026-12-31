{ inputs, pkgs, ... }:
let
  mddog = inputs.mddog.packages.${pkgs.stdenv.hostPlatform.system}.mddog;

  # upstream の wrapper が使う fontconfig は CJK フォントを含まず、日本語が描画されない。
  fontsConf = pkgs.makeFontsConf {
    fontDirectories = with pkgs; [
      dejavu_fonts
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      stix-two
    ];
  };

  mddogWithCjk = pkgs.symlinkJoin {
    name = "mddog-cjk-${mddog.version}";
    paths = [ mddog ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/mdd --set FONTCONFIG_FILE ${fontsConf}
    '';
    meta.mainProgram = "mdd";
  };
in
{
  home.packages = [ mddogWithCjk ];
}
