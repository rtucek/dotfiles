{ pkgs, ... }:
{
  home.packages = [
    # Digital Ocean cli
    pkgs.doctl
    # Hetzner Cloud cli
    pkgs.hcloud

    # IaC stuff
    pkgs.opentofu
    pkgs.terraform
  ];
}
