{ config, ... }:
let
  profile = "vpn-infra";
in
{
  # WireGuard into the Hetzner infra (`~/projects/infra`, vpn1). One key per device: only
  # import this on the host whose public key is in the infra repo's `keys/wireguard/`.
  sops.secrets.vpn_infra_env = {
    # `INFRA_WG_PRIVATE_KEY=<key>`, an env file for `ensureProfiles` below.
    key = "vpn_infra/env";
    reloadUnits = [ "NetworkManager-ensure-profiles.service" ];
  };

  networking.networkmanager.ensureProfiles = {
    environmentFiles = [ config.sops.secrets.vpn_infra_env.path ];

    profiles.${profile} = {
      connection = {
        id = profile;
        type = "wireguard";
        interface-name = "wg-infra";
        # Connect on demand with `nmcli con up vpn-infra`.
        autoconnect = false;
      };
      wireguard.private-key = "$INFRA_WG_PRIVATE_KEY";
      "wireguard-peer.LmjHvZXjCG8WCZfx/pAgLRTJArKzhbyD79Csqt1KMyU=" = {
        # IPv4 literal (vpn1's pinned primary IP): the FQDN also resolves to AAAA, which fails on
        # networks without IPv6.
        endpoint = "188.245.120.189:51820";
        allowed-ips = "10.10.0.0/16;";
        persistent-keepalive = 25;
      };
      ipv4 = {
        method = "manual";
        address1 = "10.10.128.10/32";
      };
      ipv6.method = "disabled";
    };
  };

  rtucek.audit.rule = {
    # The decrypted env file. `-.mount` orders the rule after `sops-install-secrets.service`.
    vpn_infra_secret = {
      triggerUnit = "-.mount";
      paths = [ config.sops.secrets.vpn_infra_env.path ];
    };

    # The rendered profile holds the private key in plain text as well. It only exists once
    # `ensureProfiles` has written it.
    vpn_infra_profile = {
      triggerUnit = "NetworkManager-ensure-profiles.service";
      paths = [ "/run/NetworkManager/system-connections/${profile}.nmconnection" ];
    };
  };
}
