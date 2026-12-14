#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

# Handle click mute toggle or scroll wheel adjustment
if [ "${1:-}" = "toggle" ]; then
  MUTED="$(osascript -e 'output muted of (get volume settings)' 2>/dev/null)"
  if [ "$MUTED" = "true" ]; then
    osascript -e 'set volume without output muted' 2>/dev/null
  else
    osascript -e 'set volume with output muted' 2>/dev/null
  fi
elif [ "${SENDER:-}" = "mouse.scrolled" ] && [ -n "${SCROLL_DELTA:-}" ]; then
  CUR="$(osascript -e 'output volume of (get volume settings)' 2>/dev/null)"
  CUR="${CUR:-50}"
  STEP=$((SCROLL_DELTA * 3))
  NEXT=$((CUR + STEP))
  [ "$NEXT" -lt 0 ] && NEXT=0
  [ "$NEXT" -gt 100 ] && NEXT=100
  osascript -e "set volume output volume $NEXT" 2>/dev/null
fi

if [ "${SENDER:-}" = "volume_change" ] && [ -n "${INFO:-}" ]; then
  VOL="$INFO"
  MUTED="false"
  [ "$VOL" -eq 0 ] 2>/dev/null && MUTED="true"
else
  VOL="$(osascript -e 'output volume of (get volume settings)' 2>/dev/null)"
  MUTED="$(osascript -e 'output muted of (get volume settings)' 2>/dev/null)"
fi

VOL="${VOL:-0}"

if [ "$MUTED" = "true" ] || [ "$VOL" -eq 0 ] 2>/dev/null; then
  ICON="$ICON_VOL_MUTE"
  COLOR="$OVERLAY0"
  LABEL="Mute"
elif [ "$VOL" -ge 60 ]; then
  ICON="$ICON_VOL_HIGH"
  COLOR="$YELLOW"
  LABEL="${VOL}%"
elif [ "$VOL" -ge 30 ]; then
  ICON="$ICON_VOL_MED"
  COLOR="$YELLOW"
  LABEL="${VOL}%"
else
  ICON="$ICON_VOL_LOW"
  COLOR="$YELLOW"
  LABEL="${VOL}%"
fi

sketchybar --set volume icon="$ICON" icon.color="$COLOR" label="$LABEL"
