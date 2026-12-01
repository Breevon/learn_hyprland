#!/bin/bash
set -euo pipefail

DOTFILES_DIR="$HOME/learn_hyprland"

# Logging
info()    { echo "[INFO] $1"; }
success() { echo "[OK] $1"; }
warn()    { echo "[WARN] $1"; }
error()   { echo "[ERR] $1" >&2; exit 1; }

# Pre-flight
[[ $EUID -ne 0 ]] || error "Do not run as root. Run as your regular user."

# Install packages
install_packages() {
    if ! command -v pacman &>/dev/null; then
        warn "pacman not found. Install dependencies manually:"
        warn "hyprland kitty rofi-wayland waybar swaync thunar zsh"
        warn "wireplumber brightnessctl playerctl pavucontrol"
        warn "network-manager-applet blueman nwg-look papirus-icon-theme"
        warn "ttf-jetbrains-mono-nerd alsa-utils libnotify awww"
        return
    fi

    local packages=(
        hyprland kitty rofi-wayland waybar swaync thunar zsh
        git curl wireplumber brightnessctl playerctl pavucontrol
        network-manager-applet blueman nwg-look papirus-icon-theme
        ttf-jetbrains-mono-nerd alsa-utils libnotify
    )

    info "Installing packages..."
    sudo pacman -S --needed --noconfirm "${packages[@]}"
    success "Official packages installed."

    local aur_helper
    aur_helper=$(command -v yay || command -v paru || true)

    if [[ -n "$aur_helper" ]]; then
        info "Installing awww via ${aur_helper##*/}..."
        "$aur_helper" -S --needed --noconfirm awww ||
            warn "Could not install awww. Install it manually."
    else
        warn "No AUR helper found. Install awww manually."
    fi
}

# Setup Zsh
setup_zsh() {
    local zsh_dir="$HOME/.oh-my-zsh"
    local p10k_dir="${ZSH_CUSTOM:-$zsh_dir/custom}/themes/powerlevel10k"

    if [[ ! -d "$zsh_dir" ]]; then
        info "Installing Oh My Zsh..."
        RUNZSH=no CHSH=no sh -c \
            "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
        success "Oh My Zsh installed."
    else
        info "Oh My Zsh already installed."
    fi

    if [[ ! -d "$p10k_dir" ]]; then
        info "Installing Powerlevel10k..."
        git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$p10k_dir"
        success "Powerlevel10k installed."
    else
        info "Powerlevel10k already installed."
    fi

    if [[ "$SHELL" != */zsh ]] && command -v zsh &>/dev/null; then
        info "Changing default shell..."
        chsh -s "$(command -v zsh)" ||
            warn "Change your shell manually with: chsh -s $(command -v zsh)"
    fi
}

# Deploy dotfiles
copy_file() {
    local src="$1"
    local dest="$2"

    mkdir -p "$(dirname "$dest")"
    cp -rf "$src" "$dest"
}

deploy_dotfiles() {
    info "Deploying dotfiles..."

    local config_dirs=(hypr kitty rofi swaync waybar)

    for dir in "${config_dirs[@]}"; do
        local src="$DOTFILES_DIR/.config/$dir"

        if [[ -d "$src" ]]; then
            copy_file "$src" "$HOME/.config/$dir"
            success "Installed ~/.config/$dir"
        else
            warn "Missing $src — skipping."
        fi
    done

    # Local scripts
    local bin_dir="$DOTFILES_DIR/.local/bin"

    if [[ -d "$bin_dir" ]]; then
        for script in "$bin_dir"/*; do
            [[ -e "$script" ]] || continue

            local name="${script##*/}"
            copy_file "$script" "$HOME/.local/bin/$name"
            chmod +x "$HOME/.local/bin/$name"
            success "Installed ~/.local/bin/$name"
        done
    fi

    # Zsh configuration
    if [[ -f "$DOTFILES_DIR/.zshrc" ]]; then
        copy_file "$DOTFILES_DIR/.zshrc" "$HOME/.zshrc"
        success "Installed ~/.zshrc"
    fi

    # Helper script permissions
    for dir in rofi waybar; do
        local path="$HOME/.config/$dir"
        [[ -d "$path" ]] &&
            find "$path" -type f -name "*.sh" -exec chmod +x {} +
    done

    success "Script permissions updated."
}

# Main
echo "========================================="
echo "   Hyprland Dotfiles Setup & Installer"
echo "========================================="

read -rp "Install packages (Arch Linux)? [Y/n]: " answer
[[ "${answer:-Y}" =~ ^[Yy]$ ]] && install_packages

read -rp "Setup Oh My Zsh & Powerlevel10k? [Y/n]: " answer
[[ "${answer:-Y}" =~ ^[Yy]$ ]] && setup_zsh

deploy_dotfiles

echo
success "Installation complete!"
info "Log out and select Hyprland in your display manager, or launch it from a TTY."