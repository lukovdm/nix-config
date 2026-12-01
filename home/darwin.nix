# Home-manager entry point for argon (macOS).
{ config, pkgs, lib, inputs, ... }:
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

  programs.vscode = {
    # Installed by the visual-studio-code Homebrew cask; home-manager only
    # manages settings and extensions (shared ones in programs/vscode.nix).
    package = null;
    profiles.default.userSettings = {
      # Same fonts stylix sets on barium; the terminal and other monospace
      # UI fall back to editor.fontFamily.
      "editor.fontFamily" = "FiraCode Nerd Font";
      "editor.fontSize" = 14;
      "chat.editor.fontFamily" = "FiraCode Nerd Font";
      "scm.inputFontFamily" = "FiraCode Nerd Font";
      "debug.console.fontFamily" = "FiraCode Nerd Font";
      "nix.serverSettings".nixd.options =
        let
          flake = ''(builtins.getFlake "path:${inputs.self.outPath}?narHash=${inputs.self.narHash}")'';
          argon = "${flake}.darwinConfigurations.argon";
        in
        {
          nix-darwin.expr = "${argon}.options";
          home-manager.expr = "${argon}.options.home-manager.users.type.getSubOptions []";
        };
    };
  };
}
