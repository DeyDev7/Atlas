# AGENTS.md

Personal Neovim config for hand-coding in Python, Go, C/C++ and Rust. Plain Lua, managed
by lazy.nvim. No test suite, CI, or build step — "verification" means loading the config
headlessly. Every change must get a `CHANGELOG.md` entry and its own git commit.

## Layout

- `init.lua` — leader keys, options, base keymaps, autocmds, lazy.nvim bootstrap. The only
  place lazy.nvim is configured (`{ import = "custom.plugins" }`).
- `lua/custom/plugins/*.lua` — every file here is auto-imported. Adding a plugin = adding a
  spec file; no registration elsewhere. Current groups: `lsp.lua` (servers, cmp, lazydev),
  `conform.lua` (formatting), `treesitter.lua`, `fzf.lua`, `terminal.lua`, `which-key.lua`,
  `neo-tree.lua`, `debug.lua` (Go), `lint.lua` (markdownlint), `gitsigns.lua`,
  `venv.lua` (Python venvs via venv-selector).
- `lua/custom/health.lua` — auto-discovered as `:checkhealth custom`.
- `lua/custom/compile_commands.lua` — `:CompileCommands[!]` / `<leader>cg` generator for
  clangd (CMake → Meson → compiledb+Make, symlinks `build/` DB to the root, restarts clangd).
- `stylua.toml` — formatting for this config's own Lua (tabs, 120 cols).
- `docs/backups/tmux.conf.orig` — original `~/.tmux.conf`, which was tuned for Neovim
  (escape-time 10, focus-events, OSC52 clipboard). tmux config lives outside this repo.
- `lazy-lock.json` — pinned plugin commits; commit it with any spec change.

## Commands

- Smoke test: `nvim --headless +qa` (non-zero exit / stderr = init failure).
- Syntax-check one file: `nvim --headless -c "lua assert(loadfile('lua/custom/plugins/lsp.lua'))" -c qa`
- Restore pinned plugins: `nvim --headless "+Lazy! install" +qa`; prune: `nvim --headless "+Lazy! clean" +qa`
- Health: `nvim --headless "+checkhealth" +qa` (sections: `custom`, `vim.lsp`, `lazy`, `mason`)
- Formatting info: `:ConformInfo` (which formatter matched the buffer).
- Treesitter: `:TSUpdate` after plugin updates (parsers live in `~/.local/share/nvim/site`).
- Test LSP attach:
  `cd <project> && nvim --headless <file> "+lua vim.wait(20000, function() return #vim.lsp.get_clients({bufnr=0})>0 end, 500)" "+lua print(vim.inspect(vim.tbl_map(function(c) return c.name end, vim.lsp.get_clients({bufnr=0}))))" +qa`
- Startup profile: `nvim --startuptime /tmp/nvim-start.log +qa` (~50–60 ms is normal).

## Gotchas

- Requires **Neovim >= 0.12**: nvim-treesitter `main` needs 0.12 plus the `tree-sitter` CLI
  (0.26+) and a C compiler. Do not switch that spec to the archived `master` branch.
- `lsp.lua` targets nvim-lspconfig v3: add servers to the `servers` table; never reintroduce
  `require("lspconfig")[server].setup()`.
- `mason-lspconfig` has `automatic_enable` on by default, so any Mason-installed LSP
  (including `ruff` for Python, alongside `pyright`) starts without explicit `vim.lsp.enable`.
- Formatters are external tools managed by `mason-tool-installer`: `stylua`, `ruff`,
  `clang-format`, `markdownlint`. Go uses `gofmt` (Homebrew); `goimports` was dropped because
  its Mason install aborts. Format-on-save skips buffers over 10k lines; `<leader>cf` formats
  on demand and falls back to LSP formatting.
- Treesitter indentation is intentionally **not** enabled (experimental); formatters handle
  indentation. Folding is **not** enabled either — the fold-marker feature was removed on
  request (CHANGELOG Phase 8); folds are manual (`zf`, `zR`/`zM`).
- `init.lua` redirects `XDG_CACHE_HOME`/`XDG_STATE_HOME` to `/tmp/nvim`, but undo files and
  shada live under `stdpath("data")` (`~/.local/share/nvim`) so history survives reboots.
  Plugins live in `~/.local/share/nvim/lazy`.
- Clipboard relies on the `tmux` provider (verified by `:checkhealth vim.provider`); there is
  no `xclip`/`wl-copy`, so don't add `unnamedplus` workarounds.
- `clangd` needs `compile_commands.json` (or `.clangd`) for full C/C++ results; run
  `:CompileCommands` (or `<leader>cg`) to create one. Generators: CMake, Meson, or Makefiles
  via `compiledb`. `cmake`, `meson`, `ninja` and `compiledb` are all installed through pipx
  in `~/.local/bin`. Databases under `build/` are symlinked to the project root; existing root
  databases are never overwritten. `gopls` needs `go.mod`/`go.work`; `rust_analyzer` needs
  `Cargo.toml`.
- Python: `<leader>cv` selects a venv (venv-selector, fzf-lua picker), cached per workspace.
  Independently, pyright's `before_init` falls back to `VIRTUAL_ENV` or a local
  `.venv`/`venv`/`env`. Only sets `pythonPath` when none is configured, so an explicit
  selection always wins — do not "simplify" that check away.
- Theme: only nightfox (the plugin) is declared, and it loads the **`nordfox`** palette
  (`plugins/themes.lua`). `vim.g.colors_name` must be `nordfox`; check with
  `nvim --headless "+lua print(vim.g.colors_name)" +qa`. Other palettes are
  `nightfox`, `dayfox`, `dawnfox`, `duskfox`, `carbonfox`, `terafox`.

## Keymaps (new/changed)

- `<leader>sf` files, `<leader>sg` grep, `<leader>sw` word, `<leader>sb` buffers,
  `<leader>sd` diagnostics, `<leader>sh` help, `<leader>sk` keymaps, `<leader>sr` resume.
- `<leader>e` Neo-tree toggle, `<leader>o` focus, `\` reveal current file.
- `<C-\>` terminal toggle, `<leader>tt` float, `<leader>th` horizontal.
- `<leader>cf` format, `<leader>ca` code action, `<leader>rn` rename, `<leader>q` diagnostics
  to loclist, `<leader>cv` select venv, `<leader>cg` generate compile_commands.json.
  Leader is space.

## Conventions

- Plugin files return a lazy spec table (`opts`, `keys`, `config`); keep `config` local to the spec.
- Existing files use tabs (stylua config); match the file you edit.
