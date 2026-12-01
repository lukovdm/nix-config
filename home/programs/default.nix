{ config, pkgs, inputs, ... }:
{
  imports = [
    # Desktop environment
    ./kde
  ];

  programs.firefox = {
    enable = true;
    # Keep the pre-26.05 profile location; the new default is under
    # $XDG_CONFIG_HOME and would need ~/.mozilla/firefox moved by hand.
    configPath = ".mozilla/firefox";

    # Point home-manager at the profile directory that already exists, rather
    # than letting it create a fresh one named after the attribute.
    profiles.default = {
      path = "mib8vzmj.default-1781804192767";
      isDefault = true;
    };
  };

  # Theme that profile; without this stylix warns that it has no profile to
  # write to.
  stylix.targets.firefox.profileNames = [ "default" ];

  # Stylix can only theme Qt through qt5ct/qt6ct, and it detects the Plasma
  # session as platform "kde", where it does nothing but set these two values.
  # Set them directly and let plasma-manager own the Qt look.
  stylix.targets.qt.enable = false;
  qt = {
    enable = true;
    platformTheme.name = "kde";
    style.name = "breeze";
  };

  programs.vscode = {
    package = pkgs.unstable.vscode;
    # Shared settings/extensions are in ./vscode.nix; this points nixd's option
    # completion at barium's own config.
    profiles.default.userSettings."nix.serverSettings".nixd.options =
      let
        # This flake's store copy as of the last rebuild; narHash makes the
        # reference locked so nixd's pure evaluation accepts it.
        flake = ''(builtins.getFlake "path:${inputs.self.outPath}?narHash=${inputs.self.narHash}")'';
        barium = "${flake}.nixosConfigurations.barium";
      in
      {
        nixos.expr = "${barium}.options";
        home-manager.expr = "${barium}.options.home-manager.users.type.getSubOptions []";
      };
  };
}
