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

    settings = {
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
