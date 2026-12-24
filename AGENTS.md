# Repository Guidelines

Atlas is a personal knowledge base **plus** the source of truth for replicating a
WSL2/Ubuntu dev workstation. No build system, no CI, no tests. The whole point of
`system/` is that a wiped machine can be rebuilt from it — treat restore fidelity as a
correctness requirement, not a convenience.

## Structure

- `knowledge/` — standalone notes and samples (`langs/`, `computer-science/`). Samples must
  run in isolation: `python3 knowledge/langs/python/main.py`, `g++ -o /tmp/fib knowledge/.../fibonacci.cpp`.
- `system/dotfiles/` — what gets deployed to `$HOME`:
  `.zshrc`, `.tmux.conf`, `.p10k.zsh`, `.gitconfig`, `config/nvim/` (its own repo-style
  history, has its own `AGENTS.md` — read it before touching Lua), `config/oh-my-posh/`,
  `config/ssh/config`. `package-inventory.md` is **generated** — never hand-edit.
- `system/scripts/` — `setup-env.sh` (canonical), plus three legacy scripts. See
  `system/scripts/README.md` and `HOWTO-USAGE.md` (partly stale — see below).

## Commands (run from repo root)

| Command | Purpose |
|---|---|
| `bash system/scripts/setup-env.sh install` | Packages → deploy dotfiles → inventory (one-shot rebuild) |
| `bash system/scripts/setup-env.sh restore` | Dotfiles repo → `$HOME` (backs up to `.bak.YYYYMMDD_HHMMSS`) |
| `bash system/scripts/setup-env.sh collect` | `$HOME` dotfiles → repo (rsync-mirrors deletions) |
| `bash system/scripts/setup-env.sh inventory` | Regenerate `system/dotfiles/package-inventory.md` |

Verify a restore *without touching `$HOME`*: back up first, or dry-run `restore_dotfiles`
into a temp `HOME` (source the script with `main "$@"` stripped, override
`REPO_ROOT`/`DOTFILES_DIR`, call `restore_dotfiles`), then `diff -rq` against
`system/dotfiles/`.

## Verified properties (keep these true)

- `install` **deploys** dotfiles via `restore_dotfiles`; it does not generate a shell
  template and does not run `collect`. A fresh machine therefore can never overwrite the
  repo. Packages are installed from `install_system_dependencies` (APT + brew, taps
  `kilo-org`, `steipete`, `yakitrak`) and `install_dev_tools` (NVM, pnpm, uv tools,
  pipx tools, rustup).
- Every formula/apt package in the arrays was validated to resolve (44 formulae,
  79 apt packages). If you add one, validate it: `brew info --json=v2 <f>` fails silently
  for renamed formulae — `fasd` no longer exists, `tldr` is provided by `tealdeer`, and
  the tap-pinned CLI is installed as bare `wacli`.
- Inventory tool checks must use **binary** names (`rg`, `delta`, `gpg`), not formula
  names (`ripgrep`, `git-delta`, `gnupg`) — they aren't on a non-login PATH.
- `collect`/`collect-configs.sh` exclude `.git/`, `lazy/`, `*.log`, `*.bak`, `*.orig` and
  use `rsync --delete`, so deleting a file in `$HOME` also drops it from the repo (this is
  how the stale `betterTerm.lua` / `lua/custom/themes.lua` were removed).

## Script gotchas

- `setup-env.sh` must run inside the git repo (`verify_repo` checks `$REPO_ROOT/.git`).
- Shell deployment happens in `restore_dotfiles`; there is no `configure_shell` anymore.
  `restore`/`restore.sh` **move** the existing file to `.bak` before copying the repo's.
- `restore.sh` hardcodes `/home/linuxbrew/...` (Linux-only; no macOS path).
- `install_dev_tools` sources `nvm.sh` again after `nvm install` so `npm install -g pnpm`
  binds to the nvm node instead of a stale `~/.local/bin/node`.
- `.zshrc` must keep `path=(...)` assignments (with `typeset -U path`); **never** add
  `export PATH=...` lines — doing so re-dedups incorrectly and shadows Homebrew's
  node/uv/claude with stale `~/.local/bin` copies. This was a real bug, removed
  2026-11-25; the comment at the end of the file explains it.
- zsh-syntax-highlighting must be sourced **last**; powerlevel10k instant-prompt must stay
  near the top. Preserve that ordering.
- `~/.zshenv` is now tracked (sources `~/.cargo/env` guarded by `-f`). The Google Cloud SDK
  under `~/google-cloud-sdk/` is still untracked, but `.zshrc` guards it with `-f`.

## Style

- **Shell**: `#!/usr/bin/env bash`, `set -euo pipefail`, 4-space indent, `log_*` helpers.
- **Python** samples: `snake_case`, PEP 8. **C++**: match `fibonacci.cpp` style.
- **Markdown**: descriptive headings; keep notes under their topic dir.
- New setup behavior belongs in `setup-env.sh` (or a new script under `system/scripts/`
  + README update), not scattered elsewhere.

## Commits

Descriptive, sentence-style, naming the area (knowledge, scripts, dotfiles). One area per
commit. `system/dotfiles/config/nvim/` changes also need a `CHANGELOG.md` entry (its own
`AGENTS.md` rule). Avoid committing machine-specific junk (`*:Zone.Identifier` is
gitignored and must stay untracked).
