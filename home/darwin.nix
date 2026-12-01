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
}
