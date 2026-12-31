{
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./atuin.nix
    ./bat.nix
    ./btop.nix
    ./eza.nix
    ./glow.nix
    ./mddog.nix
    ./tig.nix
    ./git.nix
    ./herdr.nix
    ./opencode.nix
    ./ssh-term.nix
    ./ssh.nix
    ./starship
    ./vim.nix
    ./zsh.nix
  ];

  programs = {
    direnv = {
      enable = true;
      enableZshIntegration = true;
      nix-direnv.enable = true;
    };

    fzf = {
      enable = true;
      enableZshIntegration = true;
      historyWidget.command = "";
    };

    zoxide = {
      enable = true;
      enableZshIntegration = true;
      options = [
        "--cmd"
        "j"
      ];
    };

    navi = {
      enable = true;
      enableZshIntegration = true;
    };

  };

  home.packages =
    with pkgs;
    [
      # nix
      cachix
      nh
      sops

      # cui
      file
      forgejo-cli
      gh
      ghq
      git-wt
      mdhq
      roots
      ripgrep
      fd
      wget
      rsync
      tree

      # archiver
      unzip

      # Data format
      jq
      yq-go

      # database
      sqlite

      # SSH
      openssh

      # TLS
      openssl

      # search
      platinum-searcher
    ]
    ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [
      bubblewrap
    ];
}
