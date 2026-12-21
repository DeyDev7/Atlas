# Changelog

All changes to this Neovim config are recorded here and as one git commit per phase.
The repo was initialized on 2026-11-24 with the pre-change state as the first commit.

- Inspect a phase: `git log --oneline` then `git show <sha>`
- Revert a phase: `git revert <sha>`
- Compare to the untouched original: `git diff 20b3bf8..HEAD`

---

## 2026-11-24 — Phase 1: cleanup, persistent history, indentation

**Problems found**

- `XDG_STATE_HOME` is redirected to `/tmp/nvim`, so `shada` and undo history were wiped
  every reboot.
- Dead/unused items: `lua/custom/themes.lua` (never imported, referenced uninstalled
  `cyberdream`), `catppuccin` (declared but nightfox always wins), `nvim.log`,
  `lazy-lock.json.bak`, empty `v:null/` directory.
- Global 4-space `expandtab` applied to Go, which is tab-indented by convention.
- `formatoptions` default caused comment continuation / auto-wrap while coding.

**Changes**

- `init.lua`
  - `vim.loader.enable()` for bytecode-cached startup.
  - `undodir` and `shadafile` now under `stdpath("data")` (`~/.local/share/nvim`)
    instead of `/tmp`. XDG cache/state stay in `/tmp` as originally intended.
  - `formatoptions = "cqjl"`: no comment continuation on `<CR>`/`o`, no auto-wrap.
  - New `FileType` autocmd `user_indent`: Go/make/tmux use tabs (`noexpandtab`, 4);
    Lua/JSON/YAML/TOML/HTML/CSS use 2 spaces; everything else keeps 4 spaces.
- `lua/custom/plugins/defaults.lua`: dropped the unused catppuccin spec.
- Deleted `lua/custom/themes.lua`, `nvim.log`, `lazy-lock.json.bak`, `v:null/`.

**Verified**

- `nvim --headless +qa` exits 0; active colorscheme is still `nightfox`.
- `undodir=/home/daimo/.local/share/nvim/undo`, shada under the same data dir.
- Go buffer reports `expandtab=false, shiftwidth=4`; Python keeps 4 spaces.

---

## 2026-11-24 — Phase 2: treesitter, search UI, terminal, lazy Neo-tree

**Problems found**

- No treesitter at all: only legacy regex `syntax on`. Slow/incorrect highlighting and
  indentation on large C/C++/Rust/Go files.
- No file finder or project-wide grep (`rg`/`fzf` were installed but unused).
- No discoverable keymaps (`which-key` absent).
- `betterTerm.nvim` options (`height`, `direction`, `focus_on_open`) do not exist in the
  plugin, and no keymap opened a terminal.
- Neo-tree loaded eagerly at startup for no benefit.

**Changes**

- Added `lua/custom/plugins/treesitter.lua`: `nvim-treesitter` `main` branch (Neovim 0.12 +
  tree-sitter CLI), parsers for bash/c/cpp/diff/dockerfile/gitcommit/go/json/lua/make/
  markdown(inline)/python/query/regex/rust/toml/vim/vimdoc/yaml, highlighting on every
  `FileType`, treesitter folds where fold queries exist. Treesitter indentation is
  deliberately **not** enabled (experimental; formatting covers indentation).
- Added `lua/custom/plugins/fzf.lua`: fzf-lua with `<leader>sf` files, `<leader>sg` grep,
  `<leader>sw` word, `<leader>sb` buffers, `<leader>sd` diagnostics, `<leader>sh` help,
  `<leader>sk` keymaps, `<leader>sr` resume, `<leader><leader>` files.
- Added `lua/custom/plugins/which-key.lua` with group labels for the leader menus.
- Replaced `betterTerm.nvim` with `toggleterm.nvim`: `<C-\>` toggles a horizontal terminal,
  `<leader>tt` floats one, `<leader>th` opens horizontal.
- Neo-tree is now `lazy = true` (loads on `:Neotree`/its keys) and gained `<leader>e`
  toggle and `<leader>o` focus. `\` still reveals the current file.
- `:Lazy clean` removed `betterTerm.nvim`, `catppuccin`, and the stale `neodev.nvim`.

**Verified**

- Parsers attach for go, rust, c and python; treesitter folds active on Go.
- `fzf-lua`, `toggleterm`, `which-key` and `Neotree` all load on demand.
- `nvim --headless +qa` exits 0; startup remains ~0.05–0.07 s.
- `lazy-lock.json` contains only plugins still declared in the config.

---

## 2026-11-24 — Phase 3: language servers and formatting

**Problems found**

- LSP was wired only for Lua, Python, Bash, JSON and YAML. Mason already had `gopls`,
  `clangd` and `rust-analyzer` binaries, but Go, C/C++ and Rust files got no LSP at all.
- No formatter: no format-on-save and no manual format keymap.
- `mason-lspconfig` used the removed `automatic_installation` option and called
  `mason.setup()` a second time.

**Changes**

- `lua/custom/plugins/lsp.lua`
  - Servers now include `gopls`, `clangd`, `rust_analyzer` (plus existing Lua/Python/Bash/
    JSON/YAML). `ruff` is listed explicitly for Python linting next to `pyright`.
  - `vim.lsp.config("*", { capabilities = ... })` + per-server settings; diagnostics get
    `severity_sort`.
  - Added `mason-tool-installer.nvim` for non-LSP tools: `stylua`, `ruff`, `clang-format`,
    `markdownlint`.
  - Removed the duplicate `require("mason").setup({})` and the obsolete
    `automatic_installation` option.
- Added `lua/custom/plugins/conform.lua`: format on save plus `<leader>cf`; `stylua` (Lua),
  `ruff_organize_imports` + `ruff_format` (Python), `gofmt` (Go), `rustfmt` (Rust),
  `clang-format` (C/C++), LSP fallback, skipped above 10k lines.
- Added `stylua.toml` (tabs, 120 columns) so formatting this config is deterministic.
- `nvim-cmp`: buffer completions now skip buffers with more than 5000 lines (avoids the
  common "completion gets slow in a big file" lag) and the popup is capped at 50 entries.
- `toggleterm`: registered the `:ToggleTerm` command as a lazy-load trigger, so it works when
  typed directly as well as via `<C-\>`, `<leader>tt`, `<leader>th`.
- Installed `ruff` and `clang-format` through Mason. `goimports` was attempted, but its
  Mason installer aborts here, so Go formatting uses the already-installed `gofmt`.

**Verified**

- LSP attaches: `gopls` (Go), `pyright`+`ruff` (Python), `rust_analyzer` (Rust), `clangd` (C).
- Format-on-save rewrote misformatted samples correctly for Lua, Python, Go, C and Rust.
- `:checkhealth vim.lsp` only shows benign unknown-filetype warnings for lspconfig extras.
- `nvim --headless +qa` exits 0; startup stays ~0.05–0.06 s.

---

## 2026-11-24 — Phase 4: tmux-related input lag and true color

**Problems found**

- `:checkhealth` reported tmux `escape-time 500` (a 500 ms wait after `<Esc>`, felt as input
  lag in the editor) and `focus-events off` (`'autoread'` not told when the pane refocuses).
- tmux's copy-mode `y` binding called `xclip`, which is not installed, so copying failed.
- RGB support was not advertised to tmux (`terminal-features` lacked `RGB`).

**Changes outside this repo (recorded here on purpose)**

- `~/.tmux.conf`: `escape-time` 500 → 10, `focus-events on`, `set-clipboard on`,
  appended `xterm*:RGB` to `terminal-features`, and replaced the `xclip` copy binding with
  `copy-pipe-and-cancel` (the tmux buffer is forwarded to the system clipboard).
  Loaded with `tmux source-file ~/.tmux.conf`; original saved as
  `docs/backups/tmux.conf.orig`.

**Changes in this repo**

- `init.lua`: explicit `vim.o.termguicolors = true` (nightfox set it implicitly).

**Verified**

- `tmux show-options`: `escape-time 10`, `focus-events on`, `set-clipboard on`, RGB feature
  present, copy-mode `y` binding no longer references `xclip`.
- `nvim --headless +qa` exits 0; `termguicolors=true`.

**Known remaining warning**

- `$TERM` inside tmux is `xterm-256color` while tmux's `default-terminal` is `tmux-256color`;
  the mismatch comes from the shell/terminal environment, not this config. Harmless for
  colors now that RGB is advertised.

---

## 2026-11-24 — Phase 5: Python venvs and clangd databases

**Problems found**

- Pyright used the system interpreter; per-project virtualenvs were invisible.
- clangd had no `compile_commands.json` workflow, so C/C++ projects got no flags or
  include paths (verified: a header only reachable via `-Iinc` produced "'foo.h' file not
  found" before, and nothing after).
- Neither `cmake`, `meson`, `bear` nor `compiledb` was available for generating databases.

**Changes**

- New `lua/custom/plugins/venv.lua`: `venv-selector.nvim` on `ft=python`, picker fzf-lua,
  `<leader>cv` selects a venv; selection cached per workspace and re-activated.
- `lua/custom/plugins/lsp.lua`: pyright `before_init` picks an interpreter —
  `VIRTUAL_ENV` first, then a local `.venv`/`venv`/`env` — and only when no `pythonPath`
  is already configured. So venv-selector's explicit choice wins, while plain projects with
  a local venv work without the plugin.
- New `lua/custom/compile_commands.lua` (+ `init.lua` hook): `:CompileCommands[!]` and
  `<leader>cg` generate the database. Order: existing DB → CMake
  (`-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`, when cmake is installed) → Meson → `compiledb -n make`
  for Makefiles. A database in `build/` is symlinked to the project root (where clangd looks),
  never overwriting a user-managed file. clangd is restarted afterwards.
- Installed `compiledb` with pipx (`~/.local/bin` is on PATH) — this is what makes Makefile
  projects work here, since cmake/meson/bear are absent.

**Verified**

- With `.venv`: pyright `pythonPath` = `.venv/bin/python` without any plugin activation.
- `activate_from_path(/tmp/othervenv/...)` switches pyright to that interpreter and sets
  `VIRTUAL_ENV`; explicit selection is not overwritten by the fallback.
- `:CompileCommands` on a Makefile project generated a DB; re-running without `!` reused it;
  `:CompileCommands!` regenerated it; a missing cmake produced a clear warning.
- `build/compile_commands.json` was symlinked to the project root.
- clangd diagnostics for a `-Iinc` header went 2 errors → 0 after generating the DB.
- `nvim --headless +qa` exits 0; startup stays ~0.05–0.06 s; `:checkhealth vim.lsp` no errors.

**Notes / limits**

- CMake generation requires `cmake` to be installed; the command reports it as missing here.
- Meson requires `meson` (installed later, see Phase 6).
- Databases generated by build systems are per-directory; rerun after adding source files.

---

## 2026-11-24 — Phase 6: Meson toolchain and reconfigure fix

**Problems found**

- `meson` and `ninja` were genuinely absent: no binary on PATH or in `/usr{,/local}/bin`,
  no Homebrew formula, no apt package, no `mesonbuild` Python module, no pipx/uv install,
  and none in any project venv. So the Meson branch of `:CompileCommands` could only warn.
- Re-running `meson setup` on an already-configured build dir could leave a truncated
  `compile_commands.json` (`[]`) behind.

**Changes**

- Installed `meson` (1.12.1) and `ninja` (1.13.2) with pipx; both land in `~/.local/bin`.
- `lua/custom/compile_commands.lua`: use `meson setup --reconfigure` when
  `build/meson-private/coredata.dat` already exists.

**Verified**

- Fresh Meson project: `:CompileCommands` produced a 297-byte `build/compile_commands.json`
  and symlinked it to the project root.
- `clangd --check` loaded the symlinked DB and reported "All checks completed, 0 errors".
- In Neovim, clangd publishes no diagnostics for a header found only via the DB's `-I../inc`;
  the same file reported 2 errors before generation.
- `nvim --headless +qa` exits 0 after the change.

**Notes**

- `cmake` is still absent; install it (`brew install cmake` or `pipx install cmake`) if you
  want the CMake branch. Make and Meson now work end to end.

---

## 2026-11-24 — Phase 7: CMake generator verified

**Context**

- `cmake` 4.4.5 was installed by the user via pipx (`~/.local/bin/cmake`), so the last
  untested branch of `:CompileCommands` is now usable.

**Correction to Phase 6**

- The Meson "0 errors" check there used `vim.uv.sleep`, which blocks the event loop and would
  never show LSP diagnostics. Re-verified with `vim.wait` (events processed): Meson goes
  2 errors → 0, so the conclusion stands, but the method note is fixed.

**Verified (all with `vim.wait`, not blocking sleep)**

- CMake project (`CMakeLists.txt`, header reachable only via `target_include_directories`):
  before generation clangd reports 2 errors; `:CompileCommands` runs
  `cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON`, writes a 226-byte DB, and symlinks
  it to the project root. Afterwards clangd reports 0 errors and `clangd --check` says
  "All checks completed, 0 errors" with the `-I/tmp/cc-cmake2/inc` flag loaded from the DB.
- Meson project re-run from scratch: 2 errors → 0 after generation.
- Makefiles/compiledb path unchanged and still working.

**Toolchain now available (all pipx, `~/.local/bin`)**

- `cmake` 4.4.5, `meson` 1.12.1, `ninja` 1.13.2, `compiledb` 0.10.7.

---

## 2026-11-25 — Phase 8: remove treesitter fold markers

**What it was**

- The "dropdown next to the code that collapses vertically" was the **nvim-treesitter `folds`
  feature**, enabled in Phase 2. It set `foldmethod=expr` with
  `foldexpr=v:lua.vim.treesitter.foldexpr()`, so Neovim drew fold columns and recomputed fold
  levels on every edit/scroll, for every language that ships fold queries.
- Verified on Go/Python/Rust buffers: `foldmethod=expr`, `foldexpr=v:lua.vim.treesitter.foldexpr()`.
- The original config (commit `20b3bf8`) had no fold settings, i.e. default `manual`.

**Measured cost**

- ~20–25 ms per 200 fold updates on a 10k-line Python file vs ~3 ms with `foldmethod=manual`,
  plus constant recomputation while scrolling.

**Change**

- `lua/custom/plugins/treesitter.lua`: the `FileType` autocmd now only starts treesitter
  highlighting; the fold block was deleted. This restores Neovim's default `foldmethod=manual`.

**Verified**

- Go/Python/Rust buffers now report `foldmethod=manual` and `foldexpr=0`.
- Treesitter highlighting still active (`go_parser=true`, `highlighter.active`).
- `nvim --headless +qa` exits 0.

**If you want folding back**

- Manual: `zf` on a selection, `zR`/`zM` for all/none.
- Config-only (no plugin): restore `foldmethod=expr` + `foldexpr` in a `FileType` autocmd.
  Trade-off is the recompute cost measured above.

---

## 2026-11-25 — Phase 9: Nord colorscheme

**Change**

- `lua/custom/plugins/themes.lua`: `colorscheme nightfox` → `colorscheme nordfox`. That is
  nightfox.nvim's built-in Nord palette, so no new plugin/dependency was added, and the
  existing `transparent = true` option still applies.

**Verified**

- `vim.g.colors_name = nordfox`; `termguicolors=true`, `background=dark`.
- Nord colors resolve: `String` #a3be8c (frost green), `Keyword` #b48ead (aurora purple),
  `Type` #ebcb8b (Nord yellow), `Function` #8cafd2, `Comment` #60728a.
- Treesitter highlighting still applies on top (Go file: 19 captures from `highlights` query,
  e.g. `keyword.import`, `keyword.function`, `comment`), so nordfox colors reach actual tokens.
- `nvim --headless +qa` exits 0; startup unchanged (~0.06 s).




