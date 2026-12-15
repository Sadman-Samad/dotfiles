#!/usr/bin/env bash
# Nerd Font v3 glyphs (JetBrainsMono Nerd Font Propo)

export ICON_APPLE=""
export ICON_MODE="󰘳"
export ICON_CLOCK="󰃭"
export ICON_CPU=""
export ICON_MEMORY="󰍛"
export ICON_DISK="󰋊"
export ICON_WIFI_ON="󰖩"
export ICON_WIFI_OFF="󰖪"
export ICON_VOL_HIGH="󰕾"
export ICON_VOL_MED="󰖀"
export ICON_VOL_LOW="󰕿"
export ICON_VOL_MUTE="󰖁"
export ICON_BATT_CHARGING="󰂄"
export ICON_BATT_100="󰁹"
export ICON_BATT_75="󰂁"
export ICON_BATT_50="󰁾"
export ICON_BATT_25="󰁼"
export ICON_BATT_0="󰂃"
export ICON_MEDIA_PLAY="󰎈"
export ICON_MEDIA_PAUSE="󰏤"
export ICON_UPDATES="󰚰"

# Map macOS app name (case-insensitive) to a crisp Nerd Font icon
app_icon() {
  local app
  app="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  case "$app" in
    ghostty|kitty|alacritty|terminal|iterm2|wezterm) echo "" ;;
    "google chrome"|chrome) echo "" ;;
    lian|chromium|"brave browser"|brave|arc|vivaldi) echo "󰖟" ;;
    safari) echo "󰀹" ;;
    firefox|zen*) echo "󰈹" ;;
    finder) echo "󰀶" ;;
    code|"visual studio code"|cursor|zed|windsurf) echo "󰨞" ;;
    neovim|nvim|vim|macvim) echo "" ;;
    xcode|"android studio") echo "󰀵" ;;
    spotify) echo "" ;;
    music|"apple music") echo "󰎈" ;;
    slack) echo "󰒱" ;;
    discord) echo "󰙯" ;;
    telegram) echo "" ;;
    whatsapp) echo "󰖣" ;;
    messages) echo "󰍡" ;;
    mail|spark|thunderbird) echo "󰇮" ;;
    calendar) echo "󰃭" ;;
    notes|obsidian|notion) echo "󰠮" ;;
    onlyoffice*|pages|numbers|keynote|preview) echo "󰈙" ;;
    docker*|"orbstack") echo "" ;;
    postman|insomnia|bruno) echo "󰖟" ;;
    figma) echo "󰟪" ;;
    "system settings"|"system preferences") echo "󰒓" ;;
    "activity monitor") echo "󰨇" ;;
    *) echo "󰣆" ;;
  esac
}
