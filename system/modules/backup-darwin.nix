# argon: daily backups of /Users/luko to two places, sharing one exclude
# list and one retention policy. nix-darwin has no services.borgbackup, so
# each is a launchd agent running a script.
#
#   - borg to krypton (like backup.nix on barium), unencrypted.
#   - restic to SURFdrive (WebDAV, no shell there so no borg), through
#     rclone's restic backend; encrypted, as restic always is.
#
# One-time setup:
#   - Full Disk Access (System Settings → Privacy & Security) for /bin/bash,
#     which runs both jobs; without it macOS blocks reading Documents,
#     Desktop, Downloads and parts of Library.
#   - borg: SSH key ~/.ssh/borg_ed25519 (no passphrase, it runs
#     unattended); its public key is in borg-server.nix (repos.argon).
#     Tailscale running, so "krypton" resolves via MagicDNS.
#   - restic: the agenix secret surfdrive-backup.age (see secrets.nix) with
#     the SURFdrive WebDAV user/password and the restic repo password. Keep
#     a copy of RESTIC_PASSWORD elsewhere (1Password): without it the
#     SURFdrive backup cannot be restored.
#
# Logs: ~/Library/Logs/{borgbackup,restic-surfdrive}.log. Run now:
#   launchctl kickstart gui/$(id -u)/org.nixos.borgbackup
#   launchctl kickstart gui/$(id -u)/org.nixos.restic-surfdrive
{ config, pkgs, lib, inputs, ... }:
let
  home = "/Users/luko";
  repo = "borg@krypton:/bigmedia/backup/argon";

  # SURFdrive's WebDAV endpoint (per SURF's rclone page), completed with the
  # WebDAV user name from the agenix secret.
  surfdriveUrl = "https://surfdrive.surf.nl/remote.php/dav/files/";
  resticRepo = "rclone:surfdrive:backups/argon";

  # Both repos: every archive from the last day, then 7 daily, 4 weekly and
  # all monthly ones (-1 = unlimited).
  retention = { within = "1d"; daily = 7; weekly = 4; monthly = -1; };
  # borg spells "no limit" -1, restic "unlimited".
  keepArgs = unlimited: lib.concatStringsSep " " (lib.mapAttrsToList
    (k: v: "--keep-${k} ${if v == -1 then unlimited else toString v}") retention);

  # Absolute paths to skip.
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
  ;

  # Rebuildable project directories, skipped wherever they occur.
  excludeNames = [
    "node_modules"
    ".venv"
    "venv"
    ".direnv"
    ".tox"
    "_build"
    "__pycache__"
    ".pytest_cache"
    ".ruff_cache"
    ".lake" # Lean build output
  ];

  # The same excludes in each tool's syntax. A restic pattern without a
  # slash matches at any depth; borg needs sh:**/.
  excludeArgs = namePattern:
    lib.concatMapStringsSep " " (e: "--exclude ${lib.escapeShellArg e}")
      (excludes ++ map namePattern excludeNames);
  borgExcludes = excludeArgs (n: "sh:**/${n}");
  resticExcludes = excludeArgs (n: n);

  # Right after wake, Wi-Fi/Tailscale may not be up yet: wait up to 10
  # minutes for the host's port before giving up until the next day.
  waitFor = host: port: ''
    tries=0
    until /usr/bin/nc -z -G 5 ${host} ${toString port} >/dev/null 2>&1; do
      tries=$((tries + 1))
      if [ $tries -ge 20 ]; then
        echo "${host} unreachable (offline?), skipping"
        exit 1
      fi
      sleep 30
    done
  '';

  # A daily launchd agent running `script`; if the Mac was asleep at the
  # time, launchd runs it on wake.
  mkAgent = name: { Hour, Minute }: script: {
    serviceConfig = {
      ProgramArguments = [ "/bin/bash" "${script}" ];
      StartCalendarInterval = [ { inherit Hour Minute; } ];
      StandardOutPath = "${home}/Library/Logs/${name}.log";
      StandardErrorPath = "${home}/Library/Logs/${name}.log";
      ProcessType = "Background";
      LowPriorityIO = true;
      Nice = 10;
    };
  };


  borgScript = pkgs.writeShellScript "borgbackup-argon" ''
    set -u
    export PATH=${lib.makeBinPath [ pkgs.borgbackup pkgs.openssh pkgs.coreutils ]}:/usr/bin:/bin
    export BORG_REPO=${lib.escapeShellArg repo}
    export BORG_RSH="ssh -i ${home}/.ssh/borg_ed25519 -o IdentitiesOnly=yes -o BatchMode=yes -o ConnectTimeout=20"
    export BORG_UNKNOWN_UNENCRYPTED_REPO_ACCESS_IS_OK=yes

    echo "=== $(date) ==="
    ${waitFor "krypton" 22}

    # First run: create the repo (unencrypted, like barium's).
    borg info >/dev/null 2>&1 || borg init --encryption=none || exit 1

    borg create --verbose --stats --compression auto,zstd \
      --checkpoint-interval 600 --exclude-caches \
      ${borgExcludes} \
      '::argon-{now:%Y-%m-%dT%H:%M:%S}' ${home}
    status=$?
    # 0 = ok, 1 = warnings (e.g. a file vanished mid-backup), 2 = error.
    [ $status -ge 2 ] && exit $status

    borg prune --list --glob-archives 'argon-*' ${keepArgs "-1"}
    borg compact
    exit $status
  '';

  resticScript = pkgs.writeShellScript "restic-surfdrive-argon" ''
    set -u
    export PATH=${lib.makeBinPath [ pkgs.restic pkgs.rclone pkgs.coreutils ]}:/usr/bin:/bin

    # SURFDRIVE_USER, SURFDRIVE_PASS, RESTIC_PASSWORD.
    set -a
    . ${config.age.secrets.surfdrive-backup.path} || exit 1
    set +a

    # rclone remote "surfdrive" from the environment, so no rclone.conf.
    # rclone wants the password obscured; read it from stdin so it never
    # shows up in the process list.
    export RCLONE_CONFIG_SURFDRIVE_TYPE=webdav
    export RCLONE_CONFIG_SURFDRIVE_URL=${lib.escapeShellArg surfdriveUrl}"$SURFDRIVE_USER"
    export RCLONE_CONFIG_SURFDRIVE_VENDOR=nextcloud
    export RCLONE_CONFIG_SURFDRIVE_USER="$SURFDRIVE_USER"
    RCLONE_CONFIG_SURFDRIVE_PASS=$(printf %s "$SURFDRIVE_PASS" | rclone obscure -) || exit 1
    export RCLONE_CONFIG_SURFDRIVE_PASS
    unset SURFDRIVE_PASS
    # SURF: stick to one SURFdrive back end (else files get locked between
    # back ends), and allow 10 min per GB; restic's packs are 64 MiB.
    # restic's `rclone serve restic` child inherits these.
    export RCLONE_USE_COOKIES=true
    export RCLONE_TIMEOUT=15m

    export RESTIC_REPOSITORY=${lib.escapeShellArg resticRepo}
    # Bigger pack files: fewer files for ownCloud to keep track of.
    export RESTIC_PACK_SIZE=64

    echo "=== $(date) ==="
    ${waitFor "surfdrive.surf.nl" 443}

    # First run: create the repo.
    restic cat config >/dev/null 2>&1 || restic init || exit 1

    restic backup --verbose --host argon --exclude-caches \
      ${resticExcludes} \
      ${home}
    status=$?
    # 0 = ok, 3 = snapshot made but some files unreadable, else error.
    [ $status -ne 0 ] && [ $status -ne 3 ] && exit $status

    restic forget --host argon --prune ${keepArgs "unlimited"}
    exit $status
  '';
in
{
  imports = [ inputs.agenix.darwinModules.default ];

  environment.systemPackages = [
    pkgs.borgbackup
    pkgs.restic
    inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];

  # Decrypted with argon's SSH host key (agenix's default on macOS) to
  # /run/agenix/surfdrive-backup, readable by luko only.
  age.secrets.surfdrive-backup = {
    file = ../../secrets/surfdrive-backup.age;
    owner = "luko";
  };

  # krypton's host key, so the unattended ssh never stops at a prompt.
  programs.ssh.knownHosts.krypton = {
    hostNames = [ "krypton" ];
    publicKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBzRcGZDlGRceEt3NwXdtfEpiXWWocC3t6U3XSx8ToKz";
  };

  launchd.user.agents.borgbackup = mkAgent "borgbackup" { Hour = 12; Minute = 30; } borgScript;
  # An hour later, so the two don't compete for the uplink.
  launchd.user.agents.restic-surfdrive = mkAgent "restic-surfdrive" { Hour = 13; Minute = 30; } resticScript;
}
