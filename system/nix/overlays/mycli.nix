final: prev: {
  mycli = prev.mycli.overrideAttrs (
    old:
    if builtins.elem "pycryptodomex" (old.pythonRelaxDeps or [ ]) then
      # Throw exception, once this overlay becomes superfluous.
      throw "Overlay for `mycli` is not required anymore - use upstream version from channel!"
    else
      {
        # mycli pins pycryptodomex~=3.23.0, nixpkgs ships 3.24.1.
        pythonRelaxDeps = (old.pythonRelaxDeps or [ ]) ++ [ "pycryptodomex" ];
      }
  );
}
