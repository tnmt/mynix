{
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
    services.ccpocket-bridge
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

  # WSL2 は mirrored ネットワークで、Windows 側の NetBird (eth5, 100.67.0.0/16)
  # が見える。そのアドレスだけに bind して LAN 側からの接続を防ぐ。
  mynix.services = {
    t3code = {
      enable = true;
      host = "100.67.213.214";
    };

    # Linked environments 用。HTTPS も NetBird のアドレスだけで待ち受ける。
    localHttpsProxy = {
      enable = true;
      virtualHosts."t3-sunflower.mesh.tnmt.info" = {
        upstream = "100.67.213.214:3773";
        acmeDomain = "t3-sunflower.mesh.tnmt.info";
        extraConfig = "bind 100.67.213.214";
      };
    };
  };

  networking.firewall.interfaces.eth5.allowedTCPPorts = [ 443 ];

  mynix.profiles.userTemplates = {
    typesafe = true;
    aikido = true;
    tnmtInfo = true;
    kiseki = true;
  };

  users.users."${username}".openssh.authorizedKeys.keys = with pubkeys; [
    hosts.dahlia
    hosts.hydrangea
    # Authorize work_mac so ProxyJump via vps01 (used for the auto
    # route switch when outside the home network) can authenticate
    # directly to sunflower without relying on agent forwarding.
    hosts.work_mac
    mobile.moshiAndroid
    mobile.zfold7SshTerm
    mobile.iphone13miniSshTerm
  ];

  home-manager.users."${username}" = import ./home-manager.nix;
}
