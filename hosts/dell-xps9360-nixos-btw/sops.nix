{
  rtucek.secret = {
    defaultSopsFile = ../../secrets/private/hosts/dell-xps9360-nixos-btw.yaml;
    ssh_private_key.sopsKey = "ssh/private_key";
    ssh_public_key.sopsKey = "ssh/public_key";
    gh_token.sopsKey = "gh_token";
  };
}
