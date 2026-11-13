{ config, lib, pkgs, ... }:
{
  services.borgbackup.jobs.home = {
    paths = "/home/luko";
    encryption.mode = "none";
    environment = {
      BORG_RSH = "ssh -i /home/luko/.ssh/id_rsa";
      # Repo address changed (IP -> hostname); don't stall on borg's prompt
      BORG_RELOCATED_REPO_ACCESS_IS_OK = "yes";
    };
    # "krypton" resolves via MagicDNS, so this works from any network
    repo = "borg@krypton:/bigmedia/backup/barium";
    compression = "auto,zstd";
    extraCreateArgs = "--verbose --stats --checkpoint-interval 600";
    startAt = "daily";
    exclude = [
      ".cache"
      "*/cache2" # firefox
      "*/Cache"
      ".config/Slack/logs"
      ".config/Code/CachedData"
      ".container-diff"
      ".npm/_cacache"
      "*/node_modules"
      "*/bower_components"
      "*/_build"
      "*/.tox"
      "*/venv"
      "*/.venv"
    ];
    user = "luko";
    prune.keep = {
      within = "1d"; # Keep all archives from the last day
      daily = 7;
      weekly = 4;
      monthly = -1; # Keep at least one archive for each month
    };
  };

  systemd.timers."borgbackup-job-home" = {
    timerConfig.Persistent = lib.mkForce true;
  };
}
