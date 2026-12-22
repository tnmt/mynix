# immurok: BLE 指紋キー。daemon は専用ユーザーで動かし、sudo / polkit は PAM モジュール経由で認証する。
# パッケージは nur-tnmt。PAM は /etc/pam.d を直接書き換える上流の helper を使わず、security.pam で宣言する。
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.mynix.services.immurok;
  pamModule = "${pkgs.immurok}/lib/security/pam_immurok.so";
in
{
  options.mynix.services.immurok = {
    enable = lib.mkEnableOption "immurok fingerprint key daemon and PAM module";

    pamServices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [
        "sudo"
        "polkit-1"
      ];
      description = "指紋を `sufficient` で先頭に差し込む PAM サービス。";
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ pkgs.immurok ];

    hardware.bluetooth.enable = true;

    users.users.immurok = {
      isSystemUser = true;
      group = "immurok";
      description = "immurok fingerprint daemon";
    };
    users.groups.immurok = { };

    # BlueZ への D-Bus 権限と、logind の lock-sessions を許可する polkit ルールを含む。
    services.dbus.packages = [ pkgs.immurok ];
    systemd = {
      packages = [ pkgs.immurok ];
      services.immurok-daemon = {
        wantedBy = [ "multi-user.target" ];
        # lock / unlock と session 検出で loginctl を呼ぶ。
        path = [ config.systemd.package ];
      };
      user.services.immurok-session-agent = {
        wantedBy = [ "default.target" ];
        path = [ pkgs.libnotify ];
      };
    };

    security.polkit.extraConfig = builtins.readFile "${pkgs.immurok}/share/polkit-1/rules.d/49-immurok.rules";

    security.pam.services = lib.genAttrs cfg.pamServices (name: {
      rules.auth.immurok = {
        order = config.security.pam.services.${name}.rules.auth.unix.order - 10;
        control = "sufficient";
        modulePath = pamModule;
        args = lib.optional (name == "polkit-1") "timeout=10";
      };
    });
  };
}
