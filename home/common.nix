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
