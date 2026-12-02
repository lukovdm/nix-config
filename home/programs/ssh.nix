# ~/.ssh/config for barium and argon.
{ ... }:
let
  # University hosts behind the lilo jump host.
  viaLilo = hostname: {
    HostName = hostname;
    User = "luko";
    IdentityFile = "~/.ssh/id_ed25519";
    PubkeyAcceptedAlgorithms = "+ssh-ed25519";
    ProxyJump = "lilo";
    ForwardAgent = true;
    ControlMaster = "auto";
    ControlPath = "~/.ssh/sockets/%r@%h:%p";
  };
in
{
  programs.ssh = {
    enable = true;
    # Don't add home-manager's legacy defaults for "Host *".
    enableDefaultConfig = false;

    # Top-of-file options, before any Host block.
    extraOptionOverrides = {
      # UseKeychain only exists in Apple's OpenSSH; let Linux ssh skip it.
      IgnoreUnknown = "UseKeychain";
      PubkeyAcceptedAlgorithms = "+ssh-ed25519";
      CanonicalDomains = "science.ru.nl";
      CanonicalizeFallbackLocal = "yes";
      CanonicalizeHostname = "yes";
    };

    settings = {
      "github.com" = {
        AddKeysToAgent = "yes";
        UseKeychain = "yes";
        IdentityFile = "~/.ssh/id_ed25519";
      };

      # reMarkable tablet over USB
      "rm 10.11.99.1" = {
        User = "root";
        HostKeyAlgorithms = "+ssh-rsa";
        PubkeyAcceptedKeyTypes = "+ssh-rsa";
      };

      "lilo*" = {
        User = "lukomaas";
        IdentityFile = "~/.ssh/id_ed25519";
        ForwardAgent = true;
        ControlMaster = "auto";
        ControlPath = "~/.ssh/sockets/%r@%h:%p";
      };

      ernie = viaLilo "ernie.cs.ru.nl";
      pino = viaLilo "131.174.142.173";
      graaftel = viaLilo "graaftel.science.ru.nl";
    };
  };

  # ControlPath needs the directory to exist.
  home.file.".ssh/sockets/.keep".text = "";
}
