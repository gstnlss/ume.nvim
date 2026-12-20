-- nvim-treesitter: `main` branch.
--
-- The legacy `master` branch is frozen and only supports Neovim <= 0.11 (we
-- run 0.13); on 0.13 its old-style custom directives crash the treesitter
-- highlighter ("attempt to call method 'range' (a nil value)") when opening
-- markdown files with fenced code blocks.
--
-- The `main` branch is an incompatible rewrite: no `configs.setup`, no
-- `ensure_installed`/`auto_install`, and no automatic module activation.
-- Instead:
--   * parsers are installed explicitly via `require("nvim-treesitter").install`
--     (a no-op, without network access, for already-installed languages);
--   * highlighting is started per buffer via a `FileType` autocmd calling the
--     built-in `vim.treesitter.start()`;
--   * indentation uses the plugin's (experimental) `indentexpr()`.
-- Folds are already covered by the global `vim.treesitter.foldexpr()` setting
-- in config/settings.lua.
return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  -- The plugin must not be lazy-loaded: parsers and queries must be on the
  -- runtimepath before the first file is opened.
  lazy = false,
  build = ":TSUpdate",
  config = function()
    local nvim_treesitter = require("nvim-treesitter")

    -- Third-party parser (vitallium/tree-sitter-haml), registered per the
    -- "Adding custom languages" recipe. The parsers table is reset by
    -- `:TSUpdate`, hence the autocmd. No `files` key is needed anymore: the
    -- parser/scanner C sources are discovered automatically.
    local function register_haml()
      require("nvim-treesitter.parsers").haml = {
        install_info = {
          url = "https://github.com/vitallium/tree-sitter-haml",
          branch = "main",
        },
      }
    end
    vim.api.nvim_create_autocmd("User", { pattern = "TSUpdate", callback = register_haml })
    register_haml()

    -- Explicitly list parsers instead of auto-installing, so installations
    -- fail loudly instead of silently. Kept from the previous `master` setup,
    -- plus the parsers that had already been installed alongside it so
    -- injected languages (e.g. yaml fences in markdown) keep highlighting.
    nvim_treesitter.install({
      -- Core Neovim parsers
      "lua",
      "vim",
      "vimdoc",
      "query",
      -- Programming languages (based on LSP servers in lsp.lua)
      "javascript",
      "typescript",
      "tsx",
      "ruby",
      "rust",
      "c",
      "cpp",
      "perl",
      -- Markup/data languages
      "json",
      "html",
      "haml",
      "css",
      "bash",
      -- Additional useful parsers
      "markdown",
      "markdown_inline",
      "regex",
      -- Previously installed parsers worth keeping
      "desktop",
      "diff",
      "dockerfile",
      "embedded_template",
      "gitcommit",
      "git_config",
      "gitignore",
      "make",
      "pug",
      "python",
      "ssh_config",
      "toml",
      "xml",
      "yaml",
    })

    -- Enable treesitter highlighting and indentation for every buffer whose
    -- filetype has a parser available; `pcall` leaves buffers without one
    -- (e.g. not yet installed) untouched.
    vim.api.nvim_create_autocmd("FileType", {
      callback = function(args)
        local ok = pcall(vim.treesitter.start, args.buf)
        if ok then
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
