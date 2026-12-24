# Sourced by zsh for every shell (login and non-login).
# Keep this minimal: it runs before .zshrc.

# Rust toolchain (installed by rustup at ~/.cargo). Guarded so a machine
# without rustup does not error on every shell.
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
