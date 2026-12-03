{
  description = "Luko's system configuration";

  inputs = {
    nixpkgs.url = "nixpkgs/nixos-26.05";
    nixpkgs-unstable.url = "nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    fish-bobthefish-theme = {
      url = "github:gvolpe/theme-bobthefish";
      flake = false;
    };

    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # bbg-mm = {
    #   url = "github:lukovdm/bbg_mm";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    zen-browser = {
      url = "github:youwen5/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # aimc = {
    #   url = "github:lukovdm/AIMC";
    #   inputs.nixpkgs.follows = "nixpkgs-unstable";
    # };

    niri = {
      url = "github:sodiboo/niri-flake";
    };

    stylix = {
      url = "github:nix-community/stylix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # macOS (argon). The -darwin branch only advances once the Darwin
    # binaries are built, unlike nixos-* which is gated on Linux tests.
    nixpkgs-darwin.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs-darwin";
    };

    nix-homebrew.url = "github:zhaofengli/nix-homebrew";

    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };

    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
  };

  outputs = inputs:
    let
      system = "x86_64-linux";
      # Takes the platform from the package set it is applied to, so the same
      # overlay works for the NixOS hosts and for argon (aarch64-darwin).
      overlay-unstable = final: prev: {
        unstable = import inputs.nixpkgs-unstable {
          system = prev.stdenv.hostPlatform.system;
          config.allowUnfree = true;
          # Matched by name, not "<name>-<version>": broadcom-sta carries the
          # kernel release in its version, so a pinned entry breaks at every
          # kernel bump. Defining this predicate replaces
          # `permittedInsecurePackages` entirely.
          config.allowInsecurePredicate =
            pkg:
            builtins.elem (inputs.nixpkgs-unstable.lib.getName pkg) [
              "broadcom-sta"
              "aspnetcore-runtime-wrapped"
              # zotero 10 bundles Firefox ESR 140, EOL since 2026-10-13.
              "firefox-esr-140-bin-unwrapped"
            ];
        };
      };
    in
    {
      nixosConfigurations = (
        import ./outputs/system-conf.nix {
          inherit inputs system overlay-unstable;
        }
      );

      darwinConfigurations = (
        import ./outputs/darwin-conf.nix {
          inherit inputs overlay-unstable;
        }
      );
    };
}
