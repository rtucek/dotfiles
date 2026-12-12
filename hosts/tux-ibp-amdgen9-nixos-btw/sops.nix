{ config, pkgs, ... }:
{
  rtucek.secret = {
    defaultSopsFile = ../../secrets/private/hosts/tux-ibp-amdgen9-nixos-btw.yaml;
    ssh_private_key.sopsKey = "ssh/private_key";
    ssh_public_key.sopsKey = "ssh/public_key";
    gh_token = {
      sopsKey = "gh_token";
      # Also audit the two places this token gets rendered into below.
      extraAuditPaths = [
        config.home-manager.users.rtucek.sops.templates.nixConf.path
        config.home-manager.users.rtucek.sops.templates.ghHostsConf.path
      ];
    };
  };

  home-manager.users.rtucek = {
    sops = {
      templates = {
        nixConf = {
          # Same token, we borrow from gh
          path = "${config.home-manager.users.rtucek.home.homeDirectory}/.config/nix/nix.conf";
          content = ''
            access-tokens = github.com=${config.home-manager.users.rtucek.sops.placeholder.gh_token}
          '';
        };
        ghHostsConf = {
          path = "${config.home-manager.users.rtucek.home.homeDirectory}/.config/gh/hosts.yml";
          file = (pkgs.formats.yaml { }).generate "" {
            "github.com" = {
              users = {
                rtucek = {
                  oauth_token = config.home-manager.users.rtucek.sops.placeholder.gh_token;
                };
              };
              git_protocol = "ssh";
              oauth_token = config.home-manager.users.rtucek.sops.placeholder.gh_token;
              user = "rtucek";
            };
          };
        };
      };
    };
  };
}
