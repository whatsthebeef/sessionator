#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"

# Install dependencies
install_pkg() {
  local cmd="$1" pkg="${2:-$1}"
  if command -v "$cmd" >/dev/null 2>&1; then return 0; fi
  echo "Installing $pkg..."
  if command -v apt-get >/dev/null 2>&1; then
    sudo apt-get install -y "$pkg"
  elif command -v yum >/dev/null 2>&1; then
    sudo yum install -y "$pkg"
  elif command -v pacman >/dev/null 2>&1; then
    sudo pacman -S --noconfirm "$pkg"
  else
    echo "WARNING: $cmd not found and no known package manager to install it"
  fi
}

install_pkg tmux
install_pkg nvim neovim
install_pkg vifm

# Symlinks
mkdir -p ~/.config
ln -sf "$REPO_DIR/.tmux.conf" ~/.tmux.conf
ln -sf "$REPO_DIR/.bash_profile" ~/.bash_profile
ln -sfn "$REPO_DIR/scripts" ~/.config/scripts
ln -sfn "$REPO_DIR/nvim" ~/.config/nvim
ln -sf "$REPO_DIR/.gitconfig" ~/.gitconfig
ln -sf "$REPO_DIR/.vifmrc" ~/.vifmrc

# Hammerspoon (macOS only)
if [[ "$(uname)" == "Darwin" ]]; then
  mkdir -p ~/.hammerspoon
  ln -sf "$REPO_DIR/hammerspoon/init.lua" ~/.hammerspoon/init.lua
fi

# sstor on PATH
mkdir -p ~/bin
ln -sf "$REPO_DIR/scripts/sstor" ~/bin/sstor
for rc in ~/.bash_profile ~/.bashrc; do
  if [[ -f "$rc" ]] && ! grep -q '$HOME/bin' "$rc" 2>/dev/null; then
    echo 'export PATH="$HOME/bin:$PATH"' >> "$rc"
  fi
done
