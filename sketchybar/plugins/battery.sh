#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

BATT_INFO="$(pmset -g batt 2>/dev/null)"
PERCENTAGE="$(printf '%s\n' "$BATT_INFO" | grep -Eo '[0-9]+%' | head -n 1 | tr -d '%')"
CHARGING="$(printf '%s\n' "$BATT_INFO" | grep -i 'AC Power' || true)"

[ -z "$PERCENTAGE" ] && exit 0

COLOR="$GREEN"
if [ -n "$CHARGING" ]; then
  ICON="$ICON_BATT_CHARGING"
  COLOR="$TEAL"
else
  if [ "$PERCENTAGE" -ge 90 ]; then
    ICON="$ICON_BATT_100"
    COLOR="$GREEN"
  elif [ "$PERCENTAGE" -ge 65 ]; then
    ICON="$ICON_BATT_75"
    COLOR="$GREEN"
  elif [ "$PERCENTAGE" -ge 40 ]; then
    ICON="$ICON_BATT_50"
    COLOR="$YELLOW"
  elif [ "$PERCENTAGE" -ge 20 ]; then
    ICON="$ICON_BATT_25"
    COLOR="$PEACH"
  else
    ICON="$ICON_BATT_0"
    COLOR="$RED"
  fi
fi

sketchybar --set battery \
  icon="$ICON" \
  icon.color="$COLOR" \
  label="${PERCENTAGE}%"
