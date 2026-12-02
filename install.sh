#!/bin/bash
set -euo pipefail

# Install Packages
sudo pacman -S --needed hyprland awww kitty rofi swaync waybar thunar ttf-jetbrains-mono-nerd zsh curl git unzip zip stow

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
rm -f ~/.zshrc

# Stow Ignore
cat > .stow-local-ignore <<'EOF'
^\.git$
^\.gitattributes$
^install\.sh$
^README\.md$
EOF

# Preview Stow changes
stow --simulate .

# Apply Stow changes
stow .