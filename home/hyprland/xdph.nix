{
  wayland.windowManager.hyprland.xdph = {
    # https://nix-community.github.io/home-manager/options/home-manager/wayland.html?highlight=xdph#opt-wayland.windowManager.hyprland.xdph.settings
    settings = {
      screencopy = {
        # default is 120 -> override a lower value if needed (video stuttering, visual artifacts and alike...).
        # max_fps = 120;
        allow_token_by_default = true;
      };
    };
  };
}
