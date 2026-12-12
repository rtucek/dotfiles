{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.rtucek.audit.rule;

  ruleType = lib.types.submodule {
    options = {
      triggerUnit = lib.mkOption {
        type = lib.types.str;
        description = ''
          The unit this rule set's own systemd unit is `wantedBy`/`after`. Use `"-.mount"` for paths
          available from early boot (anything not under `/home`), `"home.mount"` for paths that need
          the home filesystem mounted first (LVM-backed, not yet available at `sysinit.target`).
          Required, no default: every rule set must state which case it's in.
        '';
      };

      paths = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = "Individual files to audit for read/write/attribute-change access.";
      };

      dirs = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        description = ''
          Directories to audit recursively. Unlike `paths`, a `dir` watch isn't pinned to a specific
          inode resolved at rule-load time, so it keeps working across generations of whatever's
          underneath (e.g. sops-nix's per-generation secrets directories) without needing a reload.
        '';
      };

      perm = lib.mkOption {
        type = lib.types.str;
        default = "rwa";
        description = ''
          The `auditctl -F perm=` value applied to every path/dir in this rule set.

          `a` (attribute) matches a pure metadata read (e.g. `stat`/`fstatat`) - not just an actual
          attribute change. That makes it noisy for files that get stat'd routinely by unrelated
          software (e.g. `/etc/passwd` by anything doing UID-to-username lookups such as top, htop
          btop and friends).

          Narrow to `"w"` for a world-readable file where only writes are worth catching.
        '';
      };
    };
  };

  mkLines =
    field: auditKey: perm: values:
    lib.concatMap (v: [
      "-a always,exit -F arch=b64 -F ${field}=${v} -F perm=${perm} -F key=${auditKey}"
      "-a always,exit -F arch=b32 -F ${field}=${v} -F perm=${perm} -F key=${auditKey}"
    ]) values;
in
{
  # Note: we can't use `security.audit.rules` for 2 reasons:
  #
  # 1) It's merged into systemd's `audit-rules-nixos.service` unit, which runs immediately after
  # sysinit.target, which is too early for anything under /home as LVM hasn't mounted it yet.
  #
  # 2) Because that unit's rule file and `ExecStopPost` both run a blanket `auditctl -D` and as such
  # deletes every rule in the kernel regardless of which unit loaded it.
  # That makes it unsafe to coexist with anything else that manages rules independently, like this
  # module, because any restart of that unit (a `nixos-rebuild switch`/`test` that
  # touches `security.audit.rules` or a `systemctl restart`) would silently wipe out every
  # rule loaded here too. There's also nothing to reload them since these are already-completed
  # `RemainAfterExit` units that don't re-run on their own.
  #
  # Instead, each named rule set gets its own systemd unit, loading its rules under an audit key
  # unique to that name, scoped `-D -k` eviction so one unit's stop/restart can never affect
  # another's rules.
  options.rtucek.audit.rule = lib.mkOption {
    type = lib.types.attrsOf ruleType;
    default = { };
    description = ''
      Named sets of auditd watches. Each name gets its own systemd oneshot unit (`wantedBy`/`after`
      on `triggerUnit`) that loads its rules under an audit key unique to that name, and cleanly
      evicts them via `ExecStop` when the unit disappears (the whole entry removed, or emptied out
      to no paths/dirs).
    '';
  };

  config = {
    systemd.services = lib.mapAttrs' (
      name: ruleCfg:
      let
        auditKey = name;
        ruleLines =
          mkLines "path" auditKey ruleCfg.perm ruleCfg.paths
          ++ mkLines "dir" auditKey ruleCfg.perm ruleCfg.dirs;
        auditrules = pkgs.writeTextFile {
          name = "audit-home-${name}.rules";
          text = lib.concatLines ([ "-D -k ${auditKey}" ] ++ ruleLines);
        };
        # sops-nix unit is not ordered against `triggerUnit`:
        # - `sops-install-secrets.service` is only ordered against `local-fs.target`.
        # - `sops-install-secrets-for-users.service` isn't ordered against a mount at all, it's
        #   `WantedBy=systemd-sysusers.service`.
        #
        # Without this, our rule set can start before sops-nix has actually deployed the secrets
        # it's supposed to watch, causing `auditctl` to fail on a path that doesn't exist yet (with
        # emphasis on "yet").
        sopsAfter =
          if ruleCfg.triggerUnit == "home.mount" then
            [ "sops-install-secrets-for-users.service" ]
          else if ruleCfg.triggerUnit == "-.mount" then
            [ "sops-install-secrets.service" ]
          else
            [ ];
      in
      {
        name = "audit-rules-nixos-home-${name}";
        value = {
          description = "Load Audit Rules for `${name}` after reaching `${ruleCfg.triggerUnit}`";
          wantedBy = [ ruleCfg.triggerUnit ];
          # `audit-rules-nixos.service` (from `security.audit.enable`, needed regardless for the
          # kernel audit subsystem and auditd itself) always runs a blanket `auditctl -D` as part of
          # its own rule file, even with an empty `security.audit.rules`.
          #
          # `after` ensures we only ever load on top of that wipe, never before it. `partOf` ensures
          # that if that unit ever restarts later (not just at boot), ours restarts right after it
          # and reloads, instead of staying wiped until the next reboot.
          after = [
            ruleCfg.triggerUnit
            "audit-rules-nixos.service"
          ]
          ++ sopsAfter;
          wants = [ "audit-rules-nixos.service" ];
          partOf = [ "audit-rules-nixos.service" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${pkgs.audit}/bin/auditctl -R ${auditrules}";
            # Evicts this rule set's own rules (by key) when the unit is stopped, including when a
            # config switch removes this entry entirely.
            # Without this, the kernel-side rule outlives the systemd unit that loaded it.
            ExecStop = "${pkgs.audit}/bin/auditctl -D -k ${auditKey}";
          };
        };
      }
    ) (lib.filterAttrs (_: ruleCfg: ruleCfg.paths != [ ] || ruleCfg.dirs != [ ]) cfg);

    rtucek.audit.rule = {
      age = {
        triggerUnit = "home.mount";
        paths = [ "/home/rtucek/.config/sops/age/keys.txt" ];
      };

      # Common sops-nix runtime locations.
      #
      # These are watched as `dirs` not `paths`.
      # Specifically, because the symlinks our other rules watch (e.g. secrets.nix's per-secret
      # rules) resolve through a per-generation directory that gets replaced on every activation.
      #
      # A `path` watch on those symlinks goes stale on the next switch, but a `dir` watch on their
      # stable parent doesn't.
      sops-common = {
        triggerUnit = "home.mount";
        paths = [ "/home/rtucek/.config/sops-nix" ];
        dirs = [
          "/run/user/1000/secrets.d"
          "/run/secrets.d"
          "/run/secrets-for-users.d"
        ];
      };

      # `~/.ssh/authorized_keys` doesn't exist today so a `path` watch on it can't be added.
      #
      # There's no inode to pin at rule-load time. A `dir` watch on the parent catches it the moment
      # it's created and covers the id_ed25519[.pub] paths `secrets.nix` already watches too.
      ssh-dir = {
        triggerUnit = "home.mount";
        dirs = [ "/home/rtucek/.ssh" ];
      };
    };
  };
}
