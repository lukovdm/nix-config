# VS Code settings and extensions shared by barium and argon. Each host sets
# programs.vscode.package (barium: from nixpkgs; argon: null, the app is a
# Homebrew cask) and "nix.serverSettings".nixd.options for its own config.
#
# settings.json is a read-only link into the Nix store: change settings here,
# not in VS Code's settings UI.
{ pkgs, inputs, ... }:
{
  home.packages = with pkgs; [
    nixd
    nixfmt
  ];

  programs.vscode = {
    enable = true;

    profiles.default = {
      extensions = [
        pkgs.vscode-extensions.jnoortheen.nix-ide
        pkgs.unstable.vscode-extensions.anthropic.claude-code
      ];

      userSettings = {
        # Integrated terminal runs fish (system fish exists on both hosts).
        "terminal.integrated.profiles.osx".fish.path = "/run/current-system/sw/bin/fish";
        "terminal.integrated.profiles.linux".fish.path = "/run/current-system/sw/bin/fish";
        "terminal.integrated.defaultProfile.osx" = "fish";
        "terminal.integrated.defaultProfile.linux" = "fish";

        "git.autofetch" = true;
        "git.confirmSync" = false;
        "git.enableSmartCommit" = true;

        # Built-in Copilot chat off; Claude Code in the panel instead.
        "chat.disableAIFeatures" = true;
        "claudeCode.preferredLocation" = "panel";
        "claudeCode.hideOnboarding" = true;

        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "nixd";
        "nix.serverSettings".nixd.formatting.command = [ "nixfmt" ];
      };
    };
  };
}
