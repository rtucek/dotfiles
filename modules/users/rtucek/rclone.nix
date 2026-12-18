{ config, lib, ... }:
let
  cfg = config.rtucek.programs.rclone;

  configHome = config.home-manager.users.rtucek.xdg.configHome;
  rcloneConfPath = "${configHome}/rclone/rclone.conf";

  remoteType = lib.types.submodule {
    options = {
      config = lib.mkOption {
        type = lib.types.attrsOf lib.types.anything;
        default = { };
        description = ''
          Passed straight through to `programs.rclone.remotes.<name>.config` (home-manager).
          Plain, non-secret settings only (e.g. `type`, `provider`, `endpoint`) - it ends up in the
          world-readable Nix store (same as upstream).
        '';
      };

      secrets = lib.mkOption {
        type = lib.types.attrsOf lib.types.str;
        default = { };
        description = ''
          Passed straight through to `programs.rclone.remotes.<name>.secrets` (home-manager).
          Each value is a *path* to a file holding the raw secret (e.g. `sops.secrets.<name>.path`),
          read at runtime, not the secret itself.
          Every path here is folded into this remote's audit watch automatically.
        '';
      };
    };
  };
in
{
  # Thin wrapper around home-manager's `programs.rclone`: same API, plus every remote's `secrets`
  # paths (and the rendered `rclone.conf` they end up in) get watched automatically, mirroring how
  # `secrets.nix` audits its own whitelisted secrets and their templates.
  options.rtucek.programs.rclone.remotes = lib.mkOption {
    type = lib.types.attrsOf remoteType;
    default = { };
    description = "Like `programs.rclone.remotes`, with automatic audit coverage of each remote's secrets.";
  };

  config = {
    home-manager.users.rtucek.programs.rclone = {
      enable = cfg.remotes != { };
      remotes = lib.mapAttrs (_: remoteCfg: {
        inherit (remoteCfg) config secrets;
      }) cfg.remotes;
    };

    # One shared key for the whole module, not one per remote: there's nothing to gain from
    # splitting. The audit event's own `path=` field already identifies what moved and the key is
    # just a grouping label. It also matches how `secrets.nix` already groups a secret with every
    # template it feeds under one key/one unit.
    rtucek.audit.rule.rclone = {
      triggerUnit = "home.mount";
      paths = lib.optionals (cfg.remotes != { }) (
        lib.concatMap (remoteCfg: builtins.attrValues remoteCfg.secrets) (builtins.attrValues cfg.remotes)
        ++ [ rcloneConfPath ]
      );
    };
  };
}
