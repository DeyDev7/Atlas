# Atlas

This repository exists to keep my development environment portable and reproducible. It is a single place for the setup scripts and dotfiles that let me configure a new machine — or recover an existing one — with the same shell, editor, and toolchain configs.

## What's here

- **`system/dotfiles/`** — My personal configs: `.zshrc`, `.zshenv`, `.gitconfig`, `.tmux.conf`, `.p10k.zsh`, Neovim config under `config/nvim/`, oh-my-posh theme under `config/oh-my-posh/`, and `config/ssh/config`.
- **`system/scripts/`** — Environment setup and management shell scripts:
  - `setup-env.sh` — Unified cross-platform setup (macOS and Linux/WSL) that installs tools **and** deploys dotfiles.
  - `collect-configs.sh` — Collect current machine's dotfiles back into the repo.
  - `restore.sh` — Linux-only full rebuild from the package inventory and dotfiles.
  - `generate-inventory.sh` — Regenerate a markdown inventory of installed packages.

## Usage

From the repository root:

```bash
# Rebuild a machine from scratch (packages + dotfiles), then verify:
#   restart the shell, then compare against `system/dotfiles/`
bash system/scripts/setup-env.sh install

# Collect current dotfiles back into the repo
bash system/scripts/setup-env.sh collect

# Only redeploy dotfiles (after `install` already ran, or on an existing box)
bash system/scripts/setup-env.sh restore

# Generate a package inventory
bash system/scripts/setup-env.sh inventory
```

`install` = packages → `restore` (dotfiles) → `inventory`. It does **not** run
`collect`, so it never writes the current machine's state back into the repo.

For full details, see [`system/scripts/README.md`](system/scripts/README.md).

## Why this exists

Machines drift, break, and get replaced. This repo is the source of truth for my environment so that rebuilding a setup is a short series of commands instead of remembering manual steps.
