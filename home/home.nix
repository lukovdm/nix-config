{ config, pkgs, lib, ... }:
let
  # texlive.combine is deprecated (removed in 27.05); texliveFull is the
  # scheme-full environment.
  tex = pkgs.unstable.texliveFull;

  pycharm = pkgs.unstable.jetbrains.pycharm.overrideAttrs
    (attrs: {
      buildInputs = (attrs.buildInputs or [ ]) ++ (with pkgs; [
        stdenv.cc.cc.lib
        libsecret
        e2fsprogs
        libnotify
        linux-pam
        audit
      ]);

      # NOTE(Sem Mulder): Hacky way to disable LD_LIBRARY_PATH.
      installPhase = lib.replaceStrings [ "LD_LIBRARY_PATH" ] [ "WRONG_LD_LIBRARY_PATH" ] attrs.installPhase;
    });

  # Orca crashes in Mesa (thumbnail rendering) when running natively on
  # Wayland/EGL (new in 2.4); force XWayland like pre-2.4 releases did.
  orca-slicer = pkgs.symlinkJoin {
    name = "orca-slicer";
    paths = [ pkgs.unstable.orca-slicer ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      wrapProgram $out/bin/orca-slicer --set GDK_BACKEND x11
    '';
  };

  webstorm = pkgs.unstable.jetbrains.webstorm.overrideAttrs
    (attrs: {
      buildInputs = (attrs.buildInputs or [ ]) ++ (with pkgs; [
        stdenv.cc.cc.lib
        libsecret
        e2fsprogs
        libnotify
        linux-pam
        audit
      ]);

      # NOTE(Sem Mulder): Hacky way to disable LD_LIBRARY_PATH.
      installPhase = lib.replaceStrings [ "LD_LIBRARY_PATH" ] [ "WRONG_LD_LIBRARY_PATH" ] attrs.installPhase;
    });

  clion = pkgs.unstable.jetbrains.clion.overrideAttrs
    (attrs: {
      buildInputs = (attrs.buildInputs or [ ]) ++ (with pkgs; [
        stdenv.cc.cc.lib
        libsecret
        e2fsprogs
        libnotify
        linux-pam
        audit
      ]);

      # NOTE(Sem Mulder): Hacky way to disable LD_LIBRARY_PATH.
      installPhase = lib.replaceStrings [ "LD_LIBRARY_PATH" ] [ "WRONG_LD_LIBRARY_PATH" ] attrs.installPhase;
    });
in
{
  imports = [
    ./programs
    ./services
  ];

  # nixpkgs config is inherited from system via home-manager.useGlobalPkgs
  # nixpkgs.config.allowUnfree = true;  # set at system level
  # nixpkgs.config.android_sdk.accept_license = true;  # set at system level

  home = {
    username = "luko";
    homeDirectory = "/home/luko";

    # Home manager version
    stateVersion = "21.11";

    sessionVariables = {
      EDITOR = "vim";
    };

    # Install home packages
    packages = with pkgs; [
      spotify
      vlc
      calibre
      gnucash
      prismlauncher
      tor-browser
      zen-browser
      betaflight-configurator
      ffmpeg
      moonlight-qt

      # Socials
      zoom-us
      slack
      mattermost-desktop
      thunderbird
      discord
      unstable.signal-desktop

      # Creative stuff
      libreoffice
      gimp
      inkscape
      openscad
      orca-slicer
      # pkgs.unstable.bambu-studio
      audacity
      blender
      darktable
      darktable-mcp
      darktable-master
      procgen
      obsidian
      sdrpp

      # Programming stuff
      coq
      unstable.zotero
      pycharm
      webstorm
      clion
      nodejs # includes npm
      tex
      autokey
      pkgs.unstable.netlogo
      github-copilot-cli
      unstable.claude-code
      android-studio
      python3

      # Terminal stuff
      fishPlugins.pisces
      fishPlugins.foreign-env
      any-nix-shell
      fzf
      eza
      prettyping
    ];
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
