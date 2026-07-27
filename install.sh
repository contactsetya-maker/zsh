#!/bin/bash
# ============================================================================
# Miniplug Installer
# Version: 1.0.0
# ============================================================================
# This script installs Miniplug, a minimalistic plugin manager for ZSH
# ============================================================================

set -e

# ============================================================================
# Colors for output
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
NC='\033[0m' # No Color

# ============================================================================
# Configuration
# ============================================================================

MINIPLUG_REPO="${MINIPLUG_REPO:-https://github.com/yourusername/miniplug}"
MINIPLUG_BRANCH="${MINIPLUG_BRANCH:-main}"
MINIPLUG_INSTALL_DIR="${MINIPLUG_INSTALL_DIR:-$HOME/.local/share/miniplug}"
MINIPLUG_BIN_DIR="${MINIPLUG_BIN_DIR:-$HOME/.local/bin}"
MINIPLUG_USE_SUDO="${MINIPLUG_USE_SUDO:-0}"

# ============================================================================
# Utility Functions
# ============================================================================

print_header() {
    echo -e "\n${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"
    echo -e "${BOLD}${BLUE}  $1${NC}"
    echo -e "${BOLD}${BLUE}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${CYAN}ℹ${NC} $1"
}

print_step() {
    echo -e "${BOLD}${MAGENTA}▶${NC} $1"
}

# ============================================================================
# System Checks
# ============================================================================

check_zsh() {
    if ! command -v zsh &>/dev/null; then
        print_error "ZSH is not installed. Please install ZSH first."
        echo ""
        echo "Install ZSH with:"
        echo "  Ubuntu/Debian: sudo apt-get install zsh"
        echo "  macOS: brew install zsh"
        echo "  Arch: sudo pacman -S zsh"
        echo "  Fedora: sudo dnf install zsh"
        return 1
    fi
    
    local zsh_version=$(zsh --version | cut -d' ' -f2)
    print_success "ZSH version: $zsh_version"
    return 0
}

check_git() {
    if ! command -v git &>/dev/null; then
        print_error "Git is not installed. Please install Git first."
        echo ""
        echo "Install Git with:"
        echo "  Ubuntu/Debian: sudo apt-get install git"
        echo "  macOS: brew install git"
        echo "  Arch: sudo pacman -S git"
        echo "  Fedora: sudo dnf install git"
        return 1
    fi
    
    local git_version=$(git --version | cut -d' ' -f3)
    print_success "Git version: $git_version"
    return 0
}

check_curl() {
    if ! command -v curl &>/dev/null; then
        print_warning "curl is not installed (optional for some features)"
        return 1
    fi
    print_success "curl is available"
    return 0
}

# ============================================================================
# Directory Setup
# ============================================================================

setup_directories() {
    print_step "Setting up directories..."
    
    # Create install directory
    if [[ ! -d "$MINIPLUG_INSTALL_DIR" ]]; then
        mkdir -p "$MINIPLUG_INSTALL_DIR"
        print_success "Created $MINIPLUG_INSTALL_DIR"
    else
        print_info "Using existing $MINIPLUG_INSTALL_DIR"
    fi
    
    # Create bin directory
    if [[ ! -d "$MINIPLUG_BIN_DIR" ]]; then
        mkdir -p "$MINIPLUG_BIN_DIR"
        print_success "Created $MINIPLUG_BIN_DIR"
    else
        print_info "Using existing $MINIPLUG_BIN_DIR"
    fi
    
    # Create config directory
    local config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/miniplug"
    if [[ ! -d "$config_dir" ]]; then
        mkdir -p "$config_dir"
        print_success "Created $config_dir"
    fi
    
    return 0
}

# ============================================================================
# Installation
# ============================================================================

install_miniplug() {
    print_step "Installing Miniplug..."
    
    # Determine install method
    if [[ -n "$MINIPLUG_DEV_MODE" ]] && [[ -f "./miniplug.plugin.zsh" ]]; then
        print_info "Development mode: copying from current directory"
        cp -f miniplug.plugin.zsh "$MINIPLUG_INSTALL_DIR/"
        cp -f miniplug.zsh-theme "$MINIPLUG_INSTALL_DIR/" 2>/dev/null || true
        print_success "Copied Miniplug to $MINIPLUG_INSTALL_DIR"
    else
        # Clone from repository
        print_info "Cloning from $MINIPLUG_REPO (branch: $MINIPLUG_BRANCH)"
        
        # Create temp directory
        local temp_dir=$(mktemp -d)
        
        if git clone --depth 1 --branch "$MINIPLUG_BRANCH" "$MINIPLUG_REPO" "$temp_dir" 2>/dev/null; then
            # Copy files
            cp -f "$temp_dir/miniplug.plugin.zsh" "$MINIPLUG_INSTALL_DIR/" 2>/dev/null || {
                print_error "miniplug.plugin.zsh not found in repository"
                rm -rf "$temp_dir"
                return 1
            }
            
            # Copy theme if exists
            if [[ -f "$temp_dir/miniplug.zsh-theme" ]]; then
                cp -f "$temp_dir/miniplug.zsh-theme" "$MINIPLUG_INSTALL_DIR/"
                print_success "Theme file copied"
            fi
            
            # Copy install script if exists (for documentation)
            if [[ -f "$temp_dir/install.sh" ]]; then
                cp -f "$temp_dir/install.sh" "$MINIPLUG_INSTALL_DIR/" 2>/dev/null || true
            fi
            
            rm -rf "$temp_dir"
            print_success "Installed Miniplug to $MINIPLUG_INSTALL_DIR"
        else
            print_error "Failed to clone repository"
            return 1
        fi
    fi
    
    # Create symbolic link to bin
    local symlink="$MINIPLUG_BIN_DIR/miniplug"
    if [[ -f "$symlink" ]]; then
        rm -f "$symlink"
    fi
    
    # Create launcher script
    cat > "$symlink" <<'EOF'
#!/bin/bash
# Miniplug launcher
export MINIPLUG_HOME="${MINIPLUG_HOME:-$HOME/.local/share/miniplug}"
exec zsh -c "source $MINIPLUG_HOME/miniplug.plugin.zsh && miniplug \"\$@\""
EOF
    
    chmod +x "$symlink"
    print_success "Created symlink: $symlink"
    
    return 0
}

# ============================================================================
# Shell Configuration
# ============================================================================

detect_shell_config() {
    local shell_config=""
    
    if [[ -n "$ZSH_VERSION" ]]; then
        shell_config="$HOME/.zshrc"
    elif [[ -n "$BASH_VERSION" ]]; then
        shell_config="$HOME/.bashrc"
    elif [[ -f "$HOME/.zshrc" ]]; then
        shell_config="$HOME/.zshrc"
    elif [[ -f "$HOME/.bashrc" ]]; then
        shell_config="$HOME/.bashrc"
    else
        shell_config="$HOME/.profile"
    fi
    
    echo "$shell_config"
}

add_to_shell_config() {
    local shell_config="$1"
    local config_line="$2"
    
    # Check if already in config
    if grep -q "miniplug.plugin.zsh" "$shell_config" 2>/dev/null; then
        print_info "Miniplug already configured in $shell_config"
        return 0
    fi
    
    echo "" >> "$shell_config"
    echo "# Miniplug - Plugin Manager" >> "$shell_config"
    echo "export MINIPLUG_HOME=\"$MINIPLUG_INSTALL_DIR\"" >> "$shell_config"
    echo "source \"\$MINIPLUG_HOME/miniplug.plugin.zsh\"" >> "$shell_config"
    echo "" >> "$shell_config"
    
    print_success "Added Miniplug configuration to $shell_config"
}

setup_shell_integration() {
    print_step "Setting up shell integration..."
    
    local shell_config=$(detect_shell_config)
    
    # Ask user if they want to add to shell config
    echo ""
    echo -e "Would you like to add Miniplug to your ${BOLD}$shell_config${NC}? (y/N)"
    read -r response
    
    if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        add_to_shell_config "$shell_config"
    else
        print_info "Skipping shell configuration. You can add it manually:"
        echo ""
        echo "  export MINIPLUG_HOME=\"$MINIPLUG_INSTALL_DIR\""
        echo "  source \"\$MINIPLUG_HOME/miniplug.plugin.zsh\""
        echo ""
    fi
    
    return 0
}

# ============================================================================
# Theme Installation
# ============================================================================

install_theme() {
    if [[ -z "$1" ]]; then
        return 0
    fi
    
    print_step "Installing theme: $1..."
    
    # Add theme to Miniplug
    if [[ -n "$MINIPLUG_INSTALL_DIR/miniplug.plugin.zsh" ]]; then
        zsh -c "source $MINIPLUG_INSTALL_DIR/miniplug.plugin.zsh && miniplug theme $1" 2>/dev/null || {
            print_warning "Could not set theme automatically. You can set it manually:"
            echo "  miniplug theme $1"
            echo "  miniplug install"
            echo "  miniplug load"
        }
    fi
    
    return 0
}

# ============================================================================
# Example Configuration
# ============================================================================

create_example_config() {
    local config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/miniplug"
    local config_file="$config_dir/rc"
    
    if [[ -f "$config_file" ]]; then
        print_info "Configuration already exists: $config_file"
        return 0
    fi
    
    print_step "Creating example configuration..."
    
    cat > "$config_file" <<'EOF'
# ============================================================================
# Miniplug Configuration
# ============================================================================
# This file is sourced by Miniplug on startup.
# Add your plugins and theme here.
# ============================================================================

# ============================================================================
# Plugins
# ============================================================================

# Add plugins using the 'plugin' command
# Format: miniplug plugin <user/repo> or <full-url>

# ZSH Syntax Highlighting
# miniplug plugin zsh-users/zsh-syntax-highlighting

# ZSH Autosuggestions
# miniplug plugin zsh-users/zsh-autosuggestions

# ZSH Completions
# miniplug plugin zsh-users/zsh-completions

# History Substring Search
# miniplug plugin zsh-users/zsh-history-substring-search

# Fast Syntax Highlighting (alternative)
# miniplug plugin zdharma/fast-syntax-highlighting

# ============================================================================
# Theme
# ============================================================================

# Set a theme
# Format: miniplug theme <user/repo> or <full-url>

# Powerlevel10k (popular theme)
# miniplug theme romkatv/powerlevel10k

# Spaceship Prompt
# miniplug theme denysdovhan/spaceship-prompt

# Pure (minimal)
# miniplug theme sindresorhus/pure

# ============================================================================
# Environment Variables
# ============================================================================

# Uncomment to disable auto-load on startup
# export MINIPLUG_AUTO_LOAD=0

# Uncomment to change install location
# export MINIPLUG_HOME="$HOME/.local/share/miniplug"

# ============================================================================
# Custom Functions
# ============================================================================

# Uncomment to run custom code before loading plugins
# function minirc_pre_load() {
#     echo "Pre-load hook running..."
# }

# Uncomment to run custom code after loading plugins
# function minirc_post_load() {
#     echo "Post-load hook running..."
# }

# ============================================================================
# End of Configuration
# ============================================================================
EOF
    
    print_success "Created example configuration: $config_file"
    print_info "Edit this file to add plugins: $config_file"
}

# ============================================================================
# Post-Installation
# ============================================================================

show_completion() {
    echo ""
    echo -e "${BOLD}${GREEN}✅ Installation Complete!${NC}"
    echo ""
    echo -e "${BOLD}Quick Start:${NC}"
    echo ""
    echo "1. Add plugins to your ~/.config/miniplug/rc:"
    echo "   ${CYAN}miniplug plugin zsh-users/zsh-syntax-highlighting${NC}"
    echo "   ${CYAN}miniplug theme romkatv/powerlevel10k${NC}"
    echo ""
    echo "2. Install plugins:"
    echo "   ${CYAN}miniplug install${NC}"
    echo ""
    echo "3. Load plugins:"
    echo "   ${CYAN}miniplug load${NC}"
    echo ""
    echo "4. Or install and load all at once:"
    echo "   ${CYAN}miniplug install && miniplug load${NC}"
    echo ""
    echo -e "${BOLD}Commands:${NC}"
    echo "  ${CYAN}miniplug help${NC}       - Show help"
    echo "  ${CYAN}miniplug status${NC}     - Show current status"
    echo "  ${CYAN}miniplug update${NC}     - Update all plugins"
    echo ""
    echo -e "${BOLD}To reload after changes:${NC}"
    echo "  ${CYAN}source ~/.zshrc${NC} or restart your terminal"
    echo ""
    
    # Check if PATH includes bin directory
    if [[ ":$PATH:" != *":$MINIPLUG_BIN_DIR:"* ]]; then
        echo -e "${YELLOW}Note: $MINIPLUG_BIN_DIR is not in your PATH${NC}"
        echo "Add this to your shell config:"
        echo "  ${CYAN}export PATH=\"\$PATH:$MINIPLUG_BIN_DIR\"${NC}"
        echo ""
    fi
}

# ============================================================================
# Uninstall
# ============================================================================

uninstall_miniplug() {
    print_header "Uninstalling Miniplug"
    
    echo -e "This will remove Miniplug and all installed plugins."
    echo -e "Are you sure? (y/N)"
    read -r response
    
    if [[ ! "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
        print_info "Uninstall cancelled"
        return 0
    fi
    
    print_step "Removing Miniplug..."
    
    # Remove bin symlink
    rm -f "$MINIPLUG_BIN_DIR/miniplug"
    
    # Remove install directory
    if [[ -d "$MINIPLUG_INSTALL_DIR" ]]; then
        rm -rf "$MINIPLUG_INSTALL_DIR"
        print_success "Removed $MINIPLUG_INSTALL_DIR"
    fi
    
    # Remove config directory (ask)
    local config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/miniplug"
    if [[ -d "$config_dir" ]]; then
        echo -e "Remove configuration directory? (y/N)"
        read -r response
        if [[ "$response" =~ ^([yY][eE][sS]|[yY])$ ]]; then
            rm -rf "$config_dir"
            print_success "Removed $config_dir"
        fi
    fi
    
    print_success "Miniplug has been uninstalled"
    echo ""
    echo "You may want to remove the following from your shell config:"
    echo "  export MINIPLUG_HOME=..."
    echo "  source .../miniplug.plugin.zsh"
}

# ============================================================================
# Main Installation
# ============================================================================

main() {
    print_header "Miniplug Installer v1.0.0"
    
    # Check for uninstall
    if [[ "$1" == "uninstall" ]] || [[ "$1" == "--uninstall" ]]; then
        uninstall_miniplug
        return 0
    fi
    
    # Help
    if [[ "$1" == "help" ]] || [[ "$1" == "--help" ]] || [[ "$1" == "-h" ]]; then
        cat <<EOF
Miniplug Installer v1.0.0

Usage: ./install.sh [OPTIONS]

Options:
  --help, -h        Show this help message
  --uninstall       Uninstall Miniplug
  --no-config       Skip creating example configuration
  --no-shell        Skip shell integration
  
Environment Variables:
  MINIPLUG_REPO     Git repository URL (default: https://github.com/yourusername/miniplug)
  MINIPLUG_BRANCH   Git branch (default: main)
  MINIPLUG_INSTALL_DIR  Install directory (default: ~/.local/share/miniplug)
  MINIPLUG_BIN_DIR  Binary directory (default: ~/.local/bin)
  MINIPLUG_DEV_MODE Development mode (use local files)

Examples:
  ./install.sh
  MINIPLUG_REPO=git@github.com:user/miniplug.git ./install.sh
  MINIPLUG_DEV_MODE=1 ./install.sh
EOF
        return 0
    fi
    
    # Show banner
    echo -e "${BOLD}Miniplug - Minimalistic plugin manager for ZSH${NC}"
    echo -e "Version: 1.0.0"
    echo ""
    
    # System checks
    print_step "Checking system requirements..."
    check_zsh || return 1
    check_git || return 1
    check_curl
    echo ""
    
    # Installation
    setup_directories || return 1
    echo ""
    
    install_miniplug || return 1
    echo ""
    
    # Shell integration
    if [[ "$1" != "--no-shell" ]]; then
        setup_shell_integration
        echo ""
    fi
    
    # Example config
    if [[ "$1" != "--no-config" ]]; then
        create_example_config
        echo ""
    fi
    
    # Theme installation (if specified)
    if [[ -n "$MINIPLUG_THEME_INSTALL" ]]; then
        install_theme "$MINIPLUG_THEME_INSTALL"
        echo ""
    fi
    
    # Completion
    show_completion
    
    return 0
}

# ============================================================================
# Run
# ============================================================================

main "$@"