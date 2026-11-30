{
  programs.nixvim = {
    dependencies.nodejs.enable = true;

    lsp.servers = {
      # see https://github.com/typescript-language-server/typescript-language-server
      ts_ls = {
        enable = true;
      };

      # see https://github.com/eslint/eslint
      eslint = {
        enable = true;
      };
    };

    plugins.none-ls.sources.formatting = {
      # see https://github.com/prettier/prettier
      prettier = {
        enable = true;
        # filetypes is explicit: the none-ls default list also includes other fiile types like
        # yaml and markdown.
        settings.filetypes = [
          "javascript"
          "javascriptreact"
          "typescript"
          "typescriptreact"
          "json"
          "jsonc"
          "css"
          "scss"
          "less"
          "html"
        ];
      };
    };
  };
}
