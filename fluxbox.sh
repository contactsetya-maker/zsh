#!/bin/bash
# setup.sh - Complete Fluxbox + Alacritty + Qutebrowser setup
# Run: chmod +x setup.sh && ./setup.sh

set -e  # Exit on error

# ----- COLORS -----
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# ----- FUNCTIONS -----
print_status() {
    echo -e "${BLUE}[*]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[+]${NC} $1"
}

print_error() {
    echo -e "${RED}[-]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

# ----- DETECT DISTRO -----
detect_distro() {
    if [ -f /etc/os-release ]; then
        . /etc/os-release
        DISTRO=$ID
    else
        print_error "Cannot detect distro"
        exit 1
    fi
}

# ----- INSTALL PACKAGES -----
install_packages() {
    print_status "Installing required packages..."
    
    case $DISTRO in
        ubuntu|debian|pop)
            sudo apt update
            sudo apt install -y \
                fluxbox alacritty feh picom polybar \
                xdotool x11-utils xinput \
                flameshot scrot pavucontrol \
                thunar dunst volumeicon-alsa \
                fonts-jetbrains-mono fonts-noto \
                git curl wget python3-pip \
                qt5-qmake qtbase5-dev qtbase5-dev-tools \
                libqt5core5a libqt5gui5 libqt5widgets5 \
                libqt5network5 libqt5webkit5 \
                python3-pyqt5 python3-pyqt5.qtwebkit \
                python3-pygments python3-yaml \
                python3-jinja2 python3-markdown \
                libgl1-mesa-glx libxcb-xinerama0 \
                libxcb-icccm4 libxcb-image0 \
                libxcb-keysyms1 libxcb-randr0 \
                libxcb-render-util0 libxcb-shape0 \
                libxcb-xfixes0 libxcb-xkb1 \
                libxkbcommon-x11-0
            
            # Install qutebrowser via pip (more up-to-date)
            pip3 install --user qutebrowser
            ;;
            
        arch|manjaro)
            sudo pacman -S --needed \
                fluxbox alacritty feh picom polybar \
                xdotool xorg-xrandr xinput \
                flameshot scrot pavucontrol \
                thunar dunst volumeicon \
                ttf-jetbrains-mono noto-fonts \
                git curl wget python-pip \
                qt5-base qt5-webengine qt5-tools \
                python-pyqt5 python-pyqt5-webengine \
                python-pygments python-yaml \
                python-jinja2 python-markdown \
                libxcb xcb-util-keysyms \
                xcb-util-cursor xcb-util-wm
            
            # Install qutebrowser
            sudo pacman -S --needed qutebrowser
            ;;
            
        fedora)
            sudo dnf install -y \
                fluxbox alacritty feh picom polybar \
                xdotool xrandr xinput \
                flameshot scrot pavucontrol \
                thunar dunst volumeicon \
                jetbrains-mono-fonts google-noto-fonts \
                git curl wget python3-pip \
                qt5-qtbase qt5-qtbase-devel \
                qt5-qtwebengine qt5-qtwebengine-devel \
                python3-qt5 python3-qt5-webengine \
                python3-pygments python3-pyyaml \
                python3-jinja2 python3-markdown \
                libxcb xcb-util-keysyms \
                xcb-util-cursor xcb-util-wm
            
            # Install qutebrowser via pip
            pip3 install --user qutebrowser
            ;;
            
        *)
            print_warning "Unsupported distro: $DISTRO"
            print_warning "Please install packages manually"
            print_warning "Required: qutebrowser, qt5, python3-pyqt5-webengine"
            ;;
    esac
    
    print_success "Packages installed"
}

# ----- CREATE DIRECTORIES -----
create_dirs() {
    print_status "Creating directories..."
    
    mkdir -p ~/.config/alacritty
    mkdir -p ~/.config/polybar/scripts
    mkdir -p ~/.config/picom
    mkdir -p ~/.config/qutebrowser
    mkdir -p ~/.fluxbox
    mkdir -p ~/Pictures/wallpapers
    mkdir -p ~/.local/bin
    mkdir -p ~/.local/share/qutebrowser
    
    print_success "Directories created"
}

# ----- CONFIGURE QUTEBROWSER -----
configure_qutebrowser() {
    print_status "Configuring Qutebrowser..."
    
    # Main config
    cat > ~/.config/qutebrowser/config.py << 'EOF'
# ~/.config/qutebrowser/config.py
# Qutebrowser config for Fluxbox + Alacritty setup

import os

# ----- APPEARANCE -----
# Nord theme colors
colors = {
    'background': '#2e3440',
    'foreground': '#d8dee9',
    'selection': '#88c0d0',
    'comment': '#4c566a',
    'red': '#bf616a',
    'orange': '#d08770',
    'yellow': '#ebcb8b',
    'green': '#a3be8c',
    'purple': '#b48ead',
    'cyan': '#88c0d0',
    'blue': '#81a1c1',
    'dark': '#3b4252',
}

# Window
c.window.title_format = '{perc}{title} - Qutebrowser'
c.window.hide_wayland_decoration = True

# Tabs
c.tabs.position = 'top'
c.tabs.indicator.width = 1
c.tabs.padding = {'top': 6, 'bottom': 6, 'left': 4, 'right': 4}
c.tabs.show = 'switching'
c.tabs.title_format = '{index}: {title}'
c.tabs.last_close = 'close'

# Colors - Tabs
c.colors.tabs.bar.bg = colors['background']
c.colors.tabs.odd.fg = colors['foreground']
c.colors.tabs.odd.bg = colors['dark']
c.colors.tabs.even.fg = colors['foreground']
c.colors.tabs.even.bg = colors['dark']
c.colors.tabs.selected.odd.fg = colors['background']
c.colors.tabs.selected.odd.bg = colors['cyan']
c.colors.tabs.selected.even.fg = colors['background']
c.colors.tabs.selected.even.bg = colors['cyan']
c.colors.tabs.indicator.start = colors['blue']
c.colors.tabs.indicator.stop = colors['purple']

# Colors - Statusbar
c.colors.statusbar.normal.fg = colors['foreground']
c.colors.statusbar.normal.bg = colors['background']
c.colors.statusbar.insert.fg = colors['background']
c.colors.statusbar.insert.bg = colors['green']
c.colors.statusbar.passthrough.fg = colors['background']
c.colors.statusbar.passthrough.bg = colors['yellow']
c.colors.statusbar.command.fg = colors['foreground']
c.colors.statusbar.command.bg = colors['background']
c.colors.statusbar.command.privileged.fg = colors['red']
c.colors.statusbar.caret.fg = colors['background']
c.colors.statusbar.caret.bg = colors['purple']
c.colors.statusbar.url.fg = colors['cyan']
c.colors.statusbar.url.hover.fg = colors['blue']
c.colors.statusbar.url.success.http.fg = colors['green']
c.colors.statusbar.url.success.https.fg = colors['green']
c.colors.statusbar.url.warn.fg = colors['yellow']
c.colors.statusbar.url.error.fg = colors['red']

# Colors - Completion
c.colors.completion.fg = colors['foreground']
c.colors.completion.bg = colors['background']
c.colors.completion.odd.bg = colors['dark']
c.colors.completion.even.bg = colors['background']
c.colors.completion.match.fg = colors['cyan']
c.colors.completion.selected.fg = colors['background']
c.colors.completion.selected.bg = colors['blue']
c.colors.completion.category.fg = colors['cyan']
c.colors.completion.category.bg = colors['dark']

# Colors - Downloads
c.colors.downloads.bar.bg = colors['background']
c.colors.downloads.start.bg = colors['blue']
c.colors.downloads.start.fg = colors['background']
c.colors.downloads.stop.bg = colors['green']
c.colors.downloads.stop.fg = colors['background']
c.colors.downloads.error.bg = colors['red']
c.colors.downloads.error.fg = colors['background']

# Colors - Messages
c.colors.messages.error.bg = colors['red']
c.colors.messages.error.fg = colors['background']
c.colors.messages.info.bg = colors['background']
c.colors.messages.info.fg = colors['foreground']
c.colors.messages.warning.bg = colors['yellow']
c.colors.messages.warning.fg = colors['background']

# ----- BROWSING -----
c.url.default_page = 'https://duckduckgo.com/'
c.url.start_pages = 'https://duckduckgo.com/'
c.url.searchengines = {
    'DEFAULT': 'https://duckduckgo.com/?q={}',
    'g': 'https://google.com/search?q={}',
    'gh': 'https://github.com/search?q={}',
    'yt': 'https://youtube.com/results?search_query={}',
    'w': 'https://en.wikipedia.org/wiki/{}',
    'r': 'https://reddit.com/r/{}',
    'aw': 'https://wiki.archlinux.org/index.php?search={}',
}

# Content
c.content.javascript.enabled = True
c.content.javascript.log = ['error']
c.content.images = True
c.content.plugins = False
c.content.cookies.store = True
c.content.blocking.method = 'both'
c.content.blocking.adblock.lists = [
    'https://easylist.to/easylist/easylist.txt',
    'https://easylist.to/easylist/easyprivacy.txt',
    'https://easylist.to/easylist/fanboy-annoyance.txt',
]

# ----- KEYBINDINGS -----
# Vim-like keys
config.bind('J', 'tab-next')
config.bind('K', 'tab-prev')
config.bind('D', 'tab-close')
config.bind('U', 'tab-close -o')
config.bind('<Ctrl+h>', 'back')
config.bind('<Ctrl+l>', 'forward')
config.bind('<Ctrl+j>', 'scroll down')
config.bind('<Ctrl+k>', 'scroll up')
config.bind('gd', 'download')
config.bind('gw', 'yank inline {url}')
config.bind('yy', 'yank')

# Qutebrowser commands
config.bind(',m', 'spawn --userscript tab-mute')
config.bind(',v', 'spawn mpv {url}')
config.bind(',y', 'spawn --userscript youtube-dl {url}')

# ----- DOWNLOADS -----
c.downloads.location.directory = '~/Downloads'
c.downloads.location.prompt = False
c.downloads.remove_finished = 1000

# ----- HISTORY -----
c.completion.height = 300
c.completion.scrollbar.width = 6
c.completion.cmd_history_max_items = 1000
c.completion.web_history.max_items = 10000

# ----- SCROLLING -----
c.scrolling.bar = 'overlay'
c.scrolling.smooth = True

# ----- FONTS -----
c.fonts.tabs = '12pt "JetBrainsMono Nerd Font"'
c.fonts.statusbar = '12pt "JetBrainsMono Nerd Font"'
c.fonts.completion.entry = '12pt "JetBrainsMono Nerd Font"'
c.fonts.completion.category = 'bold 12pt "JetBrainsMono Nerd Font"'
c.fonts.debug_console = '12pt "JetBrainsMono Nerd Font"'
c.fonts.downloads = '12pt "JetBrainsMono Nerd Font"'
c.fonts.hints = 'bold 12pt "JetBrainsMono Nerd Font"'
c.fonts.prompts = '12pt "JetBrainsMono Nerd Font"'

# ----- WEBENGINE SETTINGS -----
c.qt.args = ['--enable-features=UseOzonePlatform', '--ozone-platform=wayland']  # For Wayland
# c.qt.args = ['--disable-gpu']  # If you have GPU issues

# ----- USERSCHRIPTS -----
# Create userscripts directory
os.makedirs(os.path.expanduser('~/.local/share/qutebrowser/userscripts'), exist_ok=True)

# ----- AUTO COMMANDS -----
# Set dark theme for websites
config.set('colors.webpage.darkmode.enabled', True)
config.set('colors.webpage.darkmode.algorithm', 'lightness-cielab')
config.set('colors.webpage.darkmode.contrast', 0.0)
config.set('colors.webpage.darkmode.policy.page', 'smart')
config.set('colors.webpage.darkmode.threshold.text', 200)
config.set('colors.webpage.darkmode.threshold.background', 200)

print("Qutebrowser configured with Nord theme!")
EOF

    # Create userscript for muting tabs
    mkdir -p ~/.local/share/qutebrowser/userscripts
    cat > ~/.local/share/qutebrowser/userscripts/tab-mute << 'EOF'
#!/bin/bash
# Userscript to mute/unmute current tab
qutebrowser --command "set content.audio.muted $(qutebrowser --command "config-get content.audio.muted" | grep -q "False" && echo "True" || echo "False")"
EOF
    chmod +x ~/.local/share/qutebrowser/userscripts/tab-mute
    
    print_success "Qutebrowser configured"
}

# ----- CONFIGURE FLUXBOX -----
configure_fluxbox() {
    print_status "Configuring Fluxbox..."
    
    # Create startup file
    cat > ~/.fluxbox/startup << 'EOF'
#!/bin/sh
# ~/.fluxbox/startup

# Set wallpaper
feh --bg-scale ~/Pictures/wallpapers/default.jpg &

# Compositor
picom --config ~/.config/picom/picom.conf -b &

# System tray
nm-applet &
volumeicon &
dunst &

# Polybar
~/.config/polybar/launch.sh &

# Start Alacritty on workspace 1
alacritty &

# Start Qutebrowser on workspace 2
sleep 1 && qutebrowser &

exec fluxbox
EOF
    chmod +x ~/.fluxbox/startup

    # Create init file
    cat > ~/.fluxbox/init << 'EOF'
# ~/.fluxbox/init
session.screen0.workspaces: 4
session.screen0.workspaceNames: 1:Main,2:Web,3:Files,4:Mon
session.screen0.tab.placement: TopLeft
session.screen0.focusModel: SloppyFocus
session.screen0.windowPlacement: RowSmartPlacement
session.screen0.fullMaximization: true
session.screen0.allowWindowTransparency: true
session.styleFile: ~/.fluxbox/styles/default
EOF

    # Create keys file
    cat > ~/.fluxbox/keys << 'EOF'
# ~/.fluxbox/keys
# Mod4 = Super (Windows key), Mod1 = Alt

# Launch Alacritty
Mod4 Return   :Exec alacritty
Mod1 t        :Exec alacritty --title dropdown

# Launch Qutebrowser
Mod4 b        :Exec qutebrowser
Mod4 Shift b  :Exec qutebrowser --target window

# Workspace navigation
Mod4 1        :Workspace 1
Mod4 2        :Workspace 2
Mod4 3        :Workspace 3
Mod4 4        :Workspace 4
Mod4 Right    :NextWorkspace
Mod4 Left     :PrevWorkspace

# Window management
Mod4 f        :Fullscreen
Mod4 x        :Close
Mod4 m        :Maximize
Mod4 space    :SendToNextWorkspace
Mod4 Tab      :NextWindow
Mod4 Shift Tab :PrevWindow

# Launch apps
Mod4 e        :Exec thunar
Mod4 p        :Exec pavucontrol
Mod4 d        :Exec dropdown

# Screenshot
Print         :Exec flameshot gui
Mod4 s        :Exec scrot -d 2 ~/Pictures/screenshot-%Y%m%d-%H%M%S.png

# Reload config
Mod4 Shift r  :ReloadConfig
EOF

    # Create apps file (window rules)
    cat > ~/.fluxbox/apps << 'EOF'
# ~/.fluxbox/apps

[app] (name=Alacritty)
  [Dimensions]  {80% 80%}
  [Position]    (WINCENTER)
  [Workspace]   {1}
  [Deco]        {NORMAL}
[end]

[app] (title=dropdown)
  [Dimensions]  {100% 40%}
  [Position]    (TOPLEFT)
  [Sticky]      {yes}
  [Layer]       {12}
  [Deco]        {NONE}
  [FocusHidden] {yes}
[end]

[app] (class=qutebrowser)
  [Dimensions]  {90% 90%}
  [Position]    (WINCENTER)
  [Workspace]   {2}
  [Maximized]   {yes}
[end]

[app] (class=Thunar)
  [Dimensions]  {70% 80%}
  [Position]    (WINCENTER)
  [Workspace]   {3}
[end]

[app] (title=htop)
  [Dimensions]  {50% 100%}
  [Position]    (TOPLEFT)
  [Workspace]   {4}
  [Deco]        {NONE}
[end]

[app] (title=btm)
  [Dimensions]  {50% 100%}
  [Position]    (TOPRIGHT)
  [Workspace]   {4}
  [Deco]        {NONE}
[end]
EOF
    
    print_success "Fluxbox configured"
}

# ----- CONFIGURE ALACRITTY -----
configure_alacritty() {
    print_status "Configuring Alacritty..."
    
    cat > ~/.config/alacritty/alacritty.toml << 'EOF'
# ~/.config/alacritty/alacritty.toml
# Nord theme

[window]
opacity = 0.85
blur = true
decorations = "buttonless"
dimensions = { columns = 100, lines = 28 }
padding = { x = 10, y = 10 }

[scrolling]
history = 10000

[font]
size = 12

[font.normal]
family = "JetBrainsMono Nerd Font"
style = "Regular"

[font.bold]
family = "JetBrainsMono Nerd Font"
style = "Bold"

[font.italic]
family = "JetBrainsMono Nerd Font"
style = "Italic"

[colors.primary]
background = "#2e3440"
foreground = "#d8dee9"

[colors.normal]
black = "#3b4252"
red = "#bf616a"
green = "#a3be8c"
yellow = "#ebcb8b"
blue = "#81a1c1"
magenta = "#b48ead"
cyan = "#88c0d0"
white = "#e5e9f0"

[colors.bright]
black = "#4c566a"
red = "#bf616a"
green = "#a3be8c"
yellow = "#ebcb8b"
blue = "#81a1c1"
magenta = "#b48ead"
cyan = "#8fbcbb"
white = "#eceff4"

[cursor]
style = "Beam"
blinking = "On"

[bell]
color = "#ebcb8b"

[hints]
enabled = [
    { regex = "(https:|http:)[^\u0000-\u001F\u007F-\u009F<>\"\\s{-}\\^⟨⟩`]+",
      command = "xdg-open" }
]
EOF
    
    print_success "Alacritty configured"
}

# ----- CONFIGURE POLYBAR -----
configure_polybar() {
    print_status "Configuring Polybar..."
    
    # Main config
    cat > ~/.config/polybar/config.ini << 'EOF'
[colors]
background = #2e3440
background-alt = #3b4252
foreground = #d8dee9
primary = #88c0d0
secondary = #81a1c1
alert = #bf616a
warning = #ebcb8b

[bar/main]
monitor = ${env:MONITOR:}
width = 100%
height = 28
background = ${colors.background}
foreground = ${colors.foreground}
border-color = ${colors.background-alt}
border-size = 1
padding = 2
font-0 = "JetBrainsMono Nerd Font:size=11;2"
font-1 = "Noto Sans:size=10;2"

modules-left = fluxbox-workspaces
modules-center = 
modules-right = cpu memory pulseaudio network battery date sysmenu

[module/fluxbox-workspaces]
type = custom/script
exec = ~/.config/polybar/scripts/fluxbox-workspaces.sh
tail = true
click-left = fluxbox-remote "Workspace 1"
click-middle = fluxbox-remote "Workspace 2"
click-right = fluxbox-remote "Workspace 3"
scroll-up = fluxbox-remote "NextWorkspace"
scroll-down = fluxbox-remote "PrevWorkspace"

[module/cpu]
type = internal/cpu
interval = 1
format-prefix = " "
label = %percentage:2%%

[module/memory]
type = internal/memory
interval = 2
format-prefix = " "
label = %used:2%%

[module/pulseaudio]
type = internal/pulseaudio
format-volume = "  %percentage%%"
format-muted = "  muted"
click-left = pavucontrol
scroll-up = pactl set-sink-volume @DEFAULT_SINK@ +5%
scroll-down = pactl set-sink-volume @DEFAULT_SINK@ -5%

[module/network]
type = internal/network
interface = wlan0
interval = 3
format-connected = "  %essid%"
format-disconnected = "  offline"
click-left = nm-applet

[module/battery]
type = internal/battery
battery = BAT0
adapter = AC
format-charging = "  %percentage%%"
format-full = "  %percentage%%"
format-discharging = "  %percentage%%"

[module/date]
type = internal/date
interval = 60
date = "%a %b %d"
time = "%H:%M"
format = "  <label>"
label = %date% %time%
click-left = gsimplecal

[module/sysmenu]
type = custom/menu
expand-right = true
menu-0-0 = "  Lock" : "slock &"
menu-0-1 = "  Exit" : "fluxbox-remote Exit"
menu-0-2 = "  Restart" : "fluxbox-remote Restart"
menu-0-3 = "  Reconfigure" : "fluxbox-remote Reconfigure"
menu-0-4 = "  Terminal" : "alacritty &"
menu-0-5 = "  Browser" : "qutebrowser &"
menu-0-6 = "  Files" : "thunar &"
EOF

    # Workspace script
    cat > ~/.config/polybar/scripts/fluxbox-workspaces.sh << 'EOF'
#!/bin/sh
CURRENT=$(fluxbox-remote workspace)
NAMES=$(fluxbox-remote "workspaceNames")
IFS=' ' read -ra WORKSPACES <<< "$NAMES"
OUTPUT=""
for i in "${!WORKSPACES[@]}"; do
    NUM=$((i+1))
    NAME="${WORKSPACES[i]}"
    if [ "$NUM" = "$CURRENT" ]; then
        OUTPUT="$OUTPUT%{B#88c0d0}%{F#2e3440} $NAME %{B- F-}"
    else
        OUTPUT="$OUTPUT $NAME "
    fi
done
echo "$OUTPUT"
EOF
    chmod +x ~/.config/polybar/scripts/fluxbox-workspaces.sh

    # Launch script
    cat > ~/.config/polybar/launch.sh << 'EOF'
#!/bin/sh
killall -q polybar
while pgrep -x polybar >/dev/null; do sleep 1; done
if type "xrandr" > /dev/null; then
    for m in $(xrandr --query | grep " connected" | cut -d" " -f1); do
        MONITOR=$m polybar --reload main &
    done
else
    polybar main &
fi
EOF
    chmod +x ~/.config/polybar/launch.sh
    
    print_success "Polybar configured"
}

# ----- CONFIGURE PICOM -----
configure_picom() {
    print_status "Configuring Picom..."
    
    cat > ~/.config/picom/picom.conf << 'EOF'
# ~/.config/picom/picom.conf
backend = "glx"
vsync = true

shadow = true
shadow-radius = 7
shadow-offset-x = -7
shadow-offset-y = -7
shadow-opacity = 0.5

inactive-dim = 0.0
inactive-opacity = 0.9

menu-opacity = 0.9
frame-opacity = 0.9

fading = true
fade-delta = 4
fade-in-step = 0.03
fade-out-step = 0.03

opacity-rule = [
    "80:class_g = 'Alacritty'",
    "90:class_g = 'qutebrowser'",
    "90:class_g = 'firefox'"
]
EOF
    
    print_success "Picom configured"
}

# ----- CREATE STARTX.SH -----
create_startx() {
    print_status "Creating startx.sh..."
    
    cat > ~/.startx.sh << 'EOF'
#!/bin/sh
# ~/.startx.sh

export TERMINAL="alacritty"
export BROWSER="qutebrowser"
export EDITOR="nvim"

# Keyboard
setxkbmap us -option caps:swapescape

# Monitor setup (adjust to your monitors)
PRIMARY="eDP-1"
SECONDARY="HDMI-1"

if xrandr | grep -q "$SECONDARY connected"; then
    xrandr --output $PRIMARY --auto --output $SECONDARY --auto --right-of $PRIMARY
else
    xrandr --output $PRIMARY --auto
fi

# Start Fluxbox
exec fluxbox
EOF
    chmod +x ~/.startx.sh
    
    print_success "startx.sh created"
}

# ----- DOWNLOAD WALLPAPER -----
download_wallpaper() {
    print_status "Downloading default wallpaper..."
    
    WALLPAPER_DIR=~/Pictures/wallpapers
    mkdir -p "$WALLPAPER_DIR"
    
    # Download a nice Nord-themed wallpaper
    curl -s -o "$WALLPAPER_DIR/default.jpg" \
        "https://raw.githubusercontent.com/adi1090x/files/master/wallpapers/nord/1.jpg" \
        || print_warning "Could not download wallpaper, please add one manually"
    
    print_success "Wallpaper downloaded"
}

# ----- CREATE ALIASES -----
create_aliases() {
    print_status "Adding aliases to ~/.bashrc..."
    
    cat >> ~/.bashrc << 'EOF'

# Fluxbox aliases
alias startx='startx ~/.startx.sh'
alias fb-reload='fluxbox-remote Reconfigure'
alias fb-restart='fluxbox-remote Restart'
alias fb-exit='fluxbox-remote Exit'
alias fb-workspaces='fluxbox-remote workspaceNames'

# Qutebrowser aliases
alias qb='qutebrowser'
alias qbt='qutebrowser --target window'
EOF
    
    print_success "Aliases added"
}

# ----- FINAL MESSAGES -----
print_summary() {
    echo ""
    echo "========================================"
    print_success "Setup complete!"
    echo "========================================"
    echo ""
    echo "📌 To start Fluxbox:"
    echo "   startx ~/.startx.sh"
    echo ""
    echo "📌 Or add to ~/.bash_profile for auto-start:"
    echo "   if [ -z \"\$DISPLAY\" ] && [ \"\$(tty)\" = \"/dev/tty1\" ]; then"
    echo "       startx ~/.startx.sh"
    echo "   fi"
    echo ""
    echo "📌 Keybindings:"
    echo "   Super+Return  - Open Alacritty"
    echo "   Super+b       - Open Qutebrowser"
    echo "   Super+Shift+b - Open Qutebrowser (new window)"
    echo "   Super+1-4     - Switch workspaces"
    echo "   Super+f       - Fullscreen"
    echo "   Super+x       - Close window"
    echo "   Alt+t         - Dropdown terminal"
    echo ""
    echo "📌 Qutebrowser shortcuts:"
    echo "   J/K           - Next/Previous tab"
    echo "   D             - Close tab"
    echo "   Ctrl+h/l      - Back/Forward"
    echo "   yy            - Yank URL"
    echo "   ,v            - Open video in mpv"
    echo "   o             - Open URL"
    echo "   /             - Find on page"
    echo ""
    echo "📌 Files:"
    echo "   ~/.fluxbox/           - Fluxbox config"
    echo "   ~/.config/alacritty/  - Alacritty config"
    echo "   ~/.config/polybar/    - Polybar config"
    echo "   ~/.config/qutebrowser/ - Qutebrowser config"
    echo ""
    echo "📌 Recommended: Install Nerd Fonts"
    echo "   https://www.nerdfonts.com/font-downloads"
    echo ""
    print_warning "You may need to log out and back in for aliases to work"
    echo "========================================"
}

# ----- MAIN -----
main() {
    echo "========================================"
    echo "  Fluxbox + Alacritty + Qutebrowser Setup"
    echo "========================================"
    echo ""
    
    detect_distro
    install_packages
    create_dirs
    configure_qutebrowser
    configure_fluxbox
    configure_alacritty
    configure_polybar
    configure_picom
    create_startx
    download_wallpaper
    create_aliases
    print_summary
}

# Run main
main