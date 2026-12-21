# Claude Desktop に TokyoNight Storm を適用する theme mod。
#
# テーマは Claude の mod（plugin）として `$.theme.set` で渡す方式なので、
# 配色は themes/ のパレットから register.tsx を生成し、静的ファイル (mod/) と
# 一緒にローカル marketplace としてまとめる。
#
# marketplace は store path ではなく安定パス (~/.local/share/claude-mods) の
# symlink 経由で登録する。登録先のパスが更新で変わらないので、パレットや
# mod を変えても marketplace の再登録は要らず、`home-manager switch` 後に
# Claude 側で /reload-plugins するだけで反映される。
#
# plugin の登録は ~/.claude/settings.json (extraKnownMarketplaces /
# enabledPlugins) に書かれる。このファイルは rtk 等も書き換えるため
# home.file では管理せず、`claude plugin` CLI を activation から冪等に実行する。
{
  config,
  lib,
  pkgs,
  theme,
  ...
}:
let
  modName = "tokyonight-storm";
  marketplaceName = "mynix-local";

  # surface-0 〜 surface-3 は暗いほうから明るいほうへ単調に並べる必要がある
  # (make-colors.js の制約)。surface-3 は text-muted との対比が 3:1 を割ると
  # Desktop がテーマごと無視するため、surface-0 に近い値に抑えている。
  register = pkgs.writeText "register.tsx" ''
    import type { Register, ThemeSetArgs } from 'claude-code'

    import { makeColors } from './make-colors.js'

    const { theme, problems } = makeColors({
      label: 'Tokyo Night Storm',
      only: 'dark',
      roles: {
        accent: '${theme.accent}',
        danger: '${theme.color1}',
        success: '${theme.color2}',
        warning: '${theme.color3}',
        pro: '${theme.color5}',
      },
      dark: {
        gray: {
          anchors: {
            'surface-0': '${theme.bgDark}',
            'surface-1': '#212539',
            'surface-2': '${theme.background}',
            'surface-3': '#262b3f',
            'text-primary': '${theme.foreground}',
            'text-secondary': '${theme.color7}',
            'text-muted': '#8189b3',
          },
        },
        git: {
          added: '${theme.color2}',
          removed: '${theme.color1}',
          modified: '${theme.color3}',
          merged: '${theme.color5}',
          closed: '${theme.color1}',
          conflicting: '${theme.orange}',
          draft: '${theme.dark5}',
        },
      },
    })

    const LOOK: ThemeSetArgs = { colors: theme }

    export const register: Register = on => {
      on('session.start', async ($, e, next) => {
        const unpainted = problems.find(line => line.startsWith("Desktop won't paint"))

        if (unpainted !== undefined) {
          $.ui.toast(unpainted)
        }
        const set = await $.theme.set(LOOK)

        if (!set.isDrawn) {
          $.ui.status(set.reason)
        }

        return next(e)
      })
    }
  '';

  marketplaceJson = pkgs.writeText "marketplace.json" (
    builtins.toJSON {
      name = marketplaceName;
      owner.name = "tnmt";
      plugins = [
        {
          name = modName;
          source = "./mods/${modName}";
          description = "Tokyo Night Storm theme for Claude Desktop";
        }
      ];
    }
  );

  # symlink ではなく実体をコピーする。plugin の読み込み側が store への
  # symlink を辿れる保証がないため。
  marketplace = pkgs.runCommand "claude-mods-marketplace" { } ''
    mkdir -p $out/.claude-plugin $out/mods/${modName}
    cp ${marketplaceJson} $out/.claude-plugin/marketplace.json
    cp -rL ${./mod}/. $out/mods/${modName}/
    chmod -R u+w $out
    cp ${register} $out/mods/${modName}/hooks/register.tsx
  '';

  marketplaceDir = "${config.xdg.dataHome}/claude-mods";
  claude = "${pkgs.claude-code}/bin/claude";
in
{
  home = {
    file."${lib.removePrefix "${config.home.homeDirectory}/" marketplaceDir}".source = marketplace;

    # marketplace add / install は登録済みなら成功終了する (冪等)。
    # Claude 未ログインなどで失敗しても switch 全体は止めない。
    activation.claudeDesktopMods = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
      $DRY_RUN_CMD ${claude} plugin marketplace add "${marketplaceDir}" < /dev/null || true
      $DRY_RUN_CMD ${claude} plugin install "${modName}@${marketplaceName}" --scope user < /dev/null || true
    '';
  };
}
