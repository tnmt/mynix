{
  lib,
  username,
  ...
}:
let
  services = import ../../modules/nixos/services;
  pubkeys = import ../../modules/common/ssh-pubkeys.nix;
in
{
  imports = [
    ../../modules/nixos/core
    services.openssh
    services.sozoro-bridge
    services.t3code
    ../../modules/nixos/services/local-https-proxy.nix
    ../../profiles/nixos/wsl.nix
    ../../modules/nixos/remotebuild/builder.nix
  ];

  programs._1password.enable = true;

  system.stateVersion = "25.05";
  wsl.enable = true;

  fileSystems."/" = {
    device = "/dev/sdd";
    fsType = "ext4";
  };

  nix.settings.secret-key-files = "/etc/remotebuild/cache-priv-key.pem";

  services.openssh.ports = [ 2222 ];

  mynix.services = {
    # T3 Code 本体は loopback のみ。NetBird からは下の Caddy (HTTPS) 経由で届く。
    t3code.enable = true;

    # WSL2 は mirrored ネットワークで、Windows 側の NetBird (eth5, 100.67.0.0/16)
    # が見える。Caddy をそのアドレスだけに bind して LAN 側からの接続を防ぐ。
    localHttpsProxy = {
      enable = true;
      virtualHosts."t3-sunflower.mesh.tnmt.info" = {
        upstream = "127.0.0.1:3773";
        acmeDomain = "t3-sunflower.mesh.tnmt.info";
        extraConfig = "bind 100.67.213.214";
      };
    };
  };

  # Bridge の自己署名 CA。Bridge 初回起動後に取り出してこのファイルに置く
  # (手順は PR 本文)。ファイルが無い間は登録しない。
  security.pki.certificateFiles = lib.optional (builtins.pathExists ./protonmail-bridge-ca.crt) ./protonmail-bridge-ca.crt;

  networking.firewall.interfaces.eth5.allowedTCPPorts = [ 443 ];

  mynix.profiles.userTemplates = {
    typesafe = true;
    aikido = true;
    tnmtInfo = true;
    kiseki = true;
  };

  users.users."${username}".openssh.authorizedKeys.keys = with pubkeys; [
    hosts.dahliaRsa
    hosts.hydrangeaRsa
    # Authorize work_mac so ProxyJump via vps01 (used for the auto
    # route switch when outside the home network) can authenticate
    # directly to sunflower without relying on agent forwarding.
    hosts.workMacRsa
    mobile.moshiAndroid
    mobile.zfold7SshTerm
    mobile.iphone13miniSshTerm
  ];

  home-manager.users."${username}" = import ./home-manager.nix;
}
