#!/bin/bash
# Arch Linux only. Anything that ships with base / archinstall is left out.
set -euo pipefail

if ! command -v pacman >/dev/null; then
  echo "This script only supports Arch Linux" >&2
  exit 1
fi

PACKAGES=(
  # Essentials
  base-devel cmake git tmux ufw kitty
  # CLI tools
  fzf ripgrep bat eza fastfetch yazi unzip
  # Neovim (LazyVim)
  neovim fd tree-sitter-cli
  # Languages (MyShellEnv calls go on startup)
  go
  # Shell
  zsh zsh-autosuggestions zsh-syntax-highlighting
  # Docker
  docker docker-buildx docker-compose
  # Fonts
  ttf-jetbrains-mono-nerd ttf-firacode-nerd noto-fonts-emoji
  # Wayland
  wl-clipboard wdisplays xwayland-satellite brightnessctl pavucontrol polkit-gnome
)

AUR_PACKAGES=(
  wlogout clipse
)

# --needed skips whatever is already installed and up to date
sudo pacman -Syu --needed --noconfirm "${PACKAGES[@]}"

# yay (AUR helper)
if ! command -v yay >/dev/null; then
  build_dir="$(mktemp -d)"
  git clone https://aur.archlinux.org/yay-bin.git "$build_dir/yay-bin"
  (cd "$build_dir/yay-bin" && makepkg -si --noconfirm)
  rm -rf "$build_dir"
fi
yay -S --needed --noconfirm "${AUR_PACKAGES[@]}"

mkdir -p "$HOME/.config/nvim"

# Run docker without sudo (takes effect after logging back in)
sudo usermod -aG docker "$USER"

# Default shell
if [[ "$(getent passwd "$USER" | cut -d: -f7)" != */zsh ]]; then
  chsh -s /bin/zsh
fi

# MyShellEnv
if [[ ! -d "$HOME/.MyShellEnv" ]]; then
  git clone https://github.com/helauren42/.MyShellEnv "$HOME/.MyShellEnv"
fi
line="source $HOME/.MyShellEnv/update.sh"
for rc in "$HOME/.bashrc" "$HOME/.zshrc"; do
  grep -qxF "$line" "$rc" 2>/dev/null || echo "$line" >>"$rc"
done

# zsh plugins (syntax highlighting has to be sourced last)
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  line="source /usr/share/zsh/plugins/$plugin/$plugin.zsh"
  grep -qxF "$line" "$HOME/.zshrc" || echo "$line" >>"$HOME/.zshrc"
done

echo "Log out and back in for the docker group and zsh to take effect."
