{ pkgs }:

let
  src = pkgs.fish-bobthefish-theme;
in
{
  # home-manager's plugin loader only puts <plugin>/functions on
  # $fish_function_path, but bobthefish ships fish_prompt.fish,
  # fish_right_prompt.fish, fish_title.fish … at the repo root. Copy those into
  # functions/ so fish autoloads the real prompt.
  theme = {
    name = "theme-bobthefish";
    src = pkgs.runCommand "theme-bobthefish" { } ''
      mkdir -p $out/functions
      cp -r ${src}/functions/. $out/functions/
      cp ${src}/*.fish $out/functions/
    '';
  };
}
