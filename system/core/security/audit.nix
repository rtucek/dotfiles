{ config, ... }:
{
  security = {
    # Only enables the kernel audit subsystem and the auditd daemon.
    #
    # Actual rule content is loaded through `rtucek.audit.rule` (`modules/users/rtucek/audit.nix`)
    # not `security.audit.rules` due to the following issues:
    #
    # Rules are merged into `audit-rules-nixos.service`, whose rule file and `ExecStopPost` both run
    # a blanket `auditctl -D`. This deletes every rule in the kernel regardless of which unit loaded
    # it. That's unsafe to coexist with a mechanism that scopes eviction by key and any restart of
    # that unit would silently wipe out rules it doesn't even know about.
    audit.enable = true;
    auditd.enable = true;
  };

  # These live on the root filesystem (unlike /home, available from early boot). Hence they trigger
  # off `-.mount` rather than `home.mount`.
  rtucek.audit.rule = {
    secrets_dir_host = {
      triggerUnit = "-.mount";
      paths = [ "/secrets" ];
    };

    # SSH host private keys: audited for theft risk, not tampering. Theft doesn't need sshd running.
    # Hence this stays boot-persistent rather than gated to sshd.service.
    ssh_host_keys = {
      triggerUnit = "-.mount";
      paths = map (hostKey: hostKey.path) config.services.openssh.hostKeys;
    };

    authorized_keys = {
      triggerUnit = "-.mount";
      paths = [ "/etc/ssh/authorized_keys.d/rtucek" ];
    };

    system_accounts = {
      triggerUnit = "-.mount";
      paths = [
        "/etc/shadow"
        "/etc/sudoers"
      ];
    };

    # `/etc/passwd` and `/etc/group` are world-readable.
    #
    # As such, content isn't sensitive (no hashes, just usernames/UIDs/GIDs) and they get stat'd
    # constantly by completely ordinary software (anything resolving a UID to a username, like top,
    # htop, btop and friends).
    #
    # `perm=rwa`'s `a` bit matches those routine reads too, not just actual attribute changes. That
    # makes default `rwa` pure noise here. `w` still catches the thing actually worth knowing about:
    # an unauthorized user/group added or modified.
    system_accounts_public = {
      triggerUnit = "-.mount";
      perm = "w";
      paths = [
        "/etc/passwd"
        "/etc/group"
      ];
    };
  };
}
