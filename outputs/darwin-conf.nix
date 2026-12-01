{ inputs, overlay-unstable, ... }:
{
  argon = inputs.nix-darwin.lib.darwinSystem {
    system = "aarch64-darwin";
    specialArgs = { inherit inputs; };
    modules = [
      {
        nixpkgs.config.allowUnfree = true;
        nixpkgs.overlays = [
          overlay-unstable
          (f: p: { inherit (inputs) fish-bobthefish-theme; })
        ];
      }
      inputs.nix-homebrew.darwinModules.nix-homebrew
      inputs.home-manager.darwinModules.home-manager
      {
        home-manager.useGlobalPkgs = true;
        home-manager.useUserPackages = true;
        home-manager.backupFileExtension = "hm-backup";
        home-manager.extraSpecialArgs = { inherit inputs; };
        home-manager.users.luko = import ../home/darwin.nix;
      }
      ../system/darwin-configuration.nix
    ];
  };
}
