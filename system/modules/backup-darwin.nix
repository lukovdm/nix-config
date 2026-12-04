# argon: daily borg backup of /Users/luko to krypton, like backup.nix on
# barium. nix-darwin has no services.borgbackup, so this is a launchd agent
# running a script.
#
# One-time setup:
#   - SSH key ~/.ssh/borg_ed25519 (no passphrase, it runs unattended); its
#     public key is in borg-server.nix (repos.argon).
#   - Tailscale running, so "krypton" resolves via MagicDNS.
#   - Full Disk Access (System Settings → Privacy & Security) for /bin/bash,
#     which runs the job; without it macOS blocks reading Documents, Desktop,
#     Downloads and parts of Library.
#
# Logs: ~/Library/Logs/borgbackup.log. Run now:
#   launchctl kickstart gui/$(id -u)/org.nixos.borgbackup
{ pkgs, ... }:
let
  home = "/Users/luko";
  repo = "borg@krypton:/bigmedia/backup/argon";

  excludes = [
    "${home}/.Trash"
    "${home}/.cache"
    "${home}/.npm/_cacache"
    "${home}/Library/Caches"
    "${home}/Library/Logs"
    "${home}/Library/Application Support/Steam/steamapps"
    "${home}/Library/Application Support/Code/Cache"
    "${home}/Library/Application Support/Code/CachedData"
    "${home}/Library/Application Support/Code/CachedExtensionVSIXs"
    # macOS-protected app data (Mail, Messages, Contacts, iCloud internals,
    # sandboxed app containers): unreadable even with Full Disk Access in
    # practice, and mostly synced via iCloud.
    "${home}/Library/Containers"
    "${home}/Library/Group Containers"
    "${home}/Library/Daemon Containers"
    "${home}/Library/ContainerManager"
    "${home}/Library/Mail"
    "${home}/Library/Metadata"
    "${home}/Library/Biome"
    "${home}/Library/IntelligencePlatform"
    "${home}/Library/IdentityServices"
    "${home}/Library/Accounts"
    "${home}/Library/Application Support/AddressBook"
    "${home}/Library/Application Support/CallHistoryDB"
    "${home}/Library/Application Support/FaceTime"
    "${home}/Library/Application Support/Knowledge"
    "${home}/Library/Application Support/com.apple.sharedfilelist"
    "${home}/Library/Application Support/FileProvider"
    "${home}/Library/Application Support/CloudDocs"
    "${home}/Library/Application Support/DifferentialPrivacy"
    "${home}/Library/Application Support/CallHistoryTransactions"
    "${home}/Library/Application Support/com.apple.AuthenticationServices"
    "${home}/Library/Application Support/com.apple.avfoundation"
    "${home}/Library/AppleMediaServices"
    "${home}/Library/Assistant"
    "${home}/Library/Cookies"
    "${home}/Library/CoreFollowUp"
    "${home}/Library/DoNotDisturb"
    "${home}/Library/DuetExpertCenter"
    "${home}/Library/HomeKit"
    "${home}/Library/Messages"
    "${home}/Library/PersonalizationPortrait"
    "${home}/Library/Safari"
    "${home}/Library/Sharing"
    "${home}/Library/Shortcuts"
    "${home}/Library/StatusKit"
    "${home}/Library/Suggestions"
    "${home}/Library/Trial"
    "${home}/Library/Weather"
    "${home}/Library/com.apple.aiml.instrumentation"
    # iCloud Drive: already in the cloud, and files not downloaded locally
    # fail with "Resource deadlock avoided".
    "${home}/Library/Mobile Documents"
  ]
  ++ map (p: "${home}/Library/Preferences/com.apple.${p}.plist") [
    "AddressBook"
    "MobileSMS"
    "homed"
    "homed.notbackedup"
    "madrid"
  ]
  ++ [
    # Rebuildable project directories.
    "sh:**/node_modules"
    "sh:**/.venv"
    "sh:**/venv"
    "sh:**/.direnv"
    "sh:**/.tox"
    "sh:**/_build"
    "sh:**/__pycache__"
    "sh:**/.pytest_cache"
    "sh:**/.ruff_cache"
    "sh:**/.lake" # Lean build output
  ];

  script = pkgs.writeShellScript "borgbackup-argon" ''
    set -u
    export PATH=${pkgs.lib.makeBinPath [ pkgs.borgbackup pkgs.openssh pkgs.coreutils ]}:/usr/bin:/bin
    export BORG_REPO=${pkgs.lib.escapeShellArg repo}
    export BORG_RSH="ssh -i ${home}/.ssh/borg_ed25519 -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=20"
    export BORG_UNKNOWN_UNENCRYPTED_REPO_ACCESS_IS_OK=yes

    echo "=== $(date) ==="

    # Right after wake, Wi-Fi/Tailscale may not be up yet: wait up to
    # 10 minutes for krypton's SSH port before giving up until tomorrow.
    tries=0
    until /usr/bin/nc -z -G 5 krypton 22 >/dev/null 2>&1; do
      tries=$((tries + 1))
      if [ $tries -ge 20 ]; then
        echo "krypton unreachable (Tailscale off or offline?), skipping"
        exit 1
      fi
      sleep 30
    done

    # First run: create the repo (unencrypted, like barium's).
    borg info >/dev/null 2>&1 || borg init --encryption=none || exit 1

    borg create --verbose --stats --compression auto,zstd \
      --checkpoint-interval 600 --exclude-caches \
      ${pkgs.lib.concatMapStringsSep " " (e: "--exclude ${pkgs.lib.escapeShellArg e}") excludes} \
      '::argon-{now:%Y-%m-%dT%H:%M:%S}' ${home}
    status=$?
    # 0 = ok, 1 = warnings (e.g. a file vanished mid-backup), 2 = error.
    [ $status -ge 2 ] && exit $status

    borg prune --list --glob-archives 'argon-*' \
      --keep-within 1d --keep-daily 7 --keep-weekly 4 --keep-monthly -1
    borg compact
    exit $status
  '';
in
{
  environment.systemPackages = [ pkgs.borgbackup ];

  # krypton's host key, so the unattended ssh never stops at a prompt.
  programs.ssh.knownHosts.krypton = {
    hostNames = [ "krypton" ];
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBzRcGZDlGRceEt3NwXdtfEpiXWWocC3t6U3XSx8ToKz";
  };

  launchd.user.agents.borgbackup = {
    serviceConfig = {
      ProgramArguments = [ "/bin/bash" "${script}" ];
      # Daily at 12:30; if the Mac was asleep then, launchd runs it on wake.
      StartCalendarInterval = [ { Hour = 12; Minute = 30; } ];
      StandardOutPath = "${home}/Library/Logs/borgbackup.log";
      StandardErrorPath = "${home}/Library/Logs/borgbackup.log";
      ProcessType = "Background";
      LowPriorityIO = true;
      Nice = 10;
    };
  };
}
