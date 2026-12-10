{ config, pkgs, lib, inputs, ... }:
{
  imports = [
    ./modules/stats.nix
    ./modules/backup-darwin.nix
  ];

  system.stateVersion = 6;

  # Needed by options that act on a user (homebrew, system.defaults).
  system.primaryUser = "luko";

  users.users.luko.home = "/Users/luko";

  networking.hostName = "argon";
  networking.computerName = "argon";
  networking.localHostName = "argon";

  # nix-darwin owns the nix daemon and /etc/nix/nix.conf (taken over from the
  # Lix installer, so `lix-installer repair`/uninstall no longer apply).
  nix = {
    enable = true;
    package = pkgs.lix;

    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      trusted-users = [ "@admin" ];

      # Avoid unwanted garbage collection when using nix-direnv
      keep-outputs = true;
      keep-derivations = true;
    };

    # `nix shell nixpkgs#…` and `<nixpkgs>` use the pinned nixpkgs.
    registry.nixpkgs.flake = inputs.nixpkgs-darwin;
    nixPath = [ "nixpkgs=${inputs.nixpkgs-darwin}" ];

    gc = {
      automatic = true;
      interval = { Weekday = 0; Hour = 3; Minute = 0; };
      options = "--delete-older-than 30d";
    };

    # Not settings.auto-optimise-store: that can corrupt the store on macOS.
    optimise.automatic = true;

    extraOptions = ''
      min-free = ${toString (100 * 1024 * 1024)}
      max-free = ${toString (1024 * 1024 * 1024)}
    '';
  };

  security.pam.services.sudo_local.touchIdAuth = true;

  # programs.fish alone doesn't add fish to /etc/shells on nix-darwin;
  # environment.shells does. Switch to it once with
  #   chsh -s /run/current-system/sw/bin/fish
  programs.fish.enable = true;
  environment.shells = [ pkgs.fish ];

  # nix-darwin only sets PATH when __NIX_DARWIN_SET_ENVIRONMENT_DONE is unset.
  # Terminal can inherit that flag (e.g. when launched by the skhd hotkey)
  # while `login` resets PATH to /usr/bin:/bin:…, so the shell missed brew
  # and the home-manager tools. Redo the setup when the Nix paths are gone.
  programs.fish.shellInit = ''
    if not contains -- /run/current-system/sw/bin $PATH
      set -p fish_function_path ${pkgs.fishPlugins.foreign-env}/share/fish/vendor_functions.d
      fenv source ${config.system.build.setEnvironment} > /dev/null
      set -e fish_function_path[1]
    end
  '';

  environment.systemPackages = with pkgs; [
    vim
    git
  ];

  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
  ];

  # Homebrew itself, installed and pinned by Nix.
  nix-homebrew = {
    enable = true;
    user = "luko";
    taps = {
      "homebrew/homebrew-core" = inputs.homebrew-core;
      "homebrew/homebrew-cask" = inputs.homebrew-cask;
    };
    # Taps come from flake inputs; `brew tap` won't work, add an input instead.
    mutableTaps = false;
  };

  # What Homebrew installs. GUI apps go here; CLI tools come from nixpkgs.
  homebrew = {
    enable = true;
    taps = builtins.attrNames config.nix-homebrew.taps;

    onActivation = {
      # Uninstall Homebrew formulae/casks that are not listed below. Only
      # touches things Homebrew installed, never drag-and-drop apps.
      cleanup = "uninstall";
      autoUpdate = false; # taps are pinned by flake.lock
      upgrade = true;
    };

    # Apps already in /Applications are adopted by `brew bundle` rather than
    # reinstalled (all of these are auto_updates casks, so the version on
    # disk does not need to match the cask's).
    casks = [
      "1password"
      "claude"
      "visual-studio-code"
      "zen"
      "spotify"
      "obsidian"
      "zotero"
      "tailscale-app" # standalone app; approve its network extension on first run
      "steam"
      "upscayl"
      # For agents: runs headless (--headless); Playwright MCP,
      # chrome-devtools-mcp and Puppeteer find it by default.
      "google-chrome"

      # Chat
      "signal"
      "slack"
      "mattermost"
      "zulip"
      "microsoft-outlook"
      "microsoft-teams"
      "zoom"
    ];

    brews = [ ];

    # Mac App Store apps, by id (`mas search <name>`). Needs a signed-in App
    # Store account.
    masApps = { };
  };

  # Menu bar items shown/hidden in System Settings → Menu Bar. macOS 27 stores
  # these per host (ByHost/…<hardware UUID>.plist) with values nix-darwin's
  # controlcenter options (18/24) don't match, so write them as macOS does:
  # 2 = shown, 8 = hidden.
  system.activationScripts.postActivation.text = ''
    asluko() { launchctl asuser "$(id -u -- luko)" sudo --user=luko -- "$@"; }
    asluko defaults -currentHost write com.apple.controlcenter Bluetooth -int 2
    asluko defaults -currentHost write com.apple.controlcenter Siri -int 8
    asluko defaults -currentHost write com.apple.controlcenter Spotlight -int 8
    asluko defaults -currentHost write com.apple.controlcenter Weather -int 8
    asluko defaults -currentHost write com.apple.Spotlight MenuItemHidden -bool true
    asluko killall ControlCenter 2>/dev/null || true

    # Option+1…9 → switch to desktop 1…9 (System Settings → Keyboard → Keyboard
    # Shortcuts → Mission Control). Symbolic hotkey ids 118–126; parameters are
    # (ASCII char, virtual key code, modifier mask; 524288 = Option; Control would be 262144, Command 1048576).
    # -dict-add merges, leaving other customised shortcuts alone.
    ${lib.concatImapStringsSep "\n" (i: keyCode: ''
      asluko defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add ${toString (117 + i)} \
        "<dict><key>enabled</key><true/><key>value</key><dict><key>parameters</key><array><integer>${toString (48 + i)}</integer><integer>${toString keyCode}</integer><integer>524288</integer></array><key>type</key><string>standard</string></dict></dict>"''
    ) [ 18 19 20 21 23 22 26 28 25 ]}
    # Apply without logging out.
    asluko /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
  '';

  # Global hotkeys. skhd needs Accessibility access (System Settings →
  # Privacy & Security → Accessibility); its store path changes when skhd is
  # updated, so re-allow it if the hotkey stops working after an update.
  services.skhd = {
    enable = true;
    skhdConfig = ''
      # Ctrl+Cmd+T: new Terminal window
      ctrl + cmd - t : osascript -e 'tell application "Terminal" to do script ""' -e 'tell application "Terminal" to activate'
    '';
  };

  system.defaults = {
    NSGlobalDomain.AppleInterfaceStyle = "Dark";

    # Menu bar clock: time only, no weekday or date.
    menuExtraClock = {
      IsAnalog = false;
      Show24Hour = true;
      ShowAMPM = false;
      ShowDayOfWeek = false;
      ShowDate = 0; # 0 = when space allows, 1 = always, 2 = never
      ShowSeconds = false;
    };

    # Desktop & Dock → Windows
    # Keep "Displays have separate Spaces" on (each screen has its own
    # desktops). Spanning all screens (true) caused ghost windows with three
    # displays: shown on the wrong desktop, unclickable in Mission Control.
    # Changing this needs a logout.
    spaces.spans-displays = false;

    WindowManager = {
      HideDesktop = true; # hide desktop icons
      EnableTiledWindowMargins = false;
    };

    dock.autohide = true;
    dock.tilesize = 51;

    # Hot corners: 1 off, 2 Mission Control, 3 app windows, 4 desktop,
    # 5 screen saver, 10 display sleep, 11 Launchpad, 12 Notification
    # Center, 13 lock screen, 14 Quick Note.
    dock.wvous-tl-corner = 2;
    dock.wvous-tr-corner = 13;
    dock.wvous-bl-corner = 3;
    dock.show-recents = false;
    dock.mru-spaces = false;
    dock.scroll-to-open = true;

    # Replaces the whole Dock on every switch; apps dragged in by hand are
    # removed again. Finder and Trash are always there.
    dock.persistent-apps = [
      "/Applications/Zen.app"
      "/Applications/Microsoft Outlook.app"
      "/Applications/Claude.app"
      { spacer.small = true; }
      "/Applications/Visual Studio Code.app"
      "/System/Applications/Utilities/Terminal.app"
      "/Applications/Obsidian.app"
      "/Applications/Zotero.app"
      { spacer.small = true; }
      "/Applications/Microsoft Teams.app"
      "/Applications/Slack.app"
      "/Applications/Mattermost.app"
      "/Applications/Zulip.app"
      "/Applications/Signal.app"
      { spacer.small = true; }
      "/Applications/Spotify.app"
      "/System/Applications/System Settings.app"
    ];

    dock.persistent-others = [
      "/Users/luko/Downloads"
    ];
    finder.AppleShowAllExtensions = true;
    finder.FXPreferredViewStyle = "Nlsv";
    NSGlobalDomain.AppleShowAllExtensions = true;
    # Disable "natural" scrolling (trackpad and mouse share this setting).
    NSGlobalDomain."com.apple.swipescrolldirection" = false;

    # System Settings → Keyboard → Text Input → Edit…
    NSGlobalDomain = {
      NSAutomaticCapitalizationEnabled = true;
      NSAutomaticSpellingCorrectionEnabled = true;
      NSAutomaticInlinePredictionEnabled = false; # inline predictive text
      NSAutomaticPeriodSubstitutionEnabled = false; # double space → period
      NSAutomaticQuoteSubstitutionEnabled = false; # smart quotes
      NSAutomaticDashSubstitutionEnabled = false; # smart dashes
    };
  };
}
