{
  # Credentials of CLIs from `home/tools/`. They're installed on every host, but these files only
  # exist where the CLI has been logged in: `auditctl` rejects a watch on a missing path, which would
  # leave the unit retrying forever. Hence the rules live here and not next to the packages.
  #
  # The files are written by the CLIs themselves, not by sops-nix. Classic targets of supply chain
  # stealers.
  #
  # TODO: `~/.aws/{config,credentials}` once logged in.
  rtucek.audit.rule = {
    hcloud_cli = {
      triggerUnit = "home.mount";
      paths = [ "/home/rtucek/.config/hcloud/cli.toml" ];
    };

    # Only the file: kubectl writes its discovery cache under `~/.kube/cache` all the time.
    kube_config = {
      triggerUnit = "home.mount";
      paths = [ "/home/rtucek/.kube/config" ];
    };

    cloudflare_cli = {
      triggerUnit = "home.mount";
      paths = [ "/home/rtucek/.config/cloudflare/config/default.json" ];
    };
  };
}
