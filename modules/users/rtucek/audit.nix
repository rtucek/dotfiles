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
          inode resolved at rule-load time. It keeps working across generations of whatever's
          underneath (e.g. sops-nix's per-generation secrets directories) without needing a reload.
        '';
      };

      perm = lib.mkOption {
        type = lib.types.str;
        default = "rwa";
        description = ''
          The `auditctl -F perm=` value applied to every path/dir in this rule set.

          `r` matches opening for reading, `w` writing, `a` attribute changes (chmod, chown,
          xattrs). Metadata reads like `stat` match none of them [^1]. `r` makes it noisy for files
          that unrelated software reads routinely (e.g. `/etc/passwd` by anything doing
          UID-to-username lookups such as top, htop, btop and friends).

          Narrow to `"w"` for a world-readable file where only writes are worth catching.

          [^1]: https://github.com/torvalds/linux/blob/7d0a66e4bb9081d75c82ec4957c50034cb0ea449/kernel/auditsc.c#L151-L170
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
  # sysinit.target. That is too early for anything under /home: LVM hasn't mounted it yet.
  #
  # 2) Because that unit's rule file and `ExecStopPost` both run a blanket `auditctl -D`, which
  # deletes every rule in the kernel regardless of which unit loaded it. That makes it unsafe to
  # coexist with anything else that manages rules independently, like this module, because any
  # restart of that unit (a `nixos-rebuild switch`/`test` that touches `security.audit.rules` or a
  # `systemctl restart`) would silently wipe out every rule loaded here too. There's also nothing to
  # reload them since these are already-completed `RemainAfterExit` units that don't re-run on their
  # own.
  #
  # Instead, each named rule set gets its own systemd unit, loading its rules under an audit key
  # unique to that name, with scoped `-D -k` eviction so one unit's stop/restart can never affect
  # another's rules.
  options.rtucek.audit.rule = lib.mkOption {
    type = lib.types.attrsOf ruleType;
    default = { };
    description = ''
      Named sets of auditd watches. Each name gets its own systemd oneshot unit (`wantedBy`/`after`
      on `triggerUnit`) that loads its rules under an audit key unique to that name. The unit
      cleanly evicts them via `ExecStop` when it disappears (the whole entry removed or emptied out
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
          # `multi-user.target` gets a new rule set loaded on the next switch, not only after a
          # reboot. switch-to-configuration only re-starts active *targets* to pull in new units
          # [^1]. A mount or service as `triggerUnit` never brings in a unit that didn't exist
          # before. The ordering below still holds: at boot, both are part of the same transaction.
          #
          # [^1]: https://github.com/NixOS/nixpkgs/blob/a70507a5bf7d2cf17e49402ec3da4471a4d2867d/pkgs/by-name/sw/switch-to-configuration-ng/src/main.rs#L1247-L1251
          wantedBy = [
            ruleCfg.triggerUnit
            "multi-user.target"
          ];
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
          # `after` alone on the sops unit is not enough:
          #
          # `man systemd.unit` is explicit that ordering is "independent of and orthogonal to"
          # requirement dependencies and only takes effect "if both units are being started" as part
          # of the same transaction.
          #
          # We're pulled in via `wantedBy = [ triggerUnit ]`, which is a transaction the sops unit
          # has no reason to be part of unless something also pulls it in. Hence adding `wants` here
          # too.
          wants = [ "audit-rules-nixos.service" ] ++ sopsAfter;
          partOf = [ "audit-rules-nixos.service" ];
          # Even with the ordering above, a path under `/home` that's only materialized via
          # home-manager's own per-user activation (anything without a fixed custom `path`, e.g.
          # `gh_token`) isn't guaranteed to exist yet. This applies in particular to sops-nix
          # templates:
          #
          # For templates, the materialization happens in a systemd *user* unit (`sops-nix.service`
          # inside `user@<uid>.service`'s own instance), gated on that user's session actually
          # starting. A system unit has no way to order against a unit living inside a different
          # manager instance. `After=`/`Wants=` can't close this gap.
          #
          # Retrying instead sidesteps needing to know when (or whether) that happens. The sops-nix
          # maintainer recommends the same pattern for this exact class of problem. See
          # https://github.com/Mic92/sops-nix/issues/149 for details.
          startLimitIntervalSec = 0;
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${pkgs.audit}/bin/auditctl -R ${auditrules}";
            # Evicts this rule set's own rules (by key) when the unit is stopped, including when a
            # config switch removes this entry entirely. Without this, the kernel-side rule outlives
            # the systemd unit that loaded it.
            ExecStop = "${pkgs.audit}/bin/auditctl -D -k ${auditKey}";
            Restart = "on-failure";
            RestartSec = "15s";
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
      # These are watched as `dirs` not `paths`. Specifically, because the symlinks our other rules
      # watch (e.g. secrets.nix's per-secret rules) resolve through a per-generation directory that
      # gets replaced on every activation.
      #
      # A `path` watch on those symlinks goes stale on the next switch, but a `dir` watch on their
      # stable parent doesn't.
      #
      # The home-manager locations only exist on hosts with user-level secrets. sops-nix's
      # home-manager module, including its `sops-nix` user unit, is behind `mkIf (cfg.secrets !=
      # { })` [^1]. `auditctl` rejects a `dir` watch on a missing directory, which would leave this
      # unit retrying forever and make every switch report it as failed.
      #
      # The system-level locations are always there: `initial_hashed_password` in `user.nix` is a
      # system secret on every host.
      #
      # [^1]: https://github.com/Mic92/sops-nix/blob/031cadb3ecf121a36c6808fd920bc7475e4215e7/modules/home-manager/sops.nix#L349
      sops-common =
        let
          hmSops = config.home-manager.users.rtucek.sops;
          hasUserSecrets = hmSops.secrets != { } || hmSops.templates != { };
          uid = toString config.users.users.rtucek.uid;
        in
        {
          triggerUnit = "home.mount";
          paths = lib.optional hasUserSecrets "/home/rtucek/.config/sops-nix";
          dirs = lib.optional hasUserSecrets "/run/user/${uid}/secrets.d" ++ [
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
