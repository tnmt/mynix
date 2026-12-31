# msgvault のメールを wallabag にアーカイブする (ルールは ~/.config/msgvault-archive/rules.toml)。
# LLM を介さない決定的な処理で、メール本文は wallabag への登録以外に使わない。
# ルールの書式は msgvault-archive/rules.example.toml。
# wallabag の接続情報は wallabag-cli と共通の ~/.config/wallabag-cli/config.json (Nix 管理外、0600)。
{ pkgs, lib, ... }:
let
  msgvault-archive = pkgs.writers.writePython3Bin "msgvault-archive" {
    flakeIgnore = [ "E501" ];
  } (builtins.readFile ./msgvault-archive/msgvault_archive.py);
in
{
  home.packages = [ msgvault-archive ];

  systemd.user.services.msgvault-archive = {
    Unit = {
      Description = "Archive mail from msgvault to wallabag";
      After = [ "msgvault.service" ];
      # ルールと接続情報を人間が置くまでは動かさない。
      ConditionPathExists = [
        "%h/.config/msgvault-archive/rules.toml"
        "%h/.config/wallabag-cli/config.json"
      ];
    };
    Service = {
      Type = "oneshot";
      ExecStart = "${lib.getExe msgvault-archive} run";
      Environment = [ "PATH=${lib.makeBinPath [ pkgs.msgvault ]}" ];
    };
  };

  # msgvault の同期 (15 分ごと、毎時 0/15/30/45 分) の後に走らせる。
  systemd.user.timers.msgvault-archive = {
    Unit.Description = "Archive mail from msgvault to wallabag";
    Timer = {
      OnCalendar = "*:07,37";
      Persistent = true;
    };
    Install.WantedBy = [ "timers.target" ];
  };
}
