{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) types;

  # Whitelist of secret names this module knows about + where each one's decrypted content is
  # placed.
  #
  # `path = null` means the secret isn't materialized at a custom location, it's only ever consumed
  # via `sops.placeholder.<name>` (e.g. from a template elsewhere).
  #
  # `templates` are fixed and non-overridable `sops.templates` entries this secret feeds.
  # The same token is also audited wherever it ends up rendered.
  #
  # A host that genuinely needs something different can still override
  # `home-manager.users.rtucek.sops.templates.<name>` directly with `lib.mkForce`.
  homeDirectory = config.home-manager.users.rtucek.home.homeDirectory;
  secretDefs = {
    ssh_private_key = {
      path = "${homeDirectory}/.ssh/id_ed25519";
      templates = { };
    };
    ssh_public_key = {
      path = "${homeDirectory}/.ssh/id_ed25519.pub";
      templates = { };
    };
    gh_token = {
      path = null;
      templates = {
        # Also consumed to avoid GitHub API rate limits during flake evaluation.
        nixConf = {
          path = "${homeDirectory}/.config/nix/nix.conf";
          content = gh_token: "access-tokens = github.com=${gh_token}\n";
        };
        ghHostsConf = {
          path = "${homeDirectory}/.config/gh/hosts.yml";
          file =
            gh_token:
            (pkgs.formats.yaml { }).generate "" {
              "github.com" = {
                users.rtucek.oauth_token = gh_token;
                git_protocol = "ssh";
                oauth_token = gh_token;
                user = "rtucek";
              };
            };
        };
      };
    };

    do_token = {
      path = null;
      templates = {
        doConf = {
          path = "${homeDirectory}/.config/doctl/config.yaml";
          file =
            do_token:
            (pkgs.formats.yaml { }).generate "" {
              access-token = do_token;
            };
        };
      };
    };
  };

  secretNames = builtins.attrNames secretDefs;

  # Captured before the submodule function below shadows `config` with the submodule's own
  # (per-secret) config, so `sopsFile`'s default can still reach the top-level
  # `rtucek.secret.defaultSopsFile`.
  topLevelConfig = config;

  secretSubmodule = lib.types.submodule (
    { config, ... }:
    {
      options = {
        sopsKey = lib.mkOption {
          type = types.nullOr types.str;
          default = null;
          description = ''
            Path to this secret's key within the SOPS file (the `key` attribute of
            `sops.secrets.<name>`). Required to enable the secret; leaving it unset keeps `enabled`
            false.
          '';
        };

        enabled = lib.mkOption {
          type = types.bool;
          default = config.sopsKey != null;
          description = ''
            Whether this secret is materialized. Implicitly `true` as soon as `sopsKey` is set,
            `false` otherwise.
          '';
        };

        sopsFile = lib.mkOption {
          type = lib.types.pathInStore;
          default = topLevelConfig.rtucek.secret.defaultSopsFile;
          description = ''
            Encrypted SOPS file this secret is read from.
            Defaults to `rtucek.secret.defaultSopsFile`.
          '';
        };

        auditAccess = lib.mkOption {
          type = types.bool;
          default = true;
          description = ''
            Whether to set up a file access audit rule for this secret's decrypted path, mirroring
            `modules/users/rtucek/audit.nix`.
          '';
        };
      };
    }
  );
in
{
  options.rtucek.secret = {
    defaultSopsFile = lib.mkOption {
      type = lib.types.pathInStore;
      default = config.rtucek.home.sops.defaultSopsFile;
      description = ''
        Default encrypted SOPS file for `rtucek.secret.<name>` entries that don't set their own
        `sopsFile`.

        Defaults to `rtucek.home.sops.defaultSopsFile`, but is a separate option so a host can
        repoint its `ssh`/`gh` secrets at a host-specific file without also redirecting the shared
        `initial_hashed_password` secret, which still defaults from
        `rtucek.home.sops.defaultSopsFile` directly.
      '';
    };
  }
  // builtins.listToAttrs (
    map (name: {
      inherit name;
      value = lib.mkOption {
        type = secretSubmodule;
        default = { };
        description = "Configuration for the `${name}` secret.";
      };
    }) secretNames
  );

  config =
    let
      cfg = config.rtucek.secret;
      enabledSecrets = lib.filterAttrs (_: secretCfg: secretCfg.enabled) (
        lib.genAttrs secretNames (name: cfg.${name})
      );
    in
    {
      home-manager.users.rtucek.sops.secrets = lib.mapAttrs (
        name: secretCfg:
        {
          key = secretCfg.sopsKey;
          sopsFile = secretCfg.sopsFile;
        }
        // lib.optionalAttrs (secretDefs.${name}.path != null) { path = secretDefs.${name}.path; }
      ) enabledSecrets;

      home-manager.users.rtucek.sops.templates = lib.foldl' (
        acc: name:
        acc
        // (lib.mapAttrs (
          _: templateDef:
          {
            inherit (templateDef) path;
          }
          // lib.optionalAttrs (templateDef ? content) {
            content = templateDef.content config.home-manager.users.rtucek.sops.placeholder.${name};
          }
          // lib.optionalAttrs (templateDef ? file) {
            file = templateDef.file config.home-manager.users.rtucek.sops.placeholder.${name};
          }
        ) secretDefs.${name}.templates)
      ) { } (builtins.attrNames enabledSecrets);

      # One named rule set per audited secret, via the shared API in `audit.nix`.
      # Covers the secret's own decrypted path plus every template it feeds (see `secretDefs`
      # above).
      rtucek.audit.rule = lib.mapAttrs' (name: secretCfg: {
        name = "secret_${name}";
        value = {
          triggerUnit = "home.mount";
          paths = [
            config.home-manager.users.rtucek.sops.secrets.${name}.path
          ]
          ++ map (templateDef: templateDef.path) (builtins.attrValues secretDefs.${name}.templates);
        };
      }) (lib.filterAttrs (_: secretCfg: secretCfg.auditAccess) enabledSecrets);
    };
}
