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
        # Loads a project's .envrc / flake devShell into VS Code, so clangd,
        # CMake and Python see the Nix shell's tools and variables.
        pkgs.unstable.vscode-extensions.mkhl.direnv
      ]
      # C++
      ++ (with pkgs.unstable.vscode-extensions; [
        llvm-vs-code-extensions.vscode-clangd # uses the clangd on PATH (from direnv)
        ms-vscode.cmake-tools
        vadimcn.vscode-lldb
      ])
      # Python
      ++ (with pkgs.unstable.vscode-extensions; [
        ms-python.python
        ms-python.vscode-pylance
        ms-python.black-formatter
        ms-toolsai.jupyter
      ])
      # LaTeX (compiles with latexmk from texliveFull in common.nix)
      ++ (with pkgs.unstable.vscode-extensions; [
        james-yu.latex-workshop
        tecosaur.latex-utilities
      ]);

      userSettings = {
        # Integrated terminal runs fish (system fish exists on both hosts).
        "terminal.integrated.profiles.osx".fish.path = "/run/current-system/sw/bin/fish";
        "terminal.integrated.profiles.linux".fish.path = "/run/current-system/sw/bin/fish";
        "terminal.integrated.defaultProfile.osx" = "fish";
        "terminal.integrated.defaultProfile.linux" = "fish";

        # Save when the editor loses focus (another tab, the terminal, a panel).
        "files.autoSave" = "onFocusChange";

        "git.autofetch" = true;
        "git.confirmSync" = false;
        "git.enableSmartCommit" = true;

        # Built-in Copilot chat off; Claude Code in the panel instead.
        "chat.disableAIFeatures" = true;
        "claudeCode.preferredLocation" = "panel";
        "claudeCode.hideOnboarding" = true;

        "nix.enableLanguageServer" = true;
        "nix.serverPath" = "nixd";
        # nixd answers go-to-definition on strings/keywords/attr names with an
        # "unknown node type" error; nix-ide would surface each one.
        "nix.hiddenLanguageServerErrors" = [
          "textDocument/definition"
          "textDocument/documentSymbol"
        ];
        "nix.serverSettings".nixd.formatting.command = [ "nixfmt" ];
      };
    };
  };
}
