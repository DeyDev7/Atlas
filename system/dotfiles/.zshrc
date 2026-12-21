# =============================================================================
# 1. ENVIRONMENT & PATH (Must be at the very top)
# =============================================================================

# Enable PATH array dedup before anything modifies it
typeset -U path

# CRITICAL: Restore system PATH first before anything else
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:$PATH"

# .local/bin added via path array
path=("$HOME/.local/bin" $path)

# Browser-Use (must be a `path=` assignment so typeset -U de-dups it and
# it does not re-add ~/.local/bin ahead of Homebrew later in the file)
path=("$HOME/.browser-use-env/bin" $path)

# Homebrew Setup (Sets PATH and HOMEBREW_PREFIX)
if [ -x "/home/linuxbrew/.linuxbrew/bin/brew" ]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
fi

# Bootdev CLI Setup - CORRECT PATH
path=("$HOME/.local/opt/go-bin-v1.25.5/bin" $path)
if command -v bootdev &> /dev/null; then
  eval "$(bootdev completion zsh)" 2>/dev/null || true
fi

# NVM Setup.  NOTE: nvm.sh prepends $NVM_DIR/versions/node/<active>/bin itself,
# so the `path=` line below is the tie-breaker that keeps ~/.local/bin first.
# Without it, the stale claude/npm/node copies in the nvm tree would win.
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"
path=("$HOME/.local/bin" $path)

# Editor
export EDITOR=nvim
export VISUAL=nvim

# Terminal settings
export TERM=xterm-256color

# =============================================================================
# 2. PROMPT & PLUGIN INITIALIZATION (Before compinit, after PATH)
# =============================================================================

# Powerlevel10k Instant Prompt - MUST stay near the top of the file
typeset -g POWERLEVEL10K_INSTANT_PROMPT=quiet
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Zoxide Initialization
if command -v zoxide &> /dev/null; then
  eval "$(zoxide init zsh)" 2>/dev/null || true
fi

# FZF Initialization
if command -v fzf &> /dev/null; then
  eval "$(fzf --zsh)" 2>/dev/null || true
fi

# Prompt theme + autosuggestions from Homebrew.
# NOTE: zsh-syntax-highlighting is NOT here — it MUST load last, see section 6.
if [[ -n "$HOMEBREW_PREFIX" ]]; then
  source ${HOMEBREW_PREFIX}/share/powerlevel10k/powerlevel10k.zsh-theme 2>/dev/null
  source ${HOMEBREW_PREFIX}/share/zsh-autosuggestions/zsh-autosuggestions.zsh 2>/dev/null
fi

# Load Powerlevel10k config
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

# =============================================================================
# 3. ALIASES & FUNCTIONS (After tools are initialized)
# =============================================================================

# Safer CD alias
if typeset -f z > /dev/null; then
  alias cd='z'
fi

alias brew-up="brew update && brew upgrade"
alias apt-up="sudo apt update && sudo apt full-upgrade -y"
alias c='cd'
# alias docker='lazydocker'
alias ls='eza --icons'
alias cat='bat'
alias help='tldr'
alias vim=nvim
alias v=nvim

# free-claude-code: enter the project venv from repo/free-claude-code.
# The venv lives at repo/free-claude-code/.venv (create with `uv sync` there);
# the guard keeps `fcc` from failing in a shell when that venv is absent.
alias fcc='if [ -f ~/repo/free-claude-code/.venv/bin/activate ]; then source ~/repo/free-claude-code/.venv/bin/activate; else echo "fcc: ~/repo/free-claude-code/.venv missing - run: cd ~/repo/free-claude-code && uv sync" >&2; fi'

# FZF with bat preview
alias p='fzf --preview "bat --color=always --style=numbers --line-range=:500 {}"'

# Zed IDE Function
zed() {
    if [ $# -eq 0 ]; then
        zed.exe .
    else
        local args=()
        for arg in "$@"; do
            if [[ -e "$arg" ]]; then
                args+=("$(wslpath -w "$arg")")
            else
                args+=("$arg")
            fi
        done
        zed.exe "${args[@]}"
    fi
}

# Fix prompt redraw on terminal resize (works with p10k)
function _p10k_resize_handler() {
  zle && zle reset-prompt
}
autoload -Uz add-zsh-hook
add-zsh-hook precmd _p10k_resize_handler

# =============================================================================
# 4. COMPLETION (Must be at the very end)
# =============================================================================

# Fix broken Docker completion symlink (one-time cleanup)
if [[ -L /usr/share/zsh/vendor-completions/_docker ]] && [[ ! -e /usr/share/zsh/vendor-completions/_docker ]]; then
  rm -f /usr/share/zsh/vendor-completions/_docker 2>/dev/null
fi

# Run compinit safely
autoload -Uz compinit
compinit -C 2>/dev/null

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/home/daimo/google-cloud-sdk/path.zsh.inc' ]; then . '/home/daimo/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/home/daimo/google-cloud-sdk/completion.zsh.inc' ]; then . '/home/daimo/google-cloud-sdk/completion.zsh.inc'; fi

# Browser-Use PATH entry lives in section 1 so typeset -U de-dups it.

# pnpm
export PNPM_HOME="/home/daimo/.local/share/pnpm"
case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) export PATH="$PNPM_HOME/bin:$PATH" ;;
esac
# pnpm end

# =============================================================================
# 5. SAFETY NET: deduplicate PATH after all modifications
# =============================================================================
path=($path)

# =============================================================================
# 6. SYNTAX HIGHLIGHTING — MUST be sourced LAST
# =============================================================================
if [[ -n "$HOMEBREW_PREFIX" ]]; then
  source ${HOMEBREW_PREFIX}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh 2>/dev/null
fi

# NOTE: The Antigravity CLI installer appended a bare
#   export PATH="/home/daimo/.local/bin:$PATH"
# here. That bypassed `typeset -U path` (it does not re-dedup), so ~/.local/bin
# reappeared ahead of Homebrew and shadowed brew's node/npm/npx/uv/uvx/python3.14/
# claude with stale copies. Removed 2026-11-25. ~/.local/bin is already first at
# line 12, so nothing was lost. Keep this file using `path=(...)`, never `export PATH`.
