#!/usr/bin/env bash
# collect-configs.sh - Gathers local dotfiles into the repo

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/dotfiles"
mkdir -p "$DOTFILES_DIR/config"

echo "📂 Collecting dotfiles into $DOTFILES_DIR..."

# List of files to collect from $HOME
FILES=(
    ".zshrc"
    ".zshenv"
    ".tmux.conf"
    ".p10k.zsh"
    ".gitconfig"
)

for file in "${FILES[@]}"; do
    if [[ -f "$HOME/$file" ]]; then
        cp "$HOME/$file" "$DOTFILES_DIR/"
        echo "✅ Copied $file"
    else
        echo "⚠️ $file not found in $HOME"
    fi
done

# Collect ~/.config/nvim and ~/.config/oh-my-posh, mirroring deletions so stale
# files do not linger in the repo and get restored onto the next machine.
for name in nvim oh-my-posh; do
    src="$HOME/.config/$name"
    dst="$DOTFILES_DIR/config/$name"
    if [[ -d "$src" ]]; then
        mkdir -p "$dst"
        if command -v rsync &>/dev/null; then
            rsync -a --delete \
                --exclude='.git/' --exclude='lazy/' \
                --exclude='*.log' --exclude='*.bak' --exclude='*.orig' \
                "$src/" "$dst/"
        else
            cp -r "$src/." "$dst/"
            find "$dst" -type f \( -name '*.log' -o -name '*.bak' -o -name '*.orig' \) -delete 2>/dev/null || true
        fi
        echo "✅ Copied $name config"
    else
        echo "⚠️ $src not found"
    fi
done

# Collect ~/.ssh/config (never collect private keys)
if [[ -f "$HOME/.ssh/config" ]]; then
    mkdir -p "$DOTFILES_DIR/config/ssh"
    cp "$HOME/.ssh/config" "$DOTFILES_DIR/config/ssh/config"
    chmod 600 "$DOTFILES_DIR/config/ssh/config"
    echo "✅ Copied ssh config"
else
    echo "⚠️ ~/.ssh/config not found"
fi

echo "✨ Collection complete."
