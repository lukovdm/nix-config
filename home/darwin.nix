# Home-manager entry point for argon (macOS).
{ config, pkgs, lib, ... }:
{
  imports = [
    ./common.nix
  ];

  home = {
    homeDirectory = "/Users/luko";
    stateVersion = "26.05";

    packages = with pkgs; [
    ];
  };

  # On macOS (stateVersion >= 26.05) home-manager uses the system `man`
  # (programs.man.package = null), so the apropos cache the fish module
  # enables can't be built; turn it off to silence the warning.
  programs.man.generateCaches = false;
}
