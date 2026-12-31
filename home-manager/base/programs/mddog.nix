{ inputs, pkgs, ... }:
{
  home.packages = [ inputs.mddog.packages.${pkgs.stdenv.hostPlatform.system}.mddog ];
}
