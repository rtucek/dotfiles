{ config, pkgs, ... }:
{
  rtucek.secret = {
    ssh_private_key.sopsKey = "ssh/private_key";
    ssh_public_key.sopsKey = "ssh/public_key";
    gh_token.sopsKey = "gh_token";
    do_token.sopsKey = "do_token";
  };

  rtucek.programs.rclone.remotes =
    let
      sopsSecret = config.home-manager.users.rtucek.sops.secrets;
    in
    {
      wasabi-wa = {
        config = {
          type = "s3";
          provider = "Wasabi";
          endpoint = "s3.eu-central-1.wasabisys.com";
          acl = "private";
        };
        secrets = {
          access_key_id = sopsSecret.rclone_wa_access_key_id.path;
          secret_access_key = sopsSecret.rclone_wa_secret_access_key.path;
        };
      };

      wasabi-wc-prod = {
        config = {
          type = "s3";
          provider = "Wasabi";
          endpoint = "s3.eu-central-1.wasabisys.com";
          acl = "private";
        };
        secrets = {
          access_key_id = sopsSecret.rclone_wc_prod_access_key_id.path;
          secret_access_key = sopsSecret.rclone_wc_prod_secret_access_key.path;
        };
      };

      wasabi-wc-stag = {
        config = {
          type = "s3";
          provider = "Wasabi";
          endpoint = "s3.eu-central-1.wasabisys.com";
          acl = "private";
        };
        secrets = {
          access_key_id = sopsSecret.rclone_wc_stag_access_key_id.path;
          secret_access_key = sopsSecret.rclone_wc_stag_secret_access_key.path;
        };
      };
    };

  home-manager.users.rtucek = {
    sops = {
      secrets = {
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
        wactlConf = {
          path = "${config.home-manager.users.rtucek.home.homeDirectory}/.config/wactl/wactl.yaml";
          file = (pkgs.formats.yaml { }).generate "" {
            downloads = {
              dir = "${config.home-manager.users.rtucek.xdg.cacheHome}/wactl/downloads";
              stages =
                let
                  sopsPlaceholder = config.home-manager.users.rtucek.sops.placeholder;
                in
                {
                  prod = {
                    remote = "wasabi-wa";
                    bucket = sopsPlaceholder.prod_wasabi_bucket;
                    path = "postgres";
                    clickhousePath = "clickhouse/prod/daily";
                    databases = [ "d2ep8mp2so0nb5" ];
                  };
                  staging = {
                    remote = "wasabi-wa";
                    bucket = sopsPlaceholder.staging_wasabi_bucket;
                    path = "postgres";
                    clickhousePath = "clickhouse/staging/daily";
                    databases = [ "dbm7ga26fsftq0" ];
                  };
                  wc-prod = {
                    remote = "wasabi-wc-prod";
                    bucket = sopsPlaceholder.wc_prod_wasabi_bucket;
                    path = "postgres";
                    clickhousePath = "clickhouse/prod/daily";
                    databases = [ "wamd" ];
                  };
                  wc-staging = {
                    remote = "wasabi-wc-stag";
                    bucket = sopsPlaceholder.wc_staging_wasabi_bucket;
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
