{ config, lib, ... }:
{
  # The portscan jail below feeds on these log lines. NixOS turned this off by default in 26.05
  # (see the 26.05 release notes): on internet-facing hosts the volume can rotate dmesg quickly.
  networking.firewall.logRefusedConnections = true;

  # Upstream's restartTriggers only cover fail2ban.local, jail.local and paths-nixos.conf. Without
  # this, a changed custom filter keeps running with its old regex until a manual restart.
  systemd.services.fail2ban.restartTriggers =
    let
      jailsWithFilter = lib.filterAttrs (
        _: jail: lib.isAttrs jail && jail.filter != null
      ) config.services.fail2ban.jails;
    in
    lib.mapAttrsToList (
      name: _: config.environment.etc."fail2ban/filter.d/${name}.conf".source
    ) jailsWithFilter;

  # Jails for deliberately exposed Docker containers go next to those services.
  # Match with `journalmatch = "CONTAINER_NAME=<name>"` (Docker logs to journald
  # on NixOS) and add `chain_hook=prerouting` to the action. Published ports are
  # DNAT'd into the forward path, which a ban on the default `input` hook never
  # sees.
  services.fail2ban = {
    enable = true;

    maxretry = 5;
    bantime = "1h";

    # Repeat offenders get increasingly long bans, tracked across all jails.
    bantime-increment = {
      enable = true;
      maxtime = "1w";
      overalljails = true;
    };

    jails = {
      # Clients with many keys are fine: the stock filter ignores failed publickey
      # attempts for valid users (`publickey = nofail`).
      sshd.settings = {
        # Aggressive mode adds at most one strike per connection that gives up before
        # authenticating.
        mode = "aggressive";
        findtime = "10m";
      };

      # Port scanners, detected via the SYNs the NixOS firewall refused and logged (see
      # `networking.firewall.logRefusedConnections` above).
      #
      # A bare SYN may carry a spoofed source address, allowing an attacker to get any IP banned,
      # e.g. a public DNS resolver (1.1.1.1, 8.8.8.8 and friends).
      # Hence the ban only drops new(!) inbound connections. Outbound and established
      # connections are unaffected.
      #
      # A ban `drop`s rather than `reject`s, which avoids RST floods to spoofed victims.
      #
      # The prerouting hook extends the ban to DNAT'd Docker ports.
      # conntrack runs at priority -200 and `ct state` is set by the time this chain runs at -1.
      portscan = {
        filter.Definition = {
          # Not anchored with `^`: the systemd backend hands the filter `<host> kernel: <message>`.
          failregex = "refused connection: .* SRC=<ADDR>";
          journalmatch = "_TRANSPORT=kernel";
        };
        settings = {
          maxretry = 20;
          findtime = "1m";
          # Needs its own chain name:
          # All nftables actions share `f2b-table` and the default `f2b-chain` is already created
          # on the input hook by the sshd jail.
          action = ''nftables-allports[name=portscan, chain=f2b-prerouting, chain_hook=prerouting, protocol="tcp,udp", blocktype="ct state new drop"]'';
        };
      };
    };
  };
}
