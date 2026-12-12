{ config, lib, ... }:
let
  # Files on the root filesystem, available from early boot, unlike anything under /home. No
  # per-rule-set systemd unit needed here: `security.audit.rules` is merged into one rule file,
  # reloaded atomically (full `-D` then reload) by upstream's `audit-rules-nixos.service` whenever
  # the rule set changes, so there's no staleness/eviction problem to solve ourselves.
  mkLines =
    field: auditKey: values:
    lib.concatMap (v: [
      "-a always,exit -F arch=b64 -F ${field}=${v} -F perm=rwa -F key=${auditKey}"
      "-a always,exit -F arch=b32 -F ${field}=${v} -F perm=rwa -F key=${auditKey}"
    ]) values;
in
{
  security = {
    audit = {
      enable = true;

      rules = [
        # Host key
        "-a always,exit -F arch=b32 -F path=/secrets -F key=secrets_dir_host"
        "-a always,exit -F arch=b64 -F path=/secrets -F key=secrets_dir_host"
      ]
      # SSH host private keys: audited for theft risk, not tampering, so this stays
      # boot-persistent rather than gated to sshd.service actually running.
      ++ mkLines "path" "ssh_host_keys" (map (hostKey: hostKey.path) config.services.openssh.hostKeys)
      ++ mkLines "path" "authorized_keys" [ "/etc/ssh/authorized_keys.d/rtucek" ]
      ++ mkLines "path" "system_accounts" [
        "/etc/shadow"
        "/etc/passwd"
        "/etc/group"
        "/etc/sudoers"
      ];
    };

    auditd = {
      enable = true;
    };
  };
}
