#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"

MODE="$(/opt/homebrew/bin/aerospace list-modes --current 2>/dev/null | tr -d '[:space:]')"

if [ -z "$MODE" ] || [ "$MODE" = "main" ]; then
  sketchybar --set aerospace_mode drawing=off
else
  UPPER="$(printf '%s' "$MODE" | tr '[:lower:]' '[:upper:]')"
  sketchybar --set aerospace_mode \
    drawing=on \
    label="$UPPER" \
    background.color="$PEACH"
fi
