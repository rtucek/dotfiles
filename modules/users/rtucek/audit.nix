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
    };
  };

  mkLines =
    field: auditKey: values:
    lib.concatMap (v: [
      "-a always,exit -F arch=b64 -F ${field}=${v} -F perm=rwa -F key=${auditKey}"
      "-a always,exit -F arch=b32 -F ${field}=${v} -F perm=rwa -F key=${auditKey}"
    ]) values;
in
{
  # Note: we can't use `security.audit.rules`, as these rules will be merged into systemd's
  # `audit-rules-nixos.service` unit, which runs immediately after sysinit.target.
  #
  # However, this is too early, as at this time, LVM hasn't yet mounted the /home directory and
  # therefore, fails to load the unit.
  #
  # The workaround is to load rules, referencing paths in /home in a separate systemd unit per named
  # rule set, triggered by reaching the `home.mount` target.
  options.rtucek.audit.rule = lib.mkOption {
    type = lib.types.attrsOf ruleType;
    default = { };
    description = ''
      Named sets of auditd watches. Each name gets its own systemd oneshot unit (`wantedBy = [
      "home.mount" ]`) that loads its rules under an audit key unique to that name, and cleanly
      evicts them via `ExecStop` when the unit disappears (the whole entry removed, or emptied out
      to no paths/dirs).
    '';
  };

  config = {
    systemd.services = lib.mapAttrs' (
      name: ruleCfg:
      let
        auditKey = name;
        ruleLines = mkLines "path" auditKey ruleCfg.paths ++ mkLines "dir" auditKey ruleCfg.dirs;
        auditrules = pkgs.writeTextFile {
          name = "audit-home-${name}.rules";
          text = lib.concatLines ([ "-D -k ${auditKey}" ] ++ ruleLines);
        };
      in
      {
        name = "audit-rules-nixos-home-${name}";
        value = {
          description = "Load Audit Rules for `${name}` after LVM mount";
          wantedBy = [ "home.mount" ];
          after = [ "home.mount" ];
          serviceConfig = {
            Type = "oneshot";
            RemainAfterExit = true;
            ExecStart = "${pkgs.audit}/bin/auditctl -R ${auditrules}";
            # Evicts this rule set's own rules (by key) when the unit is stopped, including when a
            # config switch removes this entry entirely. Without this, the kernel-side rule
            # outlives the systemd unit that loaded it.
            ExecStop = "${pkgs.audit}/bin/auditctl -D -k ${auditKey}";
          };
        };
      }
    ) (lib.filterAttrs (_: ruleCfg: ruleCfg.paths != [ ] || ruleCfg.dirs != [ ]) cfg);

    rtucek.audit.rule = {
      age.paths = [ "/home/rtucek/.config/sops/age/keys.txt" ];

      # Common sops-nix runtime locations. These are watched as `dirs`, not `paths`, specifically
      # because the symlinks our other rules watch (e.g. secrets.nix's per-secret rules) resolve
      # through a per-generation directory that gets replaced on every activation; a `path` watch
      # on those symlinks goes stale on the next switch, a `dir` watch on their stable parent
      # doesn't.
      sops-common = {
        paths = [ "/home/rtucek/.config/sops-nix" ];
        dirs = [
          "/run/user/1000/secrets.d"
          "/run/secrets.d"
          "/run/secrets-for-users.d"
        ];
      };

      # `~/.ssh/authorized_keys` doesn't exist today, so a `path` watch on it can't be added, there's
      # no inode to pin at rule-load time. A `dir` watch on the parent catches it the moment it's
      # created, and incidentally covers the id_ed25519[.pub] paths `secrets.nix` already watches too.
      ssh-dir.dirs = [ "/home/rtucek/.ssh" ];
    };
  };
}
