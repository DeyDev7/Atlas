#!/usr/bin/env bash
# setup-env.sh - Unified environment setup script for cross-platform development
# Supports: macOS, Linux (WSL/Ubuntu/Debian)
# Uses: Homebrew, pnpm, uv (instead of pip) for secure, reproducible environment setup

set -euo pipefail

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/../.." && pwd)"
DOTFILES_DIR="${REPO_ROOT}/system/dotfiles"
BACKUP_SUFFIX=".bak.$(date +%Y%m%d_%H%M%S)"

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() { echo -e "${BLUE}[INFO]${NC} $*"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $*"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# Verify we're in the right directory
verify_repo() {
    if [[ ! -d "${REPO_ROOT}/.git" ]]; then
        log_error "This script must be run from within the Atlas repository"
        log_error "Current directory: $(pwd)"
        log_error "Expected to find .git in: ${REPO_ROOT}"
        exit 1
    fi
}

# Detect operating system
detect_os() {
    case "$(uname -s)" in
        Darwin*)
            OS="macOS"
            ;;
        Linux*)
            OS="linux"
            ;;
        *)
            log_error "Unsupported operating system: $(uname -s)"
            exit 1
            ;;
    esac
    log_info "Detected OS: ${OS}"
}

# Check if running with sufficient privileges (for Linux package installation)
check_privileges() {
    if [[ "${OS}" == "linux" && "$EUID" -ne 0 ]]; then
        log_info "Some operations will require sudo privileges on Linux"
    fi
}

# Create necessary directories
setup_directories() {
    mkdir -p "${DOTFILES_DIR}"
    mkdir -p "${DOTFILES_DIR}/config"

    # Ensure local bin directory exists
    mkdir -p "${HOME}/.local/bin"

    # Ensure config directory exists
    mkdir -p "${HOME}/.config"
}

# Install system dependencies based on OS
install_system_dependencies() {
    log_info "Installing system dependencies..."

    if [[ "${OS}" == "macOS" ]]; then
        # macOS - Use Homebrew for everything
        if ! command -v brew >/dev/null 2>&1; then
            log_info "Installing Homebrew..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

            # Add Homebrew to PATH for this session
            if [[ "$(uname -m)" == "arm64" ]]; then
                eval "$(/opt/homebrew/bin/brew shellenv)"
            else
                eval "$(/usr/local/bin/brew shellenv)"
            fi
        else
            log_info "Homebrew already installed, updating..."
            brew update
        fi

        # Install core packages via Homebrew
        log_info "Installing core packages via Homebrew..."
        BREW_PACKAGES=(
            # Shell and terminal
            zsh git tmux

            # Essential CLI tools (replacing defaults with better versions)
            bat eza fd fzf gh git-delta glow htop jq lazygit
            neovim ripgrep tealdeer tree uv
            yq zoxide zsh-autosuggestions zsh-syntax-highlighting powerlevel10k

            # Development tools
            go node npm  # Node via brew, but we'll use nvm for version management

            # Security and networking
            curl wget openssl

            # Productivity
            fzf dust btop fastfetch lazydocker docker-completion notcurses pkgconf
            git-lfs gnupg fish
        )

        brew install "${BREW_PACKAGES[@]}"

        # Install casks (GUI applications if needed)
        log_info "Installing Homebrew casks..."
        BREW_CASKS=(
            # Add any GUI apps you need here
            # firefox
            # visual-studio-code
            # 1password
            # docker
        )

        if [[ ${#BREW_CASKS[@]} -gt 0 ]]; then
            brew install --cask "${BREW_CASKS[@]}"
        fi

    elif [[ "${OS}" == "linux" ]]; then
        # Linux - Use APT for system packages, Homebrew for user tools
        log_info "Updating APT package list..."
        sudo apt-get update -qq

        # Install essential system packages via APT
        log_info "Installing essential system packages via APT..."
        APT_PACKAGES=(
            # Base toolchain and shell
            build-essential curl git zsh htop tree unzip wget file pipx rsync
            ca-certificates gnupg pkg-config patchelf python3-pip python3-venv
            python3-full python3.14 python3.14-dev python3.14-venv

            # CLI/apps captured in package-inventory.md
            silversearcher-ag fd-find lsd lua5.1 lua5.4 ffmpeg graphviz
            p7zip-full php-cli swi-prolog postgresql tailscale openvpn
            obsidian cmdtest traceroute tree-sitter-cli xvfb

            # GTK/WebKit + font stacks pulled in by Electron-style apps
            # (obsidian, chrome-for-testing). Kept so `pake`/Tauri builds work.
            gnome-keyring libsecret-tools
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

        sudo apt-get install -y "${APT_PACKAGES[@]}"

        # Install Homebrew on Linux if not present
        if ! command -v brew >/dev/null 2>&1; then
            log_info "Installing Homebrew on Linux..."
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

            # Add Homebrew to PATH for this session and persistently
            test -d ~/.linuxbrew && eval "$(~/.linuxbrew/bin/brew shellenv)"
            test -d /home/linuxbrew/.linuxbrew && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

            # Add to shell profile for persistence
            {
                echo ""
                echo "# Homebrew"
                echo 'eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"'
            } >> "${HOME}/.zprofile"

            echo 'eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"' >> "${HOME}/.profile"
        else
            log_info "Homebrew already installed, updating..."
            brew update
        fi

        # Taps required by formulae below (and by restore.sh)
        log_info "Tapping Homebrew repositories..."
        brew tap kilo-org/tap
        brew tap steipete/tap
        brew tap yakitrak/yakitrak

        # Install packages via Homebrew (avoiding duplicates with APT)
        log_info "Installing additional packages via Homebrew..."
        BREW_PACKAGES=(
            # Essential CLI tools (better versions than system defaults)
            bat eza fd fzf gh git-delta git-lfs htop jq lazygit
            neovim ripgrep tealdeer tree uv yq zoxide

            # Tools present in current install inventory
            btop docker-completion dust fastfetch gemini-cli gogcli
            lazydocker notcurses pkgconf

            # Tap-pinned tools from the inventory
            kilo-org/tap/kilo
            wacli
            yakitrak/yakitrak/notesmd-cli

            # Shell enhancements
            zsh-autosuggestions zsh-syntax-highlighting powerlevel10k

            # Development tools that might be newer via brew
            go node  # We'll manage Node versions with nvm, but having system node helps

            # Security tools
            gnupg

            # Alternative shells
            fish
        )

        brew install "${BREW_PACKAGES[@]}"

        # Register git-lfs filters (brew only prints a caveat; it does not do this).
        if command -v git-lfs >/dev/null 2>&1; then
            git lfs install --skip-repo >/dev/null 2>&1 || log_warning "git lfs install failed"
        fi

        # Install Linuxbrew dependencies if needed
        if [[ "$(grep -Ei 'debian|buntu|mint' /etc/*release)" ]]; then
            # Debian/Ubuntu specific
            sudo apt-get install -y build-essential curl file git
        fi
    fi
}

# Install and configure development tools
install_dev_tools() {
    log_info "Installing development tools..."

    # Install NVM (Node Version Manager) if not present
    if [[ ! -d "${HOME}/.nvm" ]]; then
        log_info "Installing NVM..."
        curl -o- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.1/install.sh | bash

        # Load NVM for this session
        export NVM_DIR="${HOME}/.nvm"
        [ -s "${NVM_DIR}/nvm.sh" ] && \. "${NVM_DIR}/nvm.sh"
    else
        log_info "NVM already installed"
        export NVM_DIR="${HOME}/.nvm"
        [ -s "${NVM_DIR}/nvm.sh" ] && \. "${NVM_DIR}/nvm.sh"
    fi

    # Install and use latest LTS Node via NVM
    log_info "Installing latest LTS Node.js via NVM..."
    nvm install --lts
    nvm use --lts
    nvm alias default --lts

    # Make sure nvm is sourced again so `npm` resolves to the nvm node in this
    # shell (otherwise a stale ~/.local/bin or brew node can be used).
    export NVM_DIR="${HOME}/.nvm"
    # shellcheck disable=SC1090
    \. "${NVM_DIR}/nvm.sh"
    nvm use default >/dev/null

    # Install pnpm (our primary package manager) via npm (corepack alternative)
    log_info "Installing pnpm (primary package manager)..."
    npm install -g pnpm

    # Install global packages via pnpm (more secure than npm)
    log_info "Installing global packages via pnpm..."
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

    # Configure pnpm
    log_info "Configuring pnpm..."
    pnpm config set store-dir "${HOME}/.local/share/pnpm/store"
    mkdir -p "${HOME}/.local/share/pnpm/store"

    # Install uv (Python package installer) if not already present
    if ! command -v uv >/dev/null 2>&1; then
        log_info "Installing uv (Python package installer)..."
        # Install via the official installer
        curl -LsSf https://astral.sh/uv/install.sh | sh

        # Ensure uv is in PATH for this session
        export PATH="${HOME}/.local/bin:${PATH}"
    else
        log_info "uv already installed"
    fi

    # Install some useful Python tools via uv (instead of pip)
    log_info "Installing useful Python tools via uv..."
    UV_TOOLS=(
        # Captured in package-inventory.md
        browser-use
        free-claude-code
        headroom-ai
    )

    if [[ ${#UV_TOOLS[@]} -gt 0 ]]; then
        # Ensure a modern Python is available for uv-based tools.
        uv python install 3.12 2>/dev/null || log_warning "Could not pre-install Python 3.12 via uv"
        uv tool install "${UV_TOOLS[@]}"
    fi

    # pipx tools (cmake/meson/ninja/compiledb power nvim's :CompileCommands;
    # litellm/aider/bbot are in the inventory).
    if command -v pipx >/dev/null 2>&1; then
        log_info "Installing Python CLI tools via pipx..."
        PIPX_TOOLS=(
            cmake meson ninja compiledb
            aider-chat bbot litellm
        )
        for pkg in "${PIPX_TOOLS[@]}"; do
            pipx install "${pkg}" 2>/dev/null || pipx upgrade "${pkg}" 2>/dev/null || log_warning "pipx: ${pkg} skipped"
        done
    else
        log_warning "pipx not found; skipping pipx tools"
    fi

    # Rust toolchain (rustup). ~/.zshenv sources ~/.cargo/env, which this creates.
    if ! command -v cargo >/dev/null 2>&1 && [[ ! -x "${HOME}/.cargo/bin/cargo" ]]; then
        log_info "Installing Rust toolchain via rustup..."
        curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path \
            || log_warning "rustup install failed"
    else
        log_info "Rust toolchain already installed"
    fi

    # Create uv virtual environment directory structure
    mkdir -p "${HOME}/.uv"
    mkdir -p "${HOME}/.cache/uv"
}

# Collect dotfiles from the current system
collect_dotfiles() {
    log_info "Collecting dotfiles from current system..."

    # List of files to collect
    local FILES_TO_COLLECT=(
        ".zshrc"
        ".zshenv"
        ".tmux.conf"
        ".p10k.zsh"
        ".gitconfig"
    )

    for file in "${FILES_TO_COLLECT[@]}"; do
        if [[ -f "${HOME}/${file}" ]]; then
            cp "${HOME}/${file}" "${DOTFILES_DIR}/"
            log_success "Copied ${file}"
        else
            log_warning "${file} not found in ${HOME}"
        fi
    done

    # Collect config directories, mirroring deletions so stale files do not
    # survive in the repo and get resurrected on the next restore.
    local dir_pairs=(
        "${HOME}/.config/nvim:${DOTFILES_DIR}/config/nvim"
        "${HOME}/.config/oh-my-posh:${DOTFILES_DIR}/config/oh-my-posh"
    )
    for pair in "${dir_pairs[@]}"; do
        local src="${pair%%:*}"
        local dst="${pair##*:}"
        if [[ -d "${src}" ]]; then
            mkdir -p "${dst}"
            if command -v rsync >/dev/null 2>&1; then
                rsync -a --delete \
                    --exclude='.git/' --exclude='lazy/' \
                    --exclude='*.log' --exclude='*.bak' --exclude='*.orig' \
                    "${src}/" "${dst}/"
            else
                cp -r "${src}/." "${dst}/"
                # Without rsync we cannot safely prune; just strip artifacts.
                find "${dst}" -type f \( -name '*.log' -o -name '*.bak' -o -name '*.orig' \) -delete 2>/dev/null || true
            fi
            log_success "Copied $(basename "${src}") configuration"
        else
            log_warning "${src} not found"
        fi
    done

    # Collect ~/.ssh/config only (never private keys)
    if [[ -f "${HOME}/.ssh/config" ]]; then
        mkdir -p "${DOTFILES_DIR}/config/ssh"
        cp "${HOME}/.ssh/config" "${DOTFILES_DIR}/config/ssh/config"
        chmod 600 "${DOTFILES_DIR}/config/ssh/config"
        log_success "Copied ssh config"
    else
        log_warning "~/.ssh/config not found"
    fi

    log_info "Dotfiles collection complete. Files stored in: ${DOTFILES_DIR}"
}

# Restore dotfiles to the system
restore_dotfiles() {
    log_info "Restoring dotfiles to system..."

    # List of files to restore
    local FILES_TO_RESTORE=(
        ".zshrc"
        ".zshenv"
        ".tmux.conf"
        ".p10k.zsh"
        ".gitconfig"
    )

    for file in "${FILES_TO_RESTORE[@]}"; do
        if [[ -f "${DOTFILES_DIR}/${file}" ]]; then
            # Backup existing file if it exists
            if [[ -f "${HOME}/${file}" ]]; then
                mv "${HOME}/${file}" "${HOME}/${file}${BACKUP_SUFFIX}"
                log_info "Backed up existing ${file} to ${file}${BACKUP_SUFFIX}"
            fi

            cp "${DOTFILES_DIR}/${file}" "${HOME}/${file}"
            log_success "Restored ${file}"
        else
            log_warning "${file} not found in dotfiles directory"
        fi
    done

    # Restore config directories: nvim, oh-my-posh
    local dir_pairs=(
        "${DOTFILES_DIR}/config/nvim:${HOME}/.config/nvim"
        "${DOTFILES_DIR}/config/oh-my-posh:${HOME}/.config/oh-my-posh"
    )
    for pair in "${dir_pairs[@]}"; do
        local src="${pair%%:*}"
        local dst="${pair##*:}"
        if [[ -d "${src}" ]]; then
            if [[ -d "${dst}" ]]; then
                mv "${dst}" "${dst}${BACKUP_SUFFIX}"
                log_info "Backed up existing $(basename "${dst}") config"
            fi
            mkdir -p "${dst}"
            cp -r "${src}/." "${dst}/"
            log_success "Restored $(basename "${dst}") configuration"
        else
            log_warning "$(basename "${src}") not found in dotfiles directory"
        fi
    done

    # Restore ssh config only if the repo has one; fix up permissions.
    if [[ -f "${DOTFILES_DIR}/config/ssh/config" ]]; then
        mkdir -p "${HOME}/.ssh"
        chmod 700 "${HOME}/.ssh"
        if [[ -f "${HOME}/.ssh/config" ]]; then
            mv "${HOME}/.ssh/config" "${HOME}/.ssh/config${BACKUP_SUFFIX}"
        fi
        cp "${DOTFILES_DIR}/config/ssh/config" "${HOME}/.ssh/config"
        chmod 600 "${HOME}/.ssh/config"
        log_success "Restored ssh config"
    fi

    log_info "Dotfiles restoration complete."
}

# Generate environment inventory
generate_inventory() {
    log_info "Generating environment inventory..."

    local INVENTORY_FILE="${DOTFILES_DIR}/package-inventory.md"
    {
        echo "# 📦 Current Environment Inventory"
        echo "_Generated on $(date) | $(uname -s)_"
        echo ""

        # ─── SYSTEM INFO ───
        echo "## 💻 System Information"
        echo "- **OS**: $(uname -s) $(uname -r) $(uname -m)"
        echo "- **Shell**: $SHELL"
        echo "- **Homebrew**: $(command -v brew && brew --version || echo "Not installed")"
        echo ""

        # ─── APT (Linux only) ───
        if [[ "${OS}" == "linux" && -x "$(command -v apt-mark)" ]]; then
            echo "## 🐧 APT (Manually Installed)"
            apt-mark showmanual 2>/dev/null | sort || echo "_None available_"
            echo ""
        fi

        # ─── HOMEBREW ───
        echo "## 🍺 Homebrew"
        if command -v brew >/dev/null 2>&1; then
            echo "### Formulae (explicitly installed)"
            brew leaves 2>/dev/null | sort || echo "_None_"
            echo -e "\n### Taps"
            brew tap 2>/dev/null | sort || echo "_None_"
        else
            echo "_Not available_"
        fi
        echo ""

        # ─── NPM/PNPM ───
        echo "## 📦 Package Managers"
        echo "### PNPM (Primary)"
        if command -v pnpm >/dev/null 2>&1; then
            echo "- **Version**: $(pnpm --version)"
            echo "- **Store directory**: $(pnpm config get store-dir)"
            echo ""
            echo "### Global Packages"
            pnpm list -g --depth=0 2>/dev/null | grep -v 'empty' || echo "_None_"
        else
            echo "_PNPM not found_"
        fi
        echo ""

        # ─── UV (Python) ───
        echo "## 🐍 Python (via uv)"
        if command -v uv >/dev/null 2>&1; then
            echo "- **Version**: $(uv --version)"
            echo ""
            echo "### Installed Tools"
            uv tool list 2>/dev/null || echo "_None_"
        else
            echo "_uv not found_"
        fi
        echo ""

        # ─── PIPX ───
        echo "## 🧰 Python (via pipx)"
        if command -v pipx >/dev/null 2>&1; then
            pipx list --short 2>/dev/null || pipx list 2>/dev/null || echo "_None_"
        else
            echo "_pipx not found_"
        fi
        echo ""

        # ─── NODE/NVM ───
        echo "## 🟢 Node.js (via NVM)"
        if command -v nvm >/dev/null 2>&1 || [[ -s "${HOME}/.nvm/nvm.sh" ]]; then
            echo "- **NVM directory**: ${NVM_DIR:-${HOME}/.nvm}"
            echo "- **Default Node**: $( [[ -s "${HOME}/.nvm/nvm.sh" ]] && bash -c 'source "$HOME/.nvm/nvm.sh" >/dev/null 2>&1; nvm version default' 2>/dev/null || echo "Not set" )"
            echo "- **Current Node**: $(node --version 2>/dev/null || echo "Not active")"
            echo ""
            echo "### Installed Node Versions"
            ls "${HOME}/.nvm/versions/node" 2>/dev/null || echo "_None_"
        else
            echo "_NVM not found_"
        fi
        echo ""

        # ─── SHELL & TOOLS ───
        echo "## 🐚 Shell & Enhancements"
        echo "- **Oh My Zsh**: $( [[ -d "${HOME}/.oh-my-zsh" ]] && echo "Installed" || echo "Not installed" )"
        echo "- **Powerlevel10k theme**: $( { [[ -n "${HOMEBREW_PREFIX:-}" && -d "${HOMEBREW_PREFIX}/share/powerlevel10k" ]] || [[ -d "${HOME}/.oh-my-zsh/custom/themes/powerlevel10k" ]]; } && echo "Installed" || echo "Not installed" )"
        echo "- **.p10k.zsh**: $( [[ -f "${HOME}/.p10k.zsh" ]] && echo "Present" || echo "Missing" )"
        echo "- **Zsh Autosuggestions**: $( { [[ -n "${HOMEBREW_PREFIX:-}" && -e "${HOMEBREW_PREFIX}/share/zsh-autosuggestions/zsh-autosuggestions.zsh" ]] || ls /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh >/dev/null 2>&1; } && echo "Installed" || echo "Not installed" )"
        echo "- **Zsh Syntax Highlighting**: $( { [[ -n "${HOMEBREW_PREFIX:-}" && -e "${HOMEBREW_PREFIX}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" ]] || ls /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh >/dev/null 2>&1; } && echo "Installed" || echo "Not installed" )"
        echo ""

        # ─── ESSENTIAL CLI TOOLS ───
        echo "## 🔧 Essential CLI Tools"
        local TOOLS_TO_CHECK=(
            "git:Git"
            "zsh:Z Shell"
            "tmux:Terminal Multiplexer"
            "nvim:Neovim"
            "bat:Better cat"
            "eza:Better ls"
            "fd:Better find"
            "fzf:Fuzzy finder"
            "rg:Better grep"
            "jq:JSON query"
            "yq:YAML query"
            "zoxide:Better cd"
            "tldr:Simplified man pages"
            "lazydocker:Docker UI"
            "lazygit:Git UI"
            "gh:GitHub CLI"
            "delta:Better diff"
            "uv:Python installer"
            "pnpm:Package manager"
            "node:Node.js"
            "go:Go language"
            "curl:URL transfer"
            "wget:Web download"
            "openssl:SSL toolkit"
            "gpg:Encryption"
        )

        for tool_pair in "${TOOLS_TO_CHECK[@]}"; do
            IFS=':' read -r tool name <<< "$tool_pair"
            if command -v "$tool" >/dev/null 2>&1; then
                echo "- [x] $name: $(command -v "$tool")"
            else
                echo "- [ ] $name: Not found"
            fi
        done
        echo ""

        # ─── DIRECTORIES & PATHS ───
        echo "## 📁 Important Directories"
        echo "- **Dotfiles repo**: $REPO_ROOT"
        echo "- **Dotfiles storage**: $DOTFILES_DIR"
        echo "- **Local bin**: $HOME/.local/bin"
        echo "- **PNPM store**: $(pnpm config get store-dir 2>/dev/null || echo "Not configured")"
        echo "- **uv cache**: $HOME/.cache/uv"
        echo ""

    } > "$INVENTORY_FILE"

    log_success "Environment inventory saved to: $INVENTORY_FILE"
}

# Main setup function
main() {
    local MODE="${1:-help}"

    case "$MODE" in
        install)
            verify_repo
            detect_os
            check_privileges
            setup_directories
            install_system_dependencies
            install_dev_tools
            # Deploy every dotfile from the repo (shell rc, tmux, p10k, git,
            # nvim, oh-my-posh, ssh). This replaces the old behavior where a
            # generated shell template overwrote the real .zshrc.
            restore_dotfiles
            # NOTE: install intentionally does not run collect_dotfiles. Collecting
            # during install would overwrite the repo with whatever the current
            # machine has.
            generate_inventory
            log_success "Environment installation complete!"
            log_info "Please restart your terminal or run: source ~/.zshrc (or your shell config)"
            ;;
        restore)
            verify_repo
            detect_os
            setup_directories
            restore_dotfiles
            log_success "Dotfiles restoration complete!"
            ;;
        collect)
            verify_repo
            detect_os
            setup_directories
            collect_dotfiles
            log_success "Dotfiles collection complete!"
            ;;
        inventory)
            verify_repo
            detect_os
            setup_directories
            generate_inventory
            log_success "Inventory generation complete!"
            ;;
        help|*)
            echo "Usage: $0 [command]"
            echo ""
            echo "Commands:"
            echo "  install   - Full environment installation (installs tools + deploys dotfiles)"
            echo "  restore   - Restore dotfiles from repository"
            echo "  collect   - Collect current dotfiles to repository"
            echo "  inventory - Generate environment inventory"
            echo "  help      - Show this help message"
            echo ""
            echo "Examples:"
            echo "  $0 install     # Complete setup"
            echo "  $0 restore     # Just restore dotfiles"
            echo "  $0 collect     # Save current dotfiles"
            echo ""
            exit 0
            ;;
    esac
}

# Run main function with all arguments
main "$@"
