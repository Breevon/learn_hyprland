#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# Hyprland Dotfiles Installer
# Installs packages, Oh My Zsh + Powerlevel10k, backs up existing configs,
# and deploys dotfiles from this repository to $HOME.
# ==============================================================================

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles_backup_$(date +%Y%m%d_%H%M%S)"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

info()    { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[OK]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERR]${NC} $1"; exit 1; }

# 1. Pre-flight checks
if [[ $EUID -eq 0 ]]; then
    error "Do not run this script as root. Run as your regular user (sudo will be prompted when needed)."
fi

# 2. Package installation (Arch Linux / pacman + AUR helper)
install_packages() {
    if ! command -v pacman &>/dev/null; then
        warn "pacman not found. Skipping automatic package installation."
        warn "Please manually install: hyprland kitty rofi-wayland waybar swaync thunar zsh"
        warn "  pipewire wireplumber brightnessctl playerctl pavucontrol nm-connection-editor"
        warn "  blueman nwg-look papirus-icon-theme ttf-jetbrains-mono-nerd awww"
        return
    fi

    info "Installing official repository packages via pacman..."
    local PACMAN_PKGS=(
        hyprland
        kitty
        rofi-wayland
        waybar
        swaync
        thunar
        zsh
        git
        curl
        wireplumber
        brightnessctl
        playerctl
        pavucontrol
        network-manager-applet
        blueman
        nwg-look
        papirus-icon-theme
        ttf-jetbrains-mono-nerd
        alsa-utils
        libnotify
    )

    sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"
    success "Official packages installed."

    # Check for AUR helper for awww (wallpaper daemon)
    local AUR_HELPER=""
    if command -v yay &>/dev/null; then
        AUR_HELPER="yay"
    elif command -v paru &>/dev/null; then
        AUR_HELPER="paru"
    fi

    if [[ -n "$AUR_HELPER" ]]; then
        info "Installing AUR packages (awww) via $AUR_HELPER..."
        "$AUR_HELPER" -S --needed --noconfirm awww || warn "Failed to install awww via $AUR_HELPER. Install it manually if needed."
    else
        warn "No AUR helper (yay/paru) found. Please install 'awww' manually from the AUR for wallpaper support."
    fi
}

# 3. Install Oh My Zsh and Powerlevel10k
setup_zsh() {
    if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
        info "Installing Oh My Zsh..."
        RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
        success "Oh My Zsh installed."
    else
        info "Oh My Zsh already installed."
    fi

    local P10K_DIR="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"
    if [[ ! -d "$P10K_DIR" ]]; then
        info "Installing Powerlevel10k theme..."
        git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$P10K_DIR"
        success "Powerlevel10k installed."
    else
        info "Powerlevel10k already installed."
    fi

    if [[ "$SHELL" != */zsh ]] && command -v zsh &>/dev/null; then
        info "Changing default shell to zsh..."
        chsh -s "$(which zsh)" || warn "Could not change shell automatically. Run: chsh -s $(which zsh)"
    fi
}

# 4. Backup & deploy dotfiles
backup_and_copy() {
    local src="$1"
    local dest="$2"

    if [[ -e "$dest" || -L "$dest" ]]; then
        mkdir -p "$BACKUP_DIR/$(dirname "${dest#$HOME/}")"
        mv "$dest" "$BACKUP_DIR/${dest#$HOME/}"
        warn "Backed up existing $dest -> $BACKUP_DIR/${dest#$HOME/}"
    fi

    mkdir -p "$(dirname "$dest")"
    cp -r "$src" "$dest"
}

deploy_dotfiles() {
    info "Deploying configuration files..."

    # .config directories
    local CONFIG_DIRS=(hypr kitty rofi swaync waybar)
    for dir in "${CONFIG_DIRS[@]}"; do
        if [[ -d "$DOTFILES_DIR/.config/$dir" ]]; then
            backup_and_copy "$DOTFILES_DIR/.config/$dir" "$HOME/.config/$dir"
            success "Installed ~/.config/$dir"
        else
            warn "Missing $DOTFILES_DIR/.config/$dir — skipping."
        fi
    done

    # ~/.local/bin scripts
    if [[ -d "$DOTFILES_DIR/.local/bin" ]]; then
        mkdir -p "$HOME/.local/bin"
        for script in "$DOTFILES_DIR/.local/bin/"*; do
            [[ -e "$script" ]] || continue
            local name
            name="$(basename "$script")"
            backup_and_copy "$script" "$HOME/.local/bin/$name"
            chmod +x "$HOME/.local/bin/$name"
            success "Installed ~/.local/bin/$name"
        done
    fi

    # .zshrc
    if [[ -f "$DOTFILES_DIR/.zshrc" ]]; then
        backup_and_copy "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
        success "Installed ~/.zshrc"
    fi

    # Ensure all shell scripts in ~/.config are executable
    info "Setting executable permissions on helper scripts..."
    find "$HOME/.config/rofi" "$HOME/.config/waybar" -type f -name "*.sh" -exec chmod +x {} + 2>/dev/null || true
    success "Script permissions updated."
}

# ==============================================================================
# Main Execution
# ==============================================================================
echo -e "${BLUE}=========================================${NC}"
echo -e "${BLUE}   Hyprland Dotfiles Setup & Installer   ${NC}"
echo -e "${BLUE}=========================================${NC}"

read -rp "Install required packages (Arch/pacman)? [Y/n]: " INSTALL_PKGS
if [[ "${INSTALL_PKGS:-Y}" =~ ^[Yy]$ ]]; then
    install_packages
fi

read -rp "Setup Oh My Zsh & Powerlevel10k? [Y/n]: " SETUP_ZSH
if [[ "${SETUP_ZSH:-Y}" =~ ^[Yy]$ ]]; then
    setup_zsh
fi

deploy_dotfiles

echo ""
success "Installation complete!"
if [[ -d "$BACKUP_DIR" ]]; then
    info "Previous configs were backed up to: $BACKUP_DIR"
fi
info "Log out and select Hyprland from your display manager (or run 'Hyprland' in TTY) to start."
