final: prev: {
  mycli = prev.mycli.overrideAttrs (
    old:
    # Upstream fixes this by bumping mycli to 2.32.0, which itself pins pycryptodomex~=3.24.1
    # (NixOS/nixpkgs#593085). Throw once that version reaches the channel.
    if prev.lib.versionAtLeast old.version "2.32.0" then
      throw "Overlay for `mycli` is not required anymore - use upstream version from channel!"
    else
      {
        # mycli pins pycryptodomex~=3.23.0, nixpkgs ships 3.24.1.
        pythonRelaxDeps = (old.pythonRelaxDeps or [ ]) ++ [ "pycryptodomex" ];
      }
  );
}
