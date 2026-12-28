#!/usr/bin/env bash

# Dotfiles Installation Script
# Automated setup for personal development environment on Arch Linux

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

print_header() {
    echo
    echo "================================================"
    echo "$1"
    echo "================================================"
    echo
}

# Check if running on Arch Linux
check_arch() {
    if [ ! -f /etc/arch-release ]; then
        print_warning "This script is designed for Arch Linux. Proceeding anyway..."
        read -p "Continue? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    fi
}

# Check for required tools
check_dependencies() {
    print_header "Checking Dependencies"
    
    local deps=("git" "stow" "curl")
    local missing_deps=()
    
    for dep in "${deps[@]}"; do
        if ! command -v "$dep" &> /dev/null; then
            missing_deps+=("$dep")
            print_error "$dep is not installed"
        else
            print_success "$dep is available"
        fi
    done
    
    if [ ${#missing_deps[@]} -ne 0 ]; then
        print_error "Missing dependencies: ${missing_deps[*]}"
        echo "Install them with: sudo pacman -S ${missing_deps[*]}"
        exit 1
    fi
}

# Install AUR helper if not present
install_aur_helper() {
    if command -v yay &> /dev/null; then
        print_success "yay AUR helper is available"
        return 0
    elif command -v paru &> /dev/null; then
        print_success "paru AUR helper is available"
        return 0
    fi
    
    print_info "Installing yay AUR helper..."
    
    if [ ! -d "/tmp/yay" ]; then
        git clone https://aur.archlinux.org/yay.git /tmp/yay
    fi
    
    cd /tmp/yay
    makepkg -si --noconfirm
    cd - > /dev/null
    
    print_success "yay AUR helper installed"
}

# Install essential packages
install_packages() {
    print_header "Installing Essential Packages"
    
    # Core system packages
    local system_packages=(
        "base-devel" "git" "curl" "wget" "unzip" "zip"
        "neovim" "tmux" "zsh" "fzf" "zoxide"
        "fd" "ripgrep" "bat" "eza"
        "nodejs" "npm" "python" "python-pip" "jq"
        # terminals
        "alacritty" "kitty" "wezterm"
        # waybar + module deps (12h clock, weather via wttr.in, updates via checkupdates)
        "waybar" "pacman-contrib" "ttf-jetbrains-mono-nerd"
        # launcher + input method
        "rofi" "fcitx5" "fcitx5-configtool"
        "wl-clipboard" "cliphist" "polkit-gnome" "easyeffects"
        "gnome-keyring" "geoclue" "kdeconnect" "bibata-cursor-theme"
    )
    
    # Desktop environment packages (conditional)
    local desktop_packages=()
    if [ "$XDG_CURRENT_DESKTOP" = "KDE" ]; then
        desktop_packages+=("kde-applications" "konsole" "spectacle" "dolphin")
    fi
    
    print_info "Installing system packages..."
    sudo pacman -S --needed --noconfirm "${system_packages[@]}"
    
    if [ ${#desktop_packages[@]} -ne 0 ]; then
        print_info "Installing desktop packages..."
        sudo pacman -S --needed --noconfirm "${desktop_packages[@]}"
    fi
    
    # AUR packages
    local aur_packages=(
        "visual-studio-code-bin"
        "zinit-git"
        "ghostty"
        "ags"
    )
    
    # Add KDE-specific AUR packages
    if [ "$XDG_CURRENT_DESKTOP" = "KDE" ]; then
        aur_packages+=("kwin-scripts-krohnkite-git")
    fi
    
    print_info "Installing AUR packages..."
    if command -v yay &> /dev/null; then
        yay -S --needed --noconfirm "${aur_packages[@]}"
    elif command -v paru &> /dev/null; then
        paru -S --needed --noconfirm "${aur_packages[@]}"
    else
        print_warning "No AUR helper (yay/paru) found. Skipping AUR packages: ${aur_packages[*]}"
    fi
    
    print_success "Packages installed successfully"
}

# Apply dotfiles configuration
apply_dotfiles() {
    print_header "Applying Dotfiles Configuration"
    
    # Ensure we're in the dotfiles directory
    DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
    cd "$DOTFILES_DIR"
    
    print_info "Current directory: $DOTFILES_DIR"
    
    # Backup existing configurations
    backup_configs() {
        local backup_dir="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
        print_info "Creating backup at $backup_dir"
        
        mkdir -p "$backup_dir"
        
        # Backup key config files that might exist
        local configs=(
            ".zshrc" ".bashrc" ".tmux.conf" ".gitconfig" ".p10k.zsh"
            ".config/nvim" ".config/alacritty" ".config/ghostty"
            ".config/kitty" ".config/wezterm" ".config/waybar"
            ".config/rofi" ".config/fcitx5" ".config/Code"
        )
        
        for config in "${configs[@]}"; do
            if [ -e "$HOME/$config" ]; then
                print_info "Backing up $config"
                cp -r "$HOME/$config" "$backup_dir/" 2>/dev/null || true
            fi
        done
        
        print_success "Backup created at $backup_dir"
    }
    
    # Create backup
    backup_configs
    
    # Apply configurations using stow
    print_info "Applying dotfiles with stow..."
    ./stowup

    # Link portable AI CLI configs and global skills
    if [ -x "./ai-cli/link.sh" ]; then
        print_info "Linking AI CLI configs and global skills..."
        ./ai-cli/link.sh
    fi
    
    print_success "Dotfiles applied successfully"
}

# Setup Zsh as default shell
setup_zsh() {
    print_header "Setting up Zsh"
    
    if [ "$SHELL" != "/usr/bin/zsh" ] && [ "$SHELL" != "/bin/zsh" ]; then
        print_info "Changing default shell to zsh..."
        chsh -s "$(which zsh)"
        print_success "Default shell changed to zsh (will take effect on next login)"
    else
        print_success "Zsh is already the default shell"
    fi
    
    # Install zinit if not present
    if [ ! -d "$HOME/.local/share/zinit/zinit.git" ]; then
        print_info "Installing zinit plugin manager..."
        bash -c "$(curl --fail --show-error --silent --location https://raw.githubusercontent.com/zdharma-continuum/zinit/HEAD/scripts/install.sh)"
        print_success "Zinit installed"
    else
        print_success "Zinit is already installed"
    fi
}

# Setup KDE specific configurations
setup_kde() {
    if [ "$XDG_CURRENT_DESKTOP" != "KDE" ]; then
        print_info "Not running KDE, skipping KDE-specific setup"
        return 0
    fi
    
    print_header "Setting up KDE Plasma Configuration"
    
    # Setup Krohnkite if it's installed
    if [ -d "$HOME/.local/share/kwin/scripts/krohnkite" ]; then
        print_info "Setting up Krohnkite tiling window manager..."
        "$DOTFILES_DIR/bin/setup-krohnkite"
        
        # Apply captured shortcuts if available
        if [ -f "$DOTFILES_DIR/kde/shortcuts-presets.conf" ] && grep -q "\[current-system\]" "$DOTFILES_DIR/kde/shortcuts-presets.conf"; then
            print_info "Applying your captured shortcut configuration..."
            "$DOTFILES_DIR/bin/apply-shortcuts-preset" current-system
        fi
    else
        print_warning "Krohnkite not found. Install it with: yay -S kwin-scripts-krohnkite-git"
    fi
}

# Setup development environment
setup_development() {
    print_header "Setting up Development Environment"
    
    # Install global npm packages
    print_info "Installing global npm packages..."
    npm install -g typescript ts-node eslint prettier nodemon
    
    # Setup Git (if not configured)
    if ! git config --global user.name &> /dev/null; then
        print_info "Git user configuration needed"
        echo "Please configure Git:"
        read -p "Enter your Git username: " git_username
        read -p "Enter your Git email: " git_email
        
        git config --global user.name "$git_username"
        git config --global user.email "$git_email"
        git config --global init.defaultBranch main
        
        print_success "Git configured successfully"
    else
        print_success "Git is already configured"
    fi
    
    print_success "Development environment setup complete"
}

# Setup swap + OOM protection (prevents system hangs on RAM pressure)
setup_swap() {
    print_header "Setting Up Swap & Memory Protection"
    
    local swap_script="$HOME/.local/script/setup-swap"
    if [ -x "$swap_script" ]; then
        print_info "Running swap setup script..."
        "$swap_script"
        print_success "Swap and OOM protection configured"
    else
        print_warning "setup-swap script not found at $swap_script"
        print_warning "Run manually after stowing system package"
    fi
}

# Post-installation instructions
post_install() {
    print_header "Installation Complete!"
    
    echo "Your dotfiles have been successfully installed!"
    echo
    echo "Next steps:"
    echo "1. Log out and log back in (or reboot) to ensure all changes take effect"
    echo "2. Open a new terminal to see the new configuration"
    
    if [ "$XDG_CURRENT_DESKTOP" = "KDE" ]; then
        echo "3. KDE Plasma shortcuts are configured - check System Settings → Shortcuts"
        echo "4. Krohnkite tiling shortcuts:"
        echo "   Meta+F          - Toggle tiling"
        echo "   Meta+Shift+F    - Toggle floating"
        echo "   Meta+Return     - Set as master"
        echo "   Meta+J/K        - Navigate windows"
    fi
    
    echo
    echo "Configuration directories:"
    echo "- Neovim: ~/.config/nvim"
    echo "- Alacritty: ~/.config/alacritty" 
    echo "- VS Code: ~/.config/Code"
    echo "- Tmux: ~/.tmux.conf"
    echo "- Zsh: ~/.zshrc"
    
    if [ "$XDG_CURRENT_DESKTOP" = "KDE" ]; then
        echo "- KDE configs: ~/.config/kwin*, ~/.config/plasma*"
    fi

    echo "- Swap & memory protection: /.swapfile + systemd-oomd"
    
    echo
    print_success "Enjoy your new development environment!"
}

# Main installation flow
main() {
    print_header "Dotfiles Installation Script"
    echo "This script will set up your complete development environment."
    echo
    
    read -p "Continue with installation? (Y/n): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Nn]$ ]]; then
        echo "Installation cancelled."
        exit 0
    fi
    
    check_arch
    check_dependencies
    install_aur_helper
    install_packages
    apply_dotfiles
    setup_zsh
    setup_kde
    setup_development
    setup_swap
    post_install
}

# Run main function
main "$@"