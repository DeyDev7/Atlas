# Repository Guidelines

Atlas is a personal knowledge base and environment-setup repo (no build system, no CI). It stores study notes/code samples and cross-machine dotfiles/scripts.

## Structure

- `knowledge/` — Standalone learning notes and runnable samples.
  - `langs/` (e.g., `python/`, `c_cpp/cpp/`) and `computer-science/` (`algorithms/`, `dataStructures/`).
  - Images live beside related notes (e.g., `knowledge/computer-science/dataStructures/arrays/img/`).
- `system/dotfiles/` — Source-of-truth dotfiles (`.zshrc`, `.tmux.conf`, `.gitconfig`, `.p10k.zsh`, `config/nvim/`, `config/oh-my-posh/`); `package-inventory.md` is generated here.
- `system/scripts/` — Environment management scripts; see `system/scripts/README.md` for details.

## Commands (run from repo root)

| Command | Purpose |
|---|---|
| `bash system/scripts/setup-env.sh install` | Full machine setup (installs packages, writes shell config, then collects dotfiles + regenerates inventory) |
| `bash system/scripts/setup-env.sh restore` | Restore dotfiles from `system/dotfiles/` to `$HOME` |
| `bash system/scripts/setup-env.sh collect` | Copy current machine dotfiles into `system/dotfiles/` |
| `bash system/scripts/setup-env.sh inventory` | Regenerate `system/dotfiles/package-inventory.md` |
| `bash system/scripts/setup-env.sh help` | Usage (default when no command given) |

## Script gotchas

- `setup-env.sh` is the canonical script. Legacy scripts (`collect-configs.sh`, `restore.sh`, `generate-inventory.sh`) exist for backward compat but drift from it (different file sets/behavior); prefer `setup-env.sh`.
- `setup-env.sh install` is not read-only: it backs up and overwrites shell config in `$HOME`, then runs collect + inventory, which updates files in `system/dotfiles/`.
- `collect-configs.sh` also captures `~/.ssh/config` and `~/.config/oh-my-posh` and removes nvim `*.log`/`*.bak` files; `setup-env.sh collect` does not collect SSH/oh-my-posh. `restore.sh` is Linux-focused and has its own package/list logic.
- Dotfile restores/backups use a timestamp suffix like `.bak.YYYYMMDD_HHMMSS`.

## Style & verification

- **Shell**: `#!/usr/bin/env bash`, `set -euo pipefail`, 4-space indentation, clear log output. Keep scripts runnable from repo root; new setup behavior should go in `setup-env.sh` or a new script under `system/scripts/` with a README update.
- **C++ samples**: follow existing concise style/naming (e.g., `fibonacci.cpp`).
- **Python samples**: `snake_case`, PEP 8.
- **Markdown**: descriptive headings; keep notes under the relevant topic directory.
- No automated tests. Verify shell-script changes manually on a supported OS (macOS or Linux/WSL). Keep knowledge samples runnable in isolation (e.g., `python3 knowledge/langs/python/main.py`, or compile a single `.cpp` with `g++`).

## Commits

- Use descriptive, sentence-style commit messages that name the affected area (knowledge, scripts, or dotfiles). Keep commits focused on one area.
