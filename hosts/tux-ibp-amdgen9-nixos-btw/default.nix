{ inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    inputs.nixos-hardware.nixosModules.tuxedo-infinitybook-pro14-gen9-amd
    ../../modules
    ./audit.nix
    ./sops.nix
    ./tmuxinator.nix
    # This host's WireGuard key is the one registered in the infra repo.
    ../../networks/infra.nix
  ];

  networking.hostName = "tux-ibp-amdgen9-nixos-btw";
  sops.defaultSopsFile = ../../secrets/private/hosts/tux-ibp-amdgen9-nixos-btw.yaml;

  disko.devices.lvm_vg.volgroup0.lvs = {
    # 250 GB of available disk space
    lv_root.size = "250G";
    # 250 GB of available disk space
    lv_home.size = "250G";
  };

  rtucek = {
    boot.secureboot.enable = true;

    hyprland.monitors = [
      {
        output = "eDP-1";
        mode = "2880x1800@120.0000";
        position = "0x0";
        scale = 1.5;
      }
      {
        # Home | Main monitor
        output = "desc:LG Electronics LG ULTRAGEAR 408BOHE0K857";
        mode = "2560x1440@143.9910";
        position = "1920x0";
        scale = 1;
      }
    ];

    ai.claude-code.enable = true;

    virtualisation = {
      qemu.enable = true;
      docker.enable = true;
      podman.enable = true;
      containers.enable = true;
    };
  };
}
