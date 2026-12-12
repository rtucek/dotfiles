{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib) types;

  # Whitelist of secret names this module knows about, and where each one's decrypted content is
  # placed. `path = null` means the secret isn't materialized at a custom location, it's only ever
  # consumed via `sops.placeholder.<name>` (e.g. from a template elsewhere).
  secretDefs = {
    ssh_private_key.path = "${config.home-manager.users.rtucek.home.homeDirectory}/.ssh/id_ed25519";
    ssh_public_key.path = "${config.home-manager.users.rtucek.home.homeDirectory}/.ssh/id_ed25519.pub";
    gh_token.path = null;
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

        extraAuditPaths = lib.mkOption {
          type = types.listOf types.str;
          default = [ ];
          description = ''
            Extra paths to cover under the same audit rule, for secrets that also end up embedded in
            a host's own `sops.templates` (e.g. `gh_token` rendered into both `hosts.yml` and
            `nix.conf`). Those rendered files aren't tracked by this module, so a host has to list
            them here itself for them to be audited at all.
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

      systemd.services = lib.mapAttrs' (
        name: secretCfg:
        let
          auditKey = "secret_${name}";
          auditedPaths = [
            config.home-manager.users.rtucek.sops.secrets.${name}.path
          ]
          ++ secretCfg.extraAuditPaths;
          ruleLines = lib.concatMap (p: [
            "-a always,exit -F arch=b64 -F path=${p} -F perm=rwa -F key=${auditKey}"
            "-a always,exit -F arch=b32 -F path=${p} -F perm=rwa -F key=${auditKey}"
          ]) auditedPaths;
          auditrules = pkgs.writeTextFile {
            name = "audit-home-secret-${name}.rules";
            text = lib.concatLines ([ "-D -k ${auditKey}" ] ++ ruleLines);
          };
        in
        {
          name = "audit-rules-nixos-home-secret-${name}";
          value = {
            description = "Load Audit Rules for secret `${name}` after LVM mount";
            wantedBy = [ "home.mount" ];
            after = [ "home.mount" ];
            serviceConfig = {
              Type = "oneshot";
              RemainAfterExit = true;
              ExecStart = "${pkgs.audit}/bin/auditctl -R ${auditrules}";
              # Ensure cleanup.
              # In particular, this applies to scenarios, when the secret gets disabled and the
              # secret is removed.
              ExecStop = "${pkgs.audit}/bin/auditctl -D -k ${auditKey}";
            };
          };
        }
      ) (lib.filterAttrs (_: secretCfg: secretCfg.auditAccess) enabledSecrets);
    };
}
