{
  config,
  lib,
  pkgs,
  theme,
  ...
}:
let
  inherit (pkgs.stdenv.hostPlatform) isDarwin;
  inherit (pkgs.stdenv.hostPlatform) isLinux;
  themeSrc = theme.srcDrv pkgs;
in
{
  programs.zsh = {
    enable = true;
    defaultKeymap = "emacs";
    dotDir = "${config.xdg.configHome}/zsh";

    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    enableCompletion = true;
    # compaudit による fpath の権限チェックが毎回約30ms かかるため、通常は -C で
    # dump をそのまま読む。新しい補完関数を拾えるよう、dump が 24 時間より古ければ
    # 通常の compinit で検査・再生成する。compinit は内容が変わらないと dump を
    # 書き換えないので、touch で mtime を進めて次の 24 時間は -C に戻す。
    completionInit = ''
      autoload -U compinit
      () {
        if (( $# )); then
          compinit
          touch "$1"
        else
          compinit -C
        fi
      } ''${ZDOTDIR:-$HOME}/.zcompdump(N.mh+24)
    '';
    historySubstringSearch.enable = true;

    history = {
      size = 10000000;
      save = 10000000;
      path = "$HOME/.zsh_history";
      ignoreDups = true;
      ignoreSpace = true;
      extended = true;
      share = true;
      append = true;
    };

    shellAliases = {
      mv = "mv -i";
      info = "info --vi-keys";
      g = "git";
      cat = "bat";
      ls = "eza --icons --color=auto --group-directories-first --time-style=full-iso";
      l = "eza --icons -lah --color=auto --group-directories-first --time-style=full-iso";
      ff = "fzf --preview 'bat --style=numbers --color=always {}'";
      eff = ''$EDITOR "$(ff)"'';
    };

    sessionVariables = {
      LANG = "ja_JP.UTF-8";
      LC_TIME = "C";
      PAGER = "less";
      LESS = "-R -X";
      MANROFFOPT = "-c";
      MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    };

    envExtra = ''
      export PATH="$HOME/bin:$HOME/.local/bin:$HOME/work/bin:/usr/local/bin:/usr/local/sbin:/sbin:/usr/sbin:$PATH"
    ''
    + lib.optionalString isDarwin ''
      export PATH="/etc/profiles/per-user/$USER/bin:$PATH"
      export PATH="/opt/homebrew/bin:$PATH"
      export PATH="$PATH:/Applications/Obsidian.app/Contents/MacOS"
    '';

    initContent = ''
      # fzf theme
      source ${themeSrc}/${theme.extras.fzf}

      # Shell options
      setopt no_beep rmstar_wait notify hist_verify transient_rprompt no_flow_control
      setopt hist_no_store inc_append_history

      # fzf: git branch checkout (Ctrl+x b)
      function fzf-checkout-git-branch() {
        local branch=$(git branch -a --sort=-committerdate \
          | grep -v 'HEAD' \
          | sed 's/^[* ]*//' \
          | sed 's|^remotes/origin/||' \
          | awk '!seen[$0]++' \
          | fzf --query "$LBUFFER")
        if [ -n "$branch" ]; then
          BUFFER="git checkout ''${branch}"
          zle accept-line
        fi
        zle reset-prompt
      }
      if [[ -o zle ]]; then
        zle -N fzf-checkout-git-branch
        bindkey '^xb' fzf-checkout-git-branch
      fi

      # fzf: ghq repository (Ctrl+])
      function fzf-cd-ghq-repository() {
        local dest=$(ghq list -p | fzf --query "$LBUFFER")
        if [ -n "$dest" ]; then
          BUFFER="cd ''${dest}"
          zle accept-line
        fi
        zle reset-prompt
      }
      if [[ -o zle ]]; then
        zle -N fzf-cd-ghq-repository
        bindkey '^]' fzf-cd-ghq-repository
      fi

      # herdr 起動 (Ctrl+S)。先頭スペースで履歴に残さない
      function launch-herdr() {
        zle push-line
        BUFFER=' herdr'
        zle accept-line
      }
      if [[ -o zle ]]; then
        zle -N launch-herdr
        bindkey '^S' launch-herdr
      fi

      # Temp dir alias (needs to be a function, not alias, for date eval)
      function td() {
        local d=~/tmp/$(date '+%Y%m%d-%H%M')
        mkdir -p "$d" && cd "$d"
      }

      # Ghostty shell integration (cmux compatibility)
      # cmux sets GHOSTTY_RESOURCES_DIR but has a different directory layout,
      # so we need to guard the auto-generated source line from failing.
      if [[ -n $GHOSTTY_RESOURCES_DIR && ! -f "$GHOSTTY_RESOURCES_DIR/shell-integration/zsh/ghostty-integration" ]]; then
        unset GHOSTTY_RESOURCES_DIR
      fi

      # 1Password CLI plugin
      [ -f ~/.config/op/plugins.sh ] && source ~/.config/op/plugins.sh

      # Starship transient prompt
      if command -v starship &> /dev/null; then
        zle-line-init() {
          emulate -L zsh
          [[ $CONTEXT == start ]] || return 0

          while true; do
            zle .recursive-edit
            local -i ret=$?
            [[ $ret == 0 && $KEYS == $'\4' ]] || break
            [[ -o ignore_eof ]] || exit 0
          done

          local saved_prompt=$PROMPT
          local saved_rprompt=$RPROMPT
          PROMPT=$'\n❯ '
          RPROMPT=""
          zle .reset-prompt
          PROMPT=$saved_prompt
          RPROMPT=$saved_rprompt

          if (( ret )); then
            zle .send-break
          else
            zle .accept-line
          fi
          return ret
        }
        [[ -o zle ]] && zle -N zle-line-init
      fi
    ''
    + lib.optionalString isLinux ''

      # Fcitx5 (Japanese input)
      export XMODIFIERS=@im=fcitx
      export INPUT_METHOD=fcitx

      open() (
        xdg-open "$@" >/dev/null 2>&1 &
      )
    '';

  };
}
