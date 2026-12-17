#!/bin/bash
set -euo pipefail

# Install Packages (Pacman)
sudo pacman -S --needed \
hyprland \
awww \
kitty \
rofi \
swaync \
waybar \
thunar \
ttf-jetbrains-mono-nerd \
zsh \
curl \
git \
unzip \
zip \
stow \
networkmanager \
brightnessctl \
blueman \
bluez

# Install Packages (Paru)
sudo pacman -S --needed base-devel git
git clone https://aur.archlinux.org/paru.git
cd paru
makepkg -si

paru -S --needed \
nm-sidebar \
vscodium-bin

# Enable Services
sudo systemctl enable --now NetworkManager
sudo systemctl enable --now bluetooth

# Install ohmyzsh
sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

# Install Powerlevel10k
git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"

# Delete Folder which exists
rm -rf ~/.config/hypr
rm -rf ~/.config/kitty
rm -rf ~/.config/rofi
rm -rf ~/.config/swaync
rm -rf ~/.config/waybar
rm -rf ~/.config/VSCodium
rm -f ~/.zshrc

# Preview Stow changes
stow --simulate .

# Apply Stow changes
stow .