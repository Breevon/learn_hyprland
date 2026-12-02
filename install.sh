#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTFILES_DIR="${1:-$SCRIPT_DIR/learn_hyprland}"
BACKUP_DIR="$HOME/.dotfiles_backup_$(date +%Y%m%d_%H%M%S)"
USE_SYMLINKS=false
SKIP_DEPS=false

for arg in "$@"; do
  case "$arg" in
    --link|--symlink)
      USE_SYMLINKS=true
      ;;
    --no-deps|--skip-deps)
      SKIP_DEPS=true
      ;;
    --help|-h)
      echo "Usage: $0 [path/to/learn_hyprland] [--link] [--no-deps]"
      echo "  --link     Symlink files instead of copying them"
      echo "  --no-deps  Skip installing system packages/dependencies"
      exit 0
      ;;
  esac
done

install_nerd_font_fallback() {
  local font_dir="$HOME/.local/share/fonts/JetBrainsMonoNerd"
  if fc-list 2>/dev/null | grep -qi "JetBrainsMono Nerd Font"; then
    return
  fi

  echo "Installing JetBrainsMono Nerd Font to $font_dir..."
  mkdir -p "$font_dir"
  local tmp_zip
  tmp_zip="$(mktemp /tmp/JetBrainsMono.XXXXXX.zip)"
  curl -fLo "$tmp_zip" "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip"
  unzip -qo "$tmp_zip" -d "$font_dir"
  rm -f "$tmp_zip"
  fc-cache -fv >/dev/null 2>&1 || true
}

install_dependencies() {
  if [[ "$SKIP_DEPS" == true ]]; then
    echo "Skipping package installation (--no-deps)."
    return
  fi

  echo "Installing dependencies..."

  if command -v pacman >/dev/null 2>&1; then
    local arch_pkgs=(
      hyprland
      awww
      kitty
      rofi
      swaync
      waybar
      thunar
      ttf-jetbrains-mono-nerd
      zsh
      curl
      git
      unzip
    )

    local aur_helper=""
    if command -v paru >/dev/null 2>&1; then
      aur_helper="paru"
    elif command -v yay >/dev/null 2>&1; then
      aur_helper="yay"
    fi

    sudo pacman -Syu --needed "${arch_pkgs[@]}"
    if [[ -n "$aur_helper" ]]; then
      "$aur_helper" -S --needed --noconfirm swww 2>/dev/null || true
    fi
  elif command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update
    sudo apt-get install -y hyprland kitty rofi swaync waybar thunar zsh curl git unzip fontconfig
    install_nerd_font_fallback
  elif command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y hyprland kitty rofi swaync waybar thunar zsh curl git unzip fontconfig
    install_nerd_font_fallback
  else
    echo "Warning: Could not detect a supported package manager (pacman/apt/dnf). Please install dependencies manually." >&2
  fi
}

if [[ ! -d "$DOTFILES_DIR" ]]; then
  echo "Error: Dotfiles directory not found at '$DOTFILES_DIR'." >&2
  echo "Extract learn_hyprland.zip first or pass the path to learn_hyprland." >&2
  exit 1
fi

install_dependencies

echo "Installing dotfiles from: $DOTFILES_DIR"
echo "Backups will be saved to: $BACKUP_DIR"

mkdir -p "$BACKUP_DIR" "$HOME/.config" "$HOME/.local/bin"

backup_and_install() {
  local src="$1"
  local dest="$2"

  if [[ -e "$dest" || -L "$dest" ]]; then
    local rel="${dest#"$HOME"/}"
    mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
    mv "$dest" "$BACKUP_DIR/$rel"
    echo "  Backed up: ~/$rel"
  fi

  mkdir -p "$(dirname "$dest")"
  if [[ "$USE_SYMLINKS" == true ]]; then
    ln -s "$src" "$dest"
    echo "  Linked:    ~/${dest#"$HOME"/} -> $src"
  else
    cp -r "$src" "$dest"
    echo "  Copied:    ~/${dest#"$HOME"/}"
  fi
}

# 1. Install .config directories (hypr, kitty, rofi, swaync, waybar)
if [[ -d "$DOTFILES_DIR/.config" ]]; then
  for item in "$DOTFILES_DIR/.config"/*; do
    [[ -e "$item" ]] || continue
    name="$(basename "$item")"
    backup_and_install "$item" "$HOME/.config/$name"
  done
fi

# 2. Install .local/bin scripts (e.g., walset)
if [[ -d "$DOTFILES_DIR/.local/bin" ]]; then
  for bin_file in "$DOTFILES_DIR/.local/bin"/*; do
    [[ -e "$bin_file" ]] || continue
    chmod +x "$bin_file"
    name="$(basename "$bin_file")"
    backup_and_install "$bin_file" "$HOME/.local/bin/$name"
  done
fi

# 3. Install top-level dotfiles (such as .zshrc), ignoring .git
for dotfile in "$DOTFILES_DIR"/.*; do
  name="$(basename "$dotfile")"
  case "$name" in
    .|..|.git|.gitignore|.gitmodules)
      continue
      ;;
  esac
  [[ -e "$dotfile" ]] || continue
  backup_and_install "$dotfile" "$HOME/$name"
done

# 4. Make executable helper scripts inside .config
find "$HOME/.config/rofi" "$HOME/.config/waybar/scripts" -type f -name "*.sh" 2>/dev/null | while read -r sh_script; do
  chmod +x "$sh_script"
done

if [[ -z "$(ls -A "$BACKUP_DIR")" ]]; then
  rmdir "$BACKUP_DIR"
fi

echo "Done! You may want to reload your shell or restart Hyprland/Waybar/SwayNC."