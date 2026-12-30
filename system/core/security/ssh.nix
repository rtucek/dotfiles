{ lib, pkgs, ... }:
{
  # OpenSSH should generally be disabled by default and only activated when needed via systemd.
  systemd.services.sshd.wantedBy = lib.mkForce [ ];

  services.openssh = {
    enable = true;

    allowSFTP = true;

    # Rely on the NixOS packaging team to have algorithms up2date.
    enableRecommendedAlgorithms = true;

    # Only trust the keys declared in `users.users.<name>.openssh.authorizedKeys`, which NixOS puts
    # into the root-owned `/etc/ssh/authorized_keys.d/`. Otherwise anything running as the user could
    # add a key to `~/.ssh/authorized_keys` and log in with it the next time sshd runs.
    authorizedKeysInHomedir = false;

    # No RSA host key: ed25519 covers every current client, the hybrid adds post-quantum signatures.
    # It also keeps sops-nix from importing the RSA key as a GPG key (`sops.gnupg.sshKeyPaths`).
    # User keys are unaffected: RSA keys (e.g. on a YubiKey) can still log in.
    hostKeys = [
      {
        type = "ed25519";
        path = "/etc/ssh/ssh_host_ed25519_key";
      }
      {
        type = "mldsa44-ed25519";
        path = "/etc/ssh/ssh_host_mldsa44_ed25519_key";
      }
    ];

    settings = {
      AllowUsers = [ "rtucek" ];

      # Nothing may forward into the laptop: no TCP, agent or socket forwarding. Outbound tunnels
      # (`ssh -R` to another host) depend on the other side's sshd and keep working.
      DisableForwarding = true;

      # `~/.ssh/rc` would run on every login, the same persistence path as a user-owned
      # `authorized_keys`.
      PermitUserRC = false;

      # Unauthenticated connections get 30s instead of 120s. Dead sessions close after 2 missed
      # keepalives, 10 minutes.
      LoginGraceTime = 30;
      ClientAliveInterval = 300;
      ClientAliveCountMax = 2;

      # ... never ever ...
      PermitRootLogin = lib.mkForce "no";

      # Key-only auth. Both default to true in NixOS.
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;

      # Clients with many keys in their agent offer them one by one. The default of 6 would
      # disconnect them before the right key is tried.
      #
      # Raising it is cheap with passwords off. fail2ban doesn't count rejected keys for valid users
      # either (see ./fail2ban.nix).
      MaxAuthTries = 30;
    };
  };

  environment.systemPackages = [
    # Install openssh in any case: we need the ssh client.
    pkgs.openssh
  ];
}
