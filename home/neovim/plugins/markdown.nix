{ ... }:
{
  programs.nixvim = {
    plugins = {
      # see https://github.com/iamcco/markdown-preview.nvim/
      markdown-preview = {
        enable = true;
      };
    };
  };
}
