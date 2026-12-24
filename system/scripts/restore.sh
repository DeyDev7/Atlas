#!/usr/bin/env bash
# restore.sh - Automated environment setup based on package-inventory.md

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/dotfiles"

echo "🚀 Starting environment restoration..."

# 1. APT Packages
echo "🐧 Installing APT packages..."
APT_PACKAGES=(
    build-essential curl git zsh htop tree unzip wget file pipx rsync
    ca-certificates gnupg pkg-config patchelf python3-pip python3-venv
    python3-full python3.14 python3.14-dev python3.14-venv
    silversearcher-ag fd-find lsd lua5.1 lua5.4 ffmpeg graphviz
    p7zip-full php-cli swi-prolog postgresql tailscale openvpn
    obsidian cmdtest traceroute tree-sitter-cli xvfb gnome-keyring libsecret-tools
    libasound2-dev libatk1.0-dev libatk-bridge2.0-dev libatspi2.0-dev
    libcairo2 libcups2-dev libdbus-1-3 libdrm2 libfontconfig1 libfreetype6
    libgbm1 libgit2-dev libglib2.0-dev libgtk-3-dev libnotcurses-dev
    libnspr4 libnss3 libpango-1.0-0 librsvg2-dev libssl-dev
    libwebkit2gtk-4.1-dev libx11-6 libxcb1 libxcomposite1 libxdamage1
    libxext6 libxfixes3 libxkbcommon0 libxrandr2
    fonts-freefont-ttf fonts-ipafont-gothic fonts-liberation
    fonts-noto-color-emoji fonts-tlwg-loma-otf fonts-unifont
    fonts-wqy-zenhei xfonts-cyrillic xfonts-scalable
)
sudo apt update
sudo apt install -y "${APT_PACKAGES[@]}"

# 2. Homebrew
if ! command -v brew &>/dev/null; then
    echo "🍺 Installing Homebrew..."
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    # Add brew to path for the current session
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

echo "🍺 Updating Homebrew and installing formulae..."
brew tap kilo-org/tap
brew tap steipete/tap
brew tap yakitrak/yakitrak
BREW_FORMULAE=(
    bat btop docker-completion dust eza fastfetch fd fzf gh git-delta git-lfs go
    gemini-cli gogcli jq lazydocker lazygit neovim notcurses pkgconf
    powerlevel10k ripgrep tealdeer tree uv yq zoxide
    zsh-autosuggestions zsh-syntax-highlighting fish
    kilo-org/tap/kilo wacli yakitrak/yakitrak/notesmd-cli
)
brew install "${BREW_FORMULAE[@]}"

# 3. NVM & NPM
if [[ ! -d "$HOME/.nvm" ]]; then
    echo "📦 Installing NVM..."
    curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash
    export NVM_DIR="$HOME/.nvm"
    [ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
fi

echo "📦 Installing global packages via pnpm..."
# Ensure node is installed
nvm install --lts
nvm alias default --lts
# Ensure pnpm is available (nvm is already sourced above)
npm install -g pnpm

PNPM_PACKAGES=(
    @anthropic-ai/claude-code
    @google/gemini-cli
    @opencode/cli
    @openai/codex
    cline
    pake-cli
    tree-sitter-cli
)
pnpm add -g "${PNPM_PACKAGES[@]}"

# 3b. uv + Python tools
if ! command -v uv &>/dev/null; then
    echo "🐍 Installing uv..."
    curl -LsSf https://astral.sh/uv/install.sh | sh
    export PATH="$HOME/.local/bin:$PATH"
fi
uv python install 3.12 2>/dev/null || echo "⚠️  could not pre-install Python 3.12"
uv tool install browser-use free-claude-code headroom-ai || echo "⚠️  some uv tools failed"

# 3c. pipx tools
if command -v pipx &>/dev/null; then
    for pkg in cmake meson ninja compiledb aider-chat bbot litellm; do
        pipx install "$pkg" 2>/dev/null || pipx upgrade "$pkg" 2>/dev/null || echo "⚠️  pipx: $pkg skipped"
    done
fi

# 4. Oh My Zsh
if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    echo "🐚 Installing Oh My Zsh..."
    sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
fi

# 5. Restore Dotfiles
echo "📂 Restoring configuration files..."
BACKUP_SUFFIX=".bak.$(date +%Y%m%d_%H%M%S)"
FILES=(
    ".zshrc"
    ".zshenv"
    ".tmux.conf"
    ".p10k.zsh"
    ".gitconfig"
)

for file in "${FILES[@]}"; do
    if [[ -f "$DOTFILES_DIR/$file" ]]; then
        # Backup existing if any (timestamped so backups never overwrite each other)
        [[ -f "$HOME/$file" ]] && mv "$HOME/$file" "$HOME/${file}${BACKUP_SUFFIX}"
        cp "$DOTFILES_DIR/$file" "$HOME/$file"
        echo "✅ Restored $file"
    fi
done

# Restore nvim + oh-my-posh config
for name in nvim oh-my-posh; do
    src="$DOTFILES_DIR/config/$name"
    dst="$HOME/.config/$name"
    if [[ -d "$src" ]]; then
        mkdir -p "$HOME/.config"
        [[ -d "$dst" ]] && mv "$dst" "${dst}${BACKUP_SUFFIX}"
        cp -r "$src" "$dst"
        echo "✅ Restored $name config"
    fi
done

# Restore ssh config
if [[ -f "$DOTFILES_DIR/config/ssh/config" ]]; then
    mkdir -p "$HOME/.ssh"
    chmod 700 "$HOME/.ssh"
    [[ -f "$HOME/.ssh/config" ]] && mv "$HOME/.ssh/config" "$HOME/.ssh/config${BACKUP_SUFFIX}"
    cp "$DOTFILES_DIR/config/ssh/config" "$HOME/.ssh/config"
    chmod 600 "$HOME/.ssh/config"
    echo "✅ Restored ssh config"
fi

echo "✨ Environment restoration complete! Please restart your terminal."
