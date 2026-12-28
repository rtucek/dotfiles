{ pkgs, ... }:
{
  home.packages = [
    ## VPC
    # Digital Ocean cli
    pkgs.doctl
    # Hetzner Cloud cli
    pkgs.hcloud
    # Amazon Web Services
    pkgs.awscli2

    ## Network
    # Cloudflare CLI client
    pkgs.cf

    ## IaC stuff
    pkgs.opentofu
    pkgs.terraform
  ];
}
