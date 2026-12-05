#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
PLATFORM="$(uname)"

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
  elif command -v brew >/dev/null 2>&1; then
    brew install "$pkg"
  else
    echo "WARNING: $cmd not found and no known package manager to install it"
  fi
}

# ── Cross-platform ──────────────────────────────────────────

install_pkg tmux
install_pkg nvim neovim
install_pkg vifm

mkdir -p ~/.config ~/bin

ln -sf "$REPO_DIR/.tmux.conf" ~/.tmux.conf
ln -sf "$REPO_DIR/.bash_profile" ~/.bash_profile
ln -sfn "$REPO_DIR/scripts" ~/.config/scripts
ln -sfn "$REPO_DIR/nvim" ~/.config/nvim
ln -sf "$REPO_DIR/.gitconfig" ~/.gitconfig
ln -sf "$REPO_DIR/.vifmrc" ~/.vifmrc
ln -sf "$REPO_DIR/scripts/sstor" ~/bin/sstor

for rc in ~/.bash_profile ~/.bashrc; do
  if [[ -f "$rc" ]] && ! grep -q '$HOME/bin' "$rc" 2>/dev/null; then
    echo 'export PATH="$HOME/bin:$PATH"' >> "$rc"
  fi
done

# Claude Code user settings (merge base config into existing)
mkdir -p ~/.claude
python3 -c "
import json, os
base = json.load(open('$REPO_DIR/claude/settings.json'))
target = os.path.expanduser('~/.claude/settings.json')
existing = {}
if os.path.exists(target):
    existing = json.load(open(target))
for k, v in base.items():
    if k not in existing:
        existing[k] = v
    elif isinstance(v, dict) and isinstance(existing[k], dict):
        for sk, sv in v.items():
            if sk not in existing[k]:
                existing[k][sk] = sv
json.dump(existing, open(target, 'w'), indent=2)
print('Claude settings merged')
"

# ── macOS only ──────────────────────────────────────────────

if [[ "$PLATFORM" == "Darwin" ]]; then
  mkdir -p ~/.hammerspoon
  ln -sf "$REPO_DIR/hammerspoon/init.lua" ~/.hammerspoon/init.lua
fi

# ── Linux only ──────────────────────────────────────────────

if [[ "$PLATFORM" == "Linux" ]]; then
  true  # nothing yet; add linux-specific setup here
fi

echo "sessionator installed ($PLATFORM)"
