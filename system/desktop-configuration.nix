# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ config, pkgs, inputs, ... }:
{
  imports = [
    ./modules/networking.nix
    ./modules/common.nix
    ./modules/backup.nix
    ./modules/desktop-kde.nix
    ./modules/stylix.nix
    ./modules/bluetooth-le-identity-fix.nix
  ];

  hardware.graphics.enable = true;

  # Enable audio
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # LE Audio (LC3 over BAP/CIS). Requires the experimental bluez build in
    # hardware-configurations/barium.nix. Roles are pinned explicitly so BAP
    # stays enabled alongside A2DP/HFP.
    wireplumber.extraConfig."10-bluez-le-audio" = {
      "monitor.bluez.properties" = {
        "bluez5.roles" = [
          "a2dp_sink" "a2dp_source"
          "bap_sink" "bap_source"
          "hfp_hf" "hfp_ag"
        ];
        "bluez5.enable-hw-volume" = true;
      };
    };
  };

  programs.firefox = {
    enable = true;
  };

  # Printing
  services.printing = {
    enable = true;
    drivers = with pkgs; [ gutenprint gutenprintBin hplip hplipWithPlugin epson-escpr ];
    browsedConf = ''
      BrowseRemoteProtocols none
      BrowseLocalProtocols none
      BrowseProtocols none
      BrowseDeny All
      BrowseInterval 100
      BrowseTimeout 300
      BrowsePoll nautilus.cosy.sbg.ac.at:443
    '';
  };
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
  # Important to resolve .local domains of printers, otherwise you get an error
  # like  "Impossible to connect to XXX.local: Name or service not known"

  # Enable steam
  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
    dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
  };
  hardware.steam-hardware.enable = true;
  services.joycond.enable = true;

  programs._1password-gui = {
    enable = true;
    polkitPolicyOwners = [ "luko" ];
  };

  programs.gnupg.agent = {
    enable = true;
    enableSSHSupport = true;
  };
  services.pcscd.enable = true;

  hardware.rtl-sdr.enable = true;
  users.users.luko.extraGroups = [ "plugdev" "kvm" ];

  # Add fonts
  fonts = {
    packages = with pkgs; [
      nerd-fonts.fira-code
      nerd-fonts.droid-sans-mono
      nerd-fonts.hack
      noto-fonts
      font-awesome
      roboto-mono
      dejavu_fonts
      xkcd-font
    ];
  };

  # Enable docker
  virtualisation.docker.enable = true;

  # PlatformIO
  services.udev.packages = [ pkgs.platformio ];

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    libice
    icu
    libz
    fontconfig
    libx11
    libsm
  ];

  hardware.keyboard.qmk.enable = true;

  # System version, do not update here!
  system.stateVersion = "22.05";

}

