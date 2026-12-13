{
  config,
  pkgs,
  username,
  ...
}:
let
  loadKeychainAgent = ''
    state="$HOME/.keychain/$(uname -n)-sh"
    if [ -r "$state" ]; then
      # shellcheck source=/dev/null
      . "$state"
    fi

    if [ -z "''${SSH_AUTH_SOCK:-}" ] || [ ! -S "$SSH_AUTH_SOCK" ]; then
      echo "sozoro-bridge: keychain agent unavailable" >&2
      exit 1
    fi
  '';

  sozoroSsh = pkgs.writeShellApplication {
    name = "ssh";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.openssh
    ];
    text = ''
      ${loadKeychainAgent}

      config="$(readlink -f "$HOME/.ssh/config" 2>/dev/null || true)"
      configArgs=()
      if [ -n "$config" ] && [ -r "$config" ]; then
        configArgs=(-F "$config")
      fi

      exec ssh \
        "''${configArgs[@]}" \
        -o IdentityAgent=SSH_AUTH_SOCK \
        -o IdentitiesOnly=yes \
        "$@"
    '';
  };
in
{
  sops = {
    secrets.anthropic_api_key = {
      sopsFile = ../../../secrets/common.yaml;
    };
    secrets.sozoro_bridge_api_key = {
      sopsFile = ../../../secrets/common.yaml;
    };
    templates.sozoroBridgeEnv = {
      content = ''
        ANTHROPIC_API_KEY=${config.sops.placeholder.anthropic_api_key}
        BRIDGE_API_KEY=${config.sops.placeholder.sozoro_bridge_api_key}
      '';
      owner = username;
    };
  };

  systemd.services.sozoro-bridge = {
    description = "Sozoro Bridge Server";
    after = [ "network-online.target" ];
    wants = [ "network-online.target" ];
    wantedBy = [ "multi-user.target" ];
    serviceConfig = {
      Type = "simple";
      User = username;
      ExecStart = "${pkgs.sozoro-bridge}/bin/sozoro-bridge";
      Restart = "on-failure";
      RestartSec = 10;
      EnvironmentFile = config.sops.templates.sozoroBridgeEnv.path;
      Environment = [
        "HOME=/home/${username}"
        "PATH=${sozoroSsh}/bin:/etc/profiles/per-user/${username}/bin:/run/current-system/sw/bin"
        "GIT_SSH_COMMAND=${sozoroSsh}/bin/ssh"
      ];
    };
  };
}
