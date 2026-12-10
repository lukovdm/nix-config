# Home-manager config shared by barium (NixOS) and argon (macOS): shell, git
# and CLI tools. Anything graphical or Linux-only stays in home.nix /
# programs/default.nix.
{ config, pkgs, lib, ... }:
{
  imports = [
    ./programs/fish
    ./programs/vscode.nix
    ./programs/ssh.nix
  ];

  home = {
    username = "luko";

    sessionVariables = {
      EDITOR = "vim";
    };

    packages = with pkgs; [
      ffmpeg
      nodejs # includes npm
      python3

      # LaTeX: scheme-full (every TeX Live package), incl. latexmk, biber.
      unstable.texliveFull
      github-copilot-cli
      unstable.claude-code

      # Terminal stuff
      fishPlugins.pisces
      fishPlugins.foreign-env
      any-nix-shell
      fzf
      eza
      prettyping
    ];
  };

  # Claude Code settings (CLI and the VS Code extension both read
  # ~/.claude/settings.json). Merged in rather than linked: Claude Code writes
  # to the file itself, and it holds secrets that must stay out of the store.
  home.activation.claudeCodeSettings =
    let
      settings = builtins.toJSON {
        promptSuggestionEnabled = false; # no suggested next prompt
        remoteControlAtStartup = true; # always enable Remote Control
      };
    in
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      f="$HOME/.claude/settings.json"
      run mkdir -p "$HOME/.claude"
      [ -s "$f" ] || echo '{}' > "$f"
      tmp=$(mktemp)
      ${pkgs.jq}/bin/jq --argjson s ${lib.escapeShellArg settings} '. * $s' "$f" > "$tmp" \
        && run mv "$tmp" "$f" || rm -f "$tmp"
    '';

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "Luko van der Maas";
      user.email = "git@luko.dev";
      init.defaultBranch = "main";
    };
    # Global ignores (~/.config/git/ignore), for every repo.
    ignores = [ ".DS_Store" ];
  };

  programs.gh = {
    enable = true;
  };

  programs.htop = {
    enable = true;
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.nix-index = {
    enable = true;
    enableFishIntegration = true;
  };

  # Let Home Manager install and manage itself.
  programs.home-manager.enable = true;
}
