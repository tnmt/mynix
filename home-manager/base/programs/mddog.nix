{
  inputs,
  pkgs,
  theme,
  ...
}:
let
  fonts = import ../../desktop/fonts.nix;
  mddog = inputs.mddog.packages.${pkgs.stdenv.hostPlatform.system}.mddog;

  # upstream の wrapper が使う fontconfig は CJK フォントを含まず、日本語が描画されない。
  # fonts.nix の各フォント(sans / monospace / braille / emoji)を提供するパッケージを渡す。
  fontsConf = pkgs.makeFontsConf {
    fontDirectories = with pkgs; [
      noto-fonts-cjk-sans
      meslo-lgs-nf
      dejavu_fonts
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

  quote = name: ''"${name}"'';
in
{
  home.packages = [ mddogWithCjk ];

  xdg.configFile."mddog/config.toml".text = ''
    theme = "tokyonight-storm.css"
  '';

  xdg.configFile."mddog/tokyonight-storm.css".text = ''
    :root {
      --mddog-base: github-dark;

      --mddog-font-body: ${quote fonts.sans}, ${quote fonts.braille}, ${quote fonts.emoji};
      --mddog-font-code: ${quote fonts.monospace}, ${quote fonts.sans};

      --mddog-bg: ${theme.background};
      --mddog-fg: ${theme.color7};
      --mddog-fg-muted: ${theme.comment};
      --mddog-fg-bright: ${theme.foreground};
      --mddog-selection-bg: ${theme.bgVisual};
      --mddog-bar-bg: ${theme.bgDark};
      --mddog-border: ${theme.color8};
      --mddog-skeleton: ${theme.bgHighlight};

      --mddog-text: ${theme.foreground};
      --mddog-text-muted: ${theme.comment};
      --mddog-heading: ${theme.accent};
      --mddog-heading-colors: ${theme.color4} ${theme.color5} ${theme.color6} ${theme.color2} ${theme.color3} ${theme.comment};
      --mddog-link: ${theme.color6};
      --mddog-code-bg: ${theme.bgDark};
      --mddog-code-fg: ${theme.orange};
      --mddog-pre-bg: ${theme.bgDark};
      --mddog-alt-bg: ${theme.bgHighlight};
      --mddog-rule: ${theme.color8};
      --mddog-match-fg: ${theme.foreground};
      --mddog-match-current-bg: ${theme.color3};
      --mddog-match-current-fg: ${theme.bgDark};
      --mddog-hint-bg: ${theme.color3};
      --mddog-hint-bg-end: ${theme.color3};
      --mddog-hint-border: ${theme.color3};
      --mddog-hint-fg: ${theme.bgDark};
      --mddog-hint-fg-typed: ${theme.comment};
      --mddog-text-selection: ${theme.bgVisual};

      --mddog-alert-note: ${theme.color4};
      --mddog-alert-tip: ${theme.color2};
      --mddog-alert-important: ${theme.color5};
      --mddog-alert-warning: ${theme.color3};
      --mddog-alert-caution: ${theme.color1};
      --mddog-button-bg: ${theme.bgHighlight};

      --mddog-pl-comment: ${theme.comment};
      --mddog-pl-keyword: ${theme.color5};
      --mddog-pl-string: ${theme.color2};
      --mddog-pl-constant: ${theme.orange};
      --mddog-pl-entity: ${theme.color4};
      --mddog-pl-inserted: ${theme.color2};
      --mddog-pl-deleted: ${theme.color1};
      --mddog-pl-variable: ${theme.foreground};
      --mddog-pl-tag: ${theme.color1};
    }
  '';
}
