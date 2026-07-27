#!/bin/zsh
# ============================================================================
# miniplug.plugin.zsh - Main Miniplug Plugin Manager
# Version: 1.0.0
# ============================================================================
# This is the main entry point for Miniplug. It should be sourced in your
# .zshrc or loaded by your plugin manager.
# ============================================================================

# ============================================================================
# Configuration & Globals
# ============================================================================

# Set default home if not set
: ${MINIPLUG_HOME:="${XDG_DATA_HOME:-$HOME/.local/share}/miniplug"}

# Version
export MINIPLUG_VERSION="1.0.0"

# Arrays
typeset -a MINIPLUG_PLUGINS=()
typeset -a MINIPLUG_LOADED_PLUGINS=()
typeset -a MINIPLUG_PATHS=()

# Theme
export MINIPLUG_THEME="${MINIPLUG_THEME:-}"

# Auto-load on startup
export MINIPLUG_AUTO_LOAD="${MINIPLUG_AUTO_LOAD:-1}"

# Debug mode
export MINIPLUG_DEBUG="${MINIPLUG_DEBUG:-0}"

# ============================================================================
# Logging Utilities
# ============================================================================

function __miniplug_log() {
    local level="$1"
    local fmt="$2"
    shift 2

    # Skip debug messages unless debug mode is enabled
    if [[ "$level" == "debug" ]] && [[ "$MINIPLUG_DEBUG" -ne 1 ]]; then
        return 0
    fi

    case "$level" in
        debug)   printf "[debug] \x1b[36m$fmt\x1b[0m\n" "$@" ;;
        info)    printf "  \x1b[34m$fmt\x1b[0m\n" "$@" ;;
        success) printf "  \x1b[32m$fmt\x1b[0m\n" "$@" ;;
        warning) printf "[warn] \x1b[33m$fmt\x1b[0m\n" "$@" ;;
        error)   printf "[err] \x1b[31m$fmt\x1b[0m\n" "$@" ;;
        *)       printf "$fmt\n" "$@" ;;
    esac
}

function __miniplug_debug()   { __miniplug_log debug "$@"; }
function __miniplug_info()    { __miniplug_log info "$@"; }
function __miniplug_success() { __miniplug_log success "$@"; }
function __miniplug_warning() { __miniplug_log warning "$@"; }
function __miniplug_error()   { __miniplug_log error "$@"; }

# ============================================================================
# Path Utilities
# ============================================================================

# Add paths to fpath and PATH
function __miniplug_add_paths() {
    local plugin_dir="$1"
    local plugin_name="$2"

    # Add functions directory if it exists
    if [[ -d "$plugin_dir/functions" ]]; then
        fpath=("$plugin_dir/functions" $fpath)
        __miniplug_debug "Added functions path: $plugin_dir/functions"
    fi

    # Add bin directory if it exists
    if [[ -d "$plugin_dir/bin" ]]; then
        PATH="$plugin_dir/bin:$PATH"
        __miniplug_debug "Added bin path: $plugin_dir/bin"
    fi

    # Add completions if they exist
    if [[ -d "$plugin_dir/completions" ]]; then
        fpath=("$plugin_dir/completions" $fpath)
        __miniplug_debug "Added completions path: $plugin_dir/completions"
    fi
}

# ============================================================================
# File & Validation Utilities
# ============================================================================

# Find plugin files
function __miniplug_find() {
    local searchdir="$1"
    local searchterm="$2"

    [[ -d "$searchdir" ]] || return 1
    find -L "$searchdir" -maxdepth 1 -type f -name "$searchterm" -print -quit 2>/dev/null
}

# Validate plugin name
function __miniplug_validate_name() {
    local name="$1"

    if [[ ! "$name" =~ ^[a-zA-Z0-9_-]+$ ]]; then
        __miniplug_error 'Invalid plugin name: "%s" (use only alphanumeric, underscore, hyphen)' "$name"
        return 1
    fi
    return 0
}

# Check if plugin is already loaded
function __miniplug_check_loaded() {
    local target_plugin="$1"
    local plugin_url

    for plugin_url in "${MINIPLUG_LOADED_PLUGINS[@]}"; do
        [[ "$target_plugin" = "$plugin_url" ]] && return 0
    done
    return 1
}

# Resolve URL shorthand
function __miniplug_resolve_url() {
    local url="$1"

    if [[ "$url" =~ ^(git|https?):\/\/ ]]; then
        echo "$url"
    else
        echo "https://github.com/$url"
    fi
}

# Get plugin identifier (user/repo)
function __miniplug_get_plugin_id() {
    local url="$1"
    url="${url%/}"  # Remove trailing slash

    echo "$url" | awk -F '/' '{
        if (NF >= 2) print $(NF-1) "/" $NF
        else print $0
    }'
}

# Get plugin location
function __miniplug_get_location() {
    local plugin_id="$1"
    echo "$MINIPLUG_HOME/$plugin_id"
}

# Ensure MINIPLUG_HOME exists
function __miniplug_ensure_home() {
    mkdir -p "$MINIPLUG_HOME" || {
        __miniplug_error 'Failed to create MINIPLUG_HOME: %s' "$MINIPLUG_HOME"
        return 1
    }
    return 0
}

# ============================================================================
# Plugin Management Commands
# ============================================================================

# Register a plugin
function __miniplug_plugin_add() {
    local plugin_url="$1"

    if [[ -z "$plugin_url" ]]; then
        __miniplug_error 'Usage: miniplug plugin <source>'
        return 1
    fi

    # Check if already registered
    local existing
    for existing in "${MINIPLUG_PLUGINS[@]}"; do
        if [[ "$existing" = "$plugin_url" ]]; then
            __miniplug_warning 'Plugin "%s" is already registered' "$plugin_url"
            return 0
        fi
    done

    MINIPLUG_PLUGINS+=("$plugin_url")
    __miniplug_success 'Registered plugin: %s' "$plugin_url"
}

# Remove a plugin from registry
function __miniplug_plugin_remove() {
    local plugin_url="$1"
    local new_plugins=()
    local found=0

    for existing in "${MINIPLUG_PLUGINS[@]}"; do
        if [[ "$existing" = "$plugin_url" ]]; then
            found=1
        else
            new_plugins+=("$existing")
        fi
    done

    if [[ $found -eq 1 ]]; then
        MINIPLUG_PLUGINS=("${new_plugins[@]}")
        __miniplug_success 'Removed plugin from registry: %s' "$plugin_url"
    else
        __miniplug_warning 'Plugin "%s" not found in registry' "$plugin_url"
    fi
}

# Show plugin information
function __miniplug_plugin_info() {
    local plugin_url="$1"
    local plugin_id="$(__miniplug_get_plugin_id "$plugin_url")"
    local plugin_location="$(__miniplug_get_location "$plugin_id")"

    echo "Plugin: $plugin_url"
    echo "  ID: $plugin_id"
    echo "  Location: $plugin_location"

    if [[ -d "$plugin_location" ]]; then
        echo "  Status: Installed"
        echo "  Loaded: $(__miniplug_check_loaded "$plugin_url" && echo "Yes" || echo "No")"

        if [[ -d "$plugin_location/.git" ]]; then
            local branch="$(git -C "$plugin_location" branch --show-current 2>/dev/null)"
            local commit="$(git -C "$plugin_location" rev-parse --short HEAD 2>/dev/null)"
            echo "  Branch: ${branch:-detached}"
            echo "  Commit: ${commit:-unknown}"

            # Check if there are uncommitted changes
            if ! git -C "$plugin_location" diff --quiet 2>/dev/null; then
                echo "  Changes: Uncommitted changes present"
            fi
        fi
    else
        echo "  Status: Not installed"
    fi
}

# List registered plugins
function __miniplug_plugin_list() {
    if [[ ${#MINIPLUG_PLUGINS[@]} -eq 0 ]]; then
        echo "No plugins registered"
        return 0
    fi

    echo "Registered plugins:"
    for plugin in "${MINIPLUG_PLUGINS[@]}"; do
        local plugin_id="$(__miniplug_get_plugin_id "$plugin")"
        local location="$(__miniplug_get_location "$plugin_id")"
        local status="missing"
        if [[ -d "$location" ]]; then
            status="installed"
        fi
        local loaded=""
        if __miniplug_check_loaded "$plugin"; then
            loaded=" [loaded]"
        fi
        printf "  %-30s %-10s%s\n" "$plugin_id" "[$status]" "$loaded"
    done
}

# Scaffold a new local plugin
function __miniplug_plugin_new() {
    local plugin_name="$1"

    if [[ -z "$plugin_name" ]]; then
        __miniplug_error 'Usage: miniplug plugin new <name>'
        return 1
    fi

    if ! __miniplug_validate_name "$plugin_name"; then
        return 1
    fi

    local plugin_dir="$MINIPLUG_HOME/$plugin_name"
    local plugin_file="$plugin_dir/$plugin_name.plugin.zsh"
    local plugin_readme="$plugin_dir/README.md"

    if [[ -d "$plugin_dir" ]]; then
        __miniplug_error 'Plugin "%s" already exists at %s' "$plugin_name" "$plugin_dir"
        return 1
    fi

    __miniplug_ensure_home || return 1
    mkdir -p "$plugin_dir/functions" || {
        __miniplug_error 'Failed to create plugin directory'
        return 1
    }

    # Generate plugin file
    local current_date="$(date +%Y-%m-%d)"
    local user_name="${USER:-${USERNAME:-user}}"
    local plugin_name_upper="$(echo "$plugin_name" | tr '[:lower:]' '[:upper:]')"

    cat >"$plugin_file" <<EOF
#!/bin/zsh
# $plugin_name - A miniplug plugin
# Created: $current_date
# Author: $user_name

# ============================================================================
# Configuration
# ============================================================================

export ${plugin_name_upper}_VERSION="0.1.0"
export ${plugin_name_upper}_DEBUG="\${${plugin_name_upper}_DEBUG:-0}"

# User-configurable options
# export ${plugin_name_upper}_OPTION="default"

# ============================================================================
# Core Functions
# ============================================================================

# Plugin initialization
function ${plugin_name}_init() {
    [[ \$${plugin_name_upper}_DEBUG -eq 1 ]] && echo "Initializing $plugin_name"

    # Add functions directory to fpath for completions
    local plugin_dir="\${0:A:h}"
    fpath=("\$plugin_dir/functions" \$fpath)

    # Autoload functions
    autoload -Uz "\$plugin_dir/functions"/*(:t) 2>/dev/null

    # Run main function
    ${plugin_name}_main
}

# Main plugin function
function ${plugin_name}_main() {
    [[ \$${plugin_name_upper}_DEBUG -eq 1 ]] && echo "$plugin_name loaded"

    # Add your logic here
    echo "$plugin_name v\$${plugin_name_upper}_VERSION loaded!"
}

# Example utility function
function ${plugin_name}_hello() {
    echo "Hello from $plugin_name!"
}

# ============================================================================
# Aliases
# ============================================================================

alias hello='${plugin_name}_hello'

# ============================================================================
# Key Bindings
# ============================================================================

# bindkey '^X^E' ${plugin_name}_hello

# ============================================================================
# Initialization
# ============================================================================

${plugin_name}_init
EOF

    # Create README
    cat >"$plugin_readme" <<EOF
# $plugin_name

A Miniplug plugin

## Description

Brief description of what this plugin does.

## Installation

\`\`\`zsh
# Add to your .zshrc
miniplug plugin $plugin_name
miniplug install
miniplug load
\`\`\`

## Configuration

\`\`\`zsh
# Add to your .zshrc
export ${plugin_name_upper}_OPTION="value"
export ${plugin_name_upper}_DEBUG=1
\`\`\`

## Functions

- \`${plugin_name}_main\` - Initialize plugin
- \`${plugin_name}_hello\` - Example function
- More functions as needed

## Aliases

- \`hello\` - Alias to \`${plugin_name}_hello\`

## License

MIT License

## Author

$user_name ($(date +%Y))
EOF

    # Create sample completion
    cat >"$plugin_dir/functions/_${plugin_name}" <<EOF
#compdef ${plugin_name}_hello
# Completion for ${plugin_name}

_${plugin_name}() {
    local -a commands
    commands=(
        'hello:Say hello'
        'status:Show plugin status'
        'help:Show help'
    )
    _describe 'command' commands
}
EOF

    # Create LICENSE
    cat >"$plugin_dir/LICENSE" <<EOF
MIT License

Copyright (c) $(date +%Y) $user_name

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
EOF

    __miniplug_success 'Created plugin "%s" at %s' "$plugin_name" "$plugin_dir"
    echo ""
    echo "📁 Plugin structure:"
    echo "  $plugin_dir/"
    echo "  ├── $plugin_name.plugin.zsh  (main plugin file)"
    echo "  ├── README.md                (documentation)"
    echo "  ├── LICENSE                  (MIT license)"
    echo "  └── functions/               (additional functions)"
    echo "      └── _$plugin_name        (completion)"
    echo ""
    echo "🚀 Next steps:"
    echo "  1. Edit $plugin_file to customize your plugin"
    echo "  2. Register it: miniplug plugin $plugin_name"
    echo "  3. Install it:  miniplug install"
    echo "  4. Load it:     miniplug load"
}

# ============================================================================
# Theme Management
# ============================================================================

function __miniplug_theme() {
    local theme_url="$1"

    if [[ -z "$theme_url" ]]; then
        __miniplug_error 'Usage: miniplug theme <source>'
        return 1
    fi

    if [[ -n "$MINIPLUG_THEME" ]] && [[ "$MINIPLUG_THEME" != "$theme_url" ]]; then
        __miniplug_error 'Theme is already set to "%s" (cannot change without reload)' "$MINIPLUG_THEME"
        return 1
    fi

    # Check if theme is already registered
    local existing
    for existing in "${MINIPLUG_PLUGINS[@]}"; do
        if [[ "$existing" = "$theme_url" ]]; then
            MINIPLUG_THEME="$theme_url"
            __miniplug_success 'Theme set: %s' "$theme_url"
            return 0
        fi
    done

    # Add theme as a plugin
    MINIPLUG_PLUGINS+=("$theme_url")
    MINIPLUG_THEME="$theme_url"
    __miniplug_success 'Theme set: %s' "$theme_url"
}

# ============================================================================
# Installation & Updates
# ============================================================================

function __miniplug_install() {
    __miniplug_ensure_home || return 1

    local plugin_url plugin_id clone_url clone_dest
    local installed=0 failed=0

    for plugin_url in "${MINIPLUG_PLUGINS[@]}"; do
        plugin_id="$(__miniplug_get_plugin_id "$plugin_url")"
        clone_url="$(__miniplug_resolve_url "$plugin_url")"
        clone_dest="$(__miniplug_get_location "$plugin_id")"

        if [[ -d "$clone_dest" ]]; then
            __miniplug_warning 'Plugin "%s" is already installed' "$plugin_id"
            continue
        fi

        __miniplug_info 'Installing %s...' "$plugin_id"
        if git clone "$clone_url" "$clone_dest" -q --depth 1 2>/dev/null; then
            __miniplug_success '✓ Installed %s' "$plugin_id"
            ((installed++))
        else
            __miniplug_error '✗ Failed to install %s' "$plugin_id"
            ((failed++))
        fi
    done

    echo ""
    echo "Installation complete: $installed installed, $failed failed"
    return $failed
}

function __miniplug_update() {
    __miniplug_ensure_home || return 1

    local plugin_url plugin_id plugin_location
    local updated=0 failed=0 up_to_date=0

    for plugin_url in "${MINIPLUG_PLUGINS[@]}"; do
        plugin_id="$(__miniplug_get_plugin_id "$plugin_url")"
        plugin_location="$(__miniplug_get_location "$plugin_id")"

        if [[ ! -d "$plugin_location" ]]; then
            __miniplug_warning 'Plugin "%s" is not installed' "$plugin_id"
            continue
        fi

        if [[ ! -d "$plugin_location/.git" ]]; then
            __miniplug_warning 'Plugin "%s" is not a git repository' "$plugin_id"
            continue
        fi

        # Fetch updates
        git -C "$plugin_location" remote update >/dev/null 2>&1 || {
            __miniplug_error 'Failed to update remote for %s' "$plugin_id"
            ((failed++))
            continue
        }

        local branch="$(git -C "$plugin_location" branch --show-current 2>/dev/null)"
        if [[ -z "$branch" ]]; then
            __miniplug_warning '%s: HEAD is detached, skipping' "$plugin_id"
            continue
        fi

        local remote="$(git -C "$plugin_location" remote show 2>/dev/null)"
        local ahead="$(git -C "$plugin_location" rev-list --count "HEAD..$remote/$branch" 2>/dev/null)"

        if [[ "$ahead" -gt 0 ]]; then
            __miniplug_info 'Updating %s...' "$plugin_id"
            if git -C "$plugin_location" pull -q "$remote" "$branch" 2>/dev/null; then
                __miniplug_success '✓ Updated %s' "$plugin_id"
                ((updated++))
            else
                __miniplug_error '✗ Failed to update %s' "$plugin_id"
                ((failed++))
            fi
        else
            __miniplug_info '  %s is up-to-date' "$plugin_id"
            ((up_to_date++))
        fi
    done

    echo ""
    echo "Update complete: $updated updated, $up_to_date up-to-date, $failed failed"
    return $failed
}

function __miniplug_uninstall() {
    local plugin_url="$1"

    if [[ -z "$plugin_url" ]]; then
        __miniplug_error 'Usage: miniplug uninstall <source>'
        return 1
    fi

    local plugin_id="$(__miniplug_get_plugin_id "$plugin_url")"
    local plugin_location="$(__miniplug_get_location "$plugin_id")"

    if [[ ! -d "$plugin_location" ]]; then
        __miniplug_warning 'Plugin "%s" is not installed' "$plugin_id"
        return 1
    fi

    # Ask for confirmation
    echo -n "Remove plugin \"$plugin_id\" and all its files? [y/N] "
    read -r confirm
    [[ "$confirm" != "y" && "$confirm" != "Y" ]] && {
        __miniplug_info 'Uninstall cancelled'
        return 0
    }

    rm -rf "$plugin_location"
    __miniplug_success 'Uninstalled %s' "$plugin_id"
}

# ============================================================================
# Loading
# ============================================================================

function __miniplug_load_plugin() {
    local plugin_url="$1"
    local plugin_id="$(__miniplug_get_plugin_id "$plugin_url")"
    local plugin_location="$(__miniplug_get_location "$plugin_id")"

    if [[ ! -d "$plugin_location" ]]; then
        __miniplug_warning 'Plugin "%s" is not installed (run: miniplug install)' "$plugin_id"
        return 1
    fi

    if __miniplug_check_loaded "$plugin_url"; then
        __miniplug_debug '  %s already loaded' "$plugin_id"
        return 0
    fi

    local source_file=""
    local source_type=""

    # Try different file types
    local plugin_file="$(__miniplug_find "$plugin_location" "*.plugin.zsh")"
    if [[ -n "$plugin_file" ]]; then
        source_file="$plugin_file"
        source_type="plugin"
    else
        local zsh_file="$(__miniplug_find "$plugin_location" "*.zsh")"
        if [[ -n "$zsh_file" ]]; then
            source_file="$zsh_file"
            source_type="zsh"
        elif [[ "$MINIPLUG_THEME" = "$plugin_url" ]]; then
            local theme_file="$(__miniplug_find "$plugin_location" "*.zsh-theme")"
            if [[ -n "$theme_file" ]]; then
                source_file="$theme_file"
                source_type="theme"
            fi
        fi
    fi

    if [[ -z "$source_file" ]]; then
        if [[ "$MINIPLUG_THEME" = "$plugin_url" ]]; then
            __miniplug_error 'No .zsh-theme, .plugin.zsh or .zsh file found for theme "%s"' "$plugin_id"
        else
            __miniplug_error 'No .plugin.zsh or .zsh file found for plugin "%s"' "$plugin_id"
        fi
        return 1
    fi

    __miniplug_info 'Loading %s (%s)...' "$plugin_id" "$source_type"

    # Add paths before sourcing
    __miniplug_add_paths "$plugin_location" "$plugin_id"

    if source "$source_file" 2>/dev/null; then
        MINIPLUG_LOADED_PLUGINS+=("$plugin_url")
        __miniplug_success '✓ Loaded %s' "$plugin_id"
        return 0
    else
        __miniplug_error '✗ Failed to load %s' "$plugin_id"
        return 1
    fi
}

function __miniplug_load() {
    __miniplug_ensure_home || return 1

    local plugin_url
    local loaded=0 failed=0

    # Load all plugins
    for plugin_url in "${MINIPLUG_PLUGINS[@]}"; do
        if __miniplug_load_plugin "$plugin_url"; then
            ((loaded++))
        else
            ((failed++))
        fi
    done

    # Load theme if set and not already loaded
    if [[ -n "$MINIPLUG_THEME" ]] && ! __miniplug_check_loaded "$MINIPLUG_THEME"; then
        __miniplug_info 'Loading theme...'
        if __miniplug_load_plugin "$MINIPLUG_THEME"; then
            ((loaded++))
        else
            ((failed++))
        fi
    fi

    # Run post-load hook if it exists
    if type minirc_post_load &>/dev/null; then
        minirc_post_load
    fi

    echo ""
    echo "Loading complete: $loaded loaded, $failed failed"
    return $failed
}

# ============================================================================
# RC File Support
# ============================================================================

function __miniplug_find_rcfile() {
    local rc_file

    # Check current directory first (project-specific)
    if [[ -f "./.miniplugrc" ]]; then
        echo "./.miniplugrc"
        return 0
    fi

    # Check home directory
    if [[ -f "$HOME/.miniplugrc" ]]; then
        echo "$HOME/.miniplugrc"
        return 0
    fi

    # Check XDG config directory
    local xdg_rc="${XDG_CONFIG_HOME:-$HOME/.config}/miniplug/rc"
    if [[ -f "$xdg_rc" ]]; then
        echo "$xdg_rc"
        return 0
    fi

    return 1
}

function __miniplug_load_rcfile() {
    local rc_file=$(__miniplug_find_rcfile)

    if [[ -n "$rc_file" ]]; then
        __miniplug_debug "Loading configuration from: $rc_file"

        # Source the rc file
        source "$rc_file" || {
            __miniplug_error 'Failed to load rcfile: %s' "$rc_file"
            return 1
        }

        # Run pre-load hook if it exists
        if type minirc_pre_load &>/dev/null; then
            minirc_pre_load
        fi

        return 0
    fi

    return 1
}

# ============================================================================
# Miniplug CLI
# ============================================================================

function miniplug() {
    local cmd="$1"
    shift

    case "$cmd" in
        plugin)
            local subcmd="$1"
            shift

            case "$subcmd" in
                add)    __miniplug_plugin_add "$@" ;;
                remove) __miniplug_plugin_remove "$@" ;;
                info)   __miniplug_plugin_info "$@" ;;
                new)    __miniplug_plugin_new "$@" ;;
                list)   __miniplug_plugin_list ;;
                *)
                    echo "Usage: miniplug plugin {add|remove|info|new|list} [args...]"
                    echo ""
                    echo "Commands:"
                    echo "  add <source>    - Register a plugin"
                    echo "  remove <source> - Remove a plugin from registry"
                    echo "  info <source>   - Show plugin information"
                    echo "  new <name>      - Scaffold a new local plugin"
                    echo "  list            - List registered plugins"
                    return 1
                    ;;
            esac
            ;;

        theme)
            __miniplug_theme "$@"
            ;;

        install)
            __miniplug_install
            ;;

        update)
            __miniplug_update
            ;;

        uninstall)
            __miniplug_uninstall "$@"
            ;;

        load)
            __miniplug_load
            ;;

        reload)
            # Clear loaded plugins and reload
            MINIPLUG_LOADED_PLUGINS=()
            __miniplug_load
            ;;

        status)
            echo "Miniplug v$MINIPLUG_VERSION"
            echo "Home: $MINIPLUG_HOME"
            echo "Theme: ${MINIPLUG_THEME:-none}"
            echo "Debug: $MINIPLUG_DEBUG"
            echo ""
            echo "Registered plugins: ${#MINIPLUG_PLUGINS[@]}"
            for plugin in "${MINIPLUG_PLUGINS[@]}"; do
                local plugin_id="$(__miniplug_get_plugin_id "$plugin")"
                local location="$(__miniplug_get_location "$plugin_id")"
                local status="Not installed"
                if [[ -d "$location" ]]; then
                    status="Installed"
                fi
                local loaded=""
                if __miniplug_check_loaded "$plugin"; then
                    loaded="✓"
                else
                    loaded="✗"
                fi
                printf "  %-30s [%s] %s\n" "$plugin_id" "$status" "$loaded"
            done
            echo ""
            echo "Loaded plugins: ${#MINIPLUG_LOADED_PLUGINS[@]}"
            for plugin in "${MINIPLUG_LOADED_PLUGINS[@]}"; do
                echo "  $plugin"
            done
            ;;

        version)
            echo "Miniplug v$MINIPLUG_VERSION"
            ;;

        help|--help|-h)
            cat <<EOF
Miniplug v$MINIPLUG_VERSION - Minimalistic plugin manager for ZSH

Usage: miniplug <command> [args...]

Commands:
  plugin {add|remove|info|new|list} ... - Manage plugins
  theme <source>                          - Set the theme
  install                                 - Install all registered plugins
  update                                  - Update all installed plugins
  uninstall <source>                     - Uninstall a plugin
  load                                    - Load all registered plugins
  reload                                  - Reload all plugins
  status                                  - Show current status
  version                                 - Show version information
  help                                    - Show this help

Examples:
  miniplug plugin add zsh-users/zsh-syntax-highlighting
  miniplug theme romkatv/powerlevel10k
  miniplug install
  miniplug load

For more information, visit: https://github.com/yourusername/miniplug
EOF
            ;;

        *)
            if [[ -z "$cmd" ]] || [[ "$cmd" == "" ]]; then
                echo "Miniplug v$MINIPLUG_VERSION"
                echo "Run 'miniplug help' for usage"
                return 0
            else
                __miniplug_error "Unknown command: $cmd"
                echo "Run 'miniplug help' for usage"
                return 1
            fi
            ;;
    esac
}

# ============================================================================
# Auto-initialization
# ============================================================================

function __miniplug_auto_init() {
    __miniplug_debug "Auto-initializing Miniplug..."

    # Load rc file
    if __miniplug_load_rcfile; then
        # Check if auto-load is enabled
        if [[ "$MINIPLUG_AUTO_LOAD" != "0" ]] && [[ ${#MINIPLUG_PLUGINS[@]} -gt 0 ]]; then
            __miniplug_debug "Auto-loading plugins..."
            __miniplug_load
        fi
    else
        __miniplug_debug "No rc file found, skipping auto-load"
    fi
}

# ============================================================================
# Initialize
# ============================================================================

# Run auto-initialization if sourced
if [[ -n "$ZSH_VERSION" ]] && [[ "$ZSH_EVAL_CONTEXT" =~ "toplevel" ]]; then
    __miniplug_auto_init
fi

# ============================================================================
# Completion
# ============================================================================

# Simple completion for miniplug command
if [[ -n "$ZSH_VERSION" ]]; then
    compdef _miniplug miniplug 2>/dev/null || true

    function _miniplug() {
        local -a commands
        commands=(
            'plugin:Manage plugins'
            'theme:Set the theme'
            'install:Install all plugins'
            'update:Update all plugins'
            'uninstall:Uninstall a plugin'
            'load:Load all plugins'
            'reload:Reload all plugins'
            'status:Show current status'
            'version:Show version'
            'help:Show help'
        )
        _describe 'command' commands
    }
fi

# ============================================================================
# End of miniplug.plugin.zsh
# ============================================================================