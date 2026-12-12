{
  config,
  pkgs,
  lib,
  ...
}:
{
  rtucek.secret = {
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
      secrets = {
        do_token = { };
        rclone_wa_access_key_id = {
          key = "rclone/wa/access_key_id";
        };
        rclone_wa_secret_access_key = {
          key = "rclone/wa/secret_access_key";
        };
        rclone_wc_prod_access_key_id = {
          key = "rclone/wc-prod/access_key_id";
        };
        rclone_wc_prod_secret_access_key = {
          key = "rclone/wc-prod/secret_access_key";
        };
        rclone_wc_stag_access_key_id = {
          key = "rclone/wc-stag/access_key_id";
        };
        rclone_wc_stag_secret_access_key = {
          key = "rclone/wc-stag/secret_access_key";
        };
        prod_wasabi_bucket = {
          key = "wasabi/prod_bucket";
        };
        staging_wasabi_bucket = {
          key = "wasabi/stag_bucket";
        };
        wc_prod_wasabi_bucket = {
          key = "wasabi/wc_prod_bucket";
        };
        wc_staging_wasabi_bucket = {
          key = "wasabi/wc_stag_bucket";
        };
      };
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
        doConf = {
          path = "${config.home-manager.users.rtucek.home.homeDirectory}/.config/doctl/config.yaml";
          file = (pkgs.formats.yaml { }).generate "" {
            access-token = config.home-manager.users.rtucek.sops.placeholder.do_token;
          };
        };
        rcloneConf = {
          path = "${config.home-manager.users.rtucek.home.homeDirectory}/.config/rclone/rclone.conf";
          content = lib.generators.toINI { } {
            wasabi-wa = {
              type = "s3";
              provider = "Wasabi";
              access_key_id = config.home-manager.users.rtucek.sops.placeholder.rclone_wa_access_key_id;
              secret_access_key = config.home-manager.users.rtucek.sops.placeholder.rclone_wa_secret_access_key;
              endpoint = "s3.eu-central-1.wasabisys.com";
              acl = "private";
            };
            wasabi-wc-prod = {
              type = "s3";
              provider = "Wasabi";
              access_key_id = config.home-manager.users.rtucek.sops.placeholder.rclone_wc_prod_access_key_id;
              secret_access_key =
                config.home-manager.users.rtucek.sops.placeholder.rclone_wc_prod_secret_access_key;
              endpoint = "s3.eu-central-1.wasabisys.com";
              acl = "private";
            };
            wasabi-wc-stag = {
              type = "s3";
              provider = "Wasabi";
              access_key_id = config.home-manager.users.rtucek.sops.placeholder.rclone_wc_stag_access_key_id;
              secret_access_key =
                config.home-manager.users.rtucek.sops.placeholder.rclone_wc_stag_secret_access_key;
              endpoint = "s3.eu-central-1.wasabisys.com";
              acl = "private";
            };
          };
        };
        wactlConf = {
          path = "${config.home-manager.users.rtucek.home.homeDirectory}/.config/wactl/wactl.yaml";
          file = (pkgs.formats.yaml { }).generate "" {
            downloads = {
              dir = "${config.home-manager.users.rtucek.xdg.cacheHome}/wactl/downloads";
              stages = {
                prod = {
                  remote = "wasabi-wa";
                  bucket = config.home-manager.users.rtucek.sops.placeholder.prod_wasabi_bucket;
                  path = "postgres";
                  clickhousePath = "clickhouse/prod/daily";
                  databases = [ "d2ep8mp2so0nb5" ];
                };
                staging = {
                  remote = "wasabi-wa";
                  bucket = config.home-manager.users.rtucek.sops.placeholder.staging_wasabi_bucket;
                  path = "postgres";
                  clickhousePath = "clickhouse/staging/daily";
                  databases = [ "dbm7ga26fsftq0" ];
                };
                wc-prod = {
                  remote = "wasabi-wc-prod";
                  bucket = config.home-manager.users.rtucek.sops.placeholder.wc_prod_wasabi_bucket;
                  path = "postgres";
                  clickhousePath = "clickhouse/prod/daily";
                  databases = [ "wamd" ];
                };
                wc-staging = {
                  remote = "wasabi-wc-stag";
                  bucket = config.home-manager.users.rtucek.sops.placeholder.wc_staging_wasabi_bucket;
                  path = "postgres";
                  clickhousePath = "clickhouse/staging/daily";
                  databases = [ "wamd" ];
                };
              };
            };
          };
        };
      };
    };
  };
}
