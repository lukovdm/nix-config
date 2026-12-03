# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, inputs, ... }:
{
  imports = [
    ./modules/networking.nix
    ./modules/mediarr.nix
    ./modules/common.nix
    ./modules/assist.nix
    ./modules/photos.nix
    ./modules/sunshine.nix
    # ./modules/bbg-mm.nix # disabled, see outputs/system-conf.nix
    ./modules/homepage.nix
    # ./modules/webcam.nix
    ./modules/vpn.nix
    # ./modules/nginx.nix
    # ./modules/mattermost.nix
    # ./modules/aimc.nix # disabled, see outputs/system-conf.nix
    ./modules/borg-server.nix
    # ./modules/pocketid.nix
  ];

  # System version, do not update here!
  system.stateVersion = "23.11";

}
