{
  homeDirectory,
  pkgs,
  username,
  ...
}:
let
  services = import ../../modules/nixos/services;
  pubkeys = import ../../modules/common/ssh-pubkeys.nix;
in
{
  imports = [
    ./hardware.nix
    ./disko.nix
    ./network.nix

    ../../modules/nixos/core
    services.bootvine
    services.immurok
    services.openssh
    services.sozoro-bridge
    services.t3code
    services.wayvnc
    ../../modules/programs/virtualisation.nix
    ../../modules/hardware/power-management.nix
    ../../profiles/nixos/desktop-hyprland.nix
    ../../profiles/nixos/givy.nix
    ../../profiles/nixos/netbird.nix
    ../../modules/hardware/kanata.nix
  ];

  system.stateVersion = "25.05";

  virtualisation.waydroid = {
    enable = true;
    # dahlia のカーネルに legacy iptables (ip_tables) が無く、既定のままだと waydroid-net.sh が NAT 設定で失敗する
    package = pkgs.waydroid.override { withNftables = true; };
  };

  mynix.services = {
    immurok.enable = true;

    # T3 Code 本体は loopback のみ。NetBird からは下の Caddy (HTTPS) 経由で届く。
    # デスクトップ版は Local environment をオフにして、このサーバーへ接続する。
    t3code.enable = true;

    # Linked environments は NetBird 上でも HTTPS が必要。
    localHttpsProxy.virtualHosts."t3-dahlia.mesh.tnmt.info" = {
      upstream = "127.0.0.1:3773";
      acmeDomain = "t3-dahlia.mesh.tnmt.info";
      # givy と同じ :443 listener を共有するため bind で絞れない。NetBird の送信元だけを通す。
      extraConfig = ''
        @outsideNetbird not remote_ip 100.67.0.0/16
        respond @outsideNetbird 403
      '';
    };
  };

  mynix.profiles = {
    # Host-local networking and access. NetBird is the sole mesh; peers
    # are addressed as `<peer>.netbird.selfhosted` (or just `<peer>` via
    # the NetBird search domain added by modules/nixos/core/netbird.nix).
    netbird.enable = true;

    givy = {
      enable = true;
      instances.github = {
        root = "${homeDirectory}/ghq/github.com";
        port = 6271;
      };
      trustedRootCAFile = ./caddy-local-ca.crt;
    };

    userTemplates = {
      enable = true;
      typesafe = true;
      aikido = true;
      voiceInput = true;
      sshPrivate = {
        role = "client";
        tier = "laptop";
      };
      tnmtInfo = true;
      protonDriveBackup = true;
      kiseki = true;
    };
  };

  # NixOS の snapper は .snapshots を作らない。tmpfiles の v は btrfs 上で subvolume を作る。
  # ~/Dropbox は別 subvolume なので @home のスナップショットには含まれない。
  systemd.tmpfiles.rules = [ "v /home/.snapshots 0750 root root -" ];
  services.snapper.configs.home = {
    SUBVOLUME = "/home";
    ALLOW_USERS = [ username ];
    TIMELINE_CREATE = true;
    TIMELINE_CLEANUP = true;
    TIMELINE_LIMIT_HOURLY = 12;
    TIMELINE_LIMIT_DAILY = 14;
    TIMELINE_LIMIT_WEEKLY = 4;
    TIMELINE_LIMIT_MONTHLY = 3;
    TIMELINE_LIMIT_YEARLY = 0;
  };

  # Dropbox LANSync: TCP=peer転送, UDP=ブロードキャスト発見
  # 6600: MPD (netbird + LAN からのアクセスを許可)
  networking.firewall = {
    allowedTCPPorts = [
      17500
      6600
    ];
    allowedUDPPorts = [ 17500 ];
  };

  # Protonmail Bridge (127.0.0.1:1143 STARTTLS) の自己署名 CA。
  # msgvault 等が daemon 経由でシステム CA ストアを見るため、
  # 個別に SSL_CERT_FILE を渡さずに済むよう system-wide で信頼させる。
  security.pki.certificateFiles = [ ./protonmail-bridge-ca.crt ];

  users.users."${username}" = {
    extraGroups = [
      "wheel"
      "networkmanager"
      "docker"
      "libvirtd"
      "video" # backlight brightness write access (see modules/hardware/power-management.nix)
      "tss"
    ];
    linger = true;
    # Declarative authorized_keys. Lives at /etc/ssh/authorized_keys.d/<user>;
    # the manual ~/.ssh/authorized_keys is still read by sshd until removed,
    # so it is safe to roll this out before cleaning up the manual file.
    openssh.authorizedKeys.keys = with pubkeys; [
      hosts.workMacRsa
      hosts.sunflowerWslRsa
      hosts.hydrangeaRsa
      mobile.moshiAndroid
      mobile.zfold7SshTerm
      mobile.iphone13miniSshTerm
    ];
  };

  home-manager.users."${username}" = import ./home-manager.nix;
}
