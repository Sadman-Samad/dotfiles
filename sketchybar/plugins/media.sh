#!/usr/bin/env bash
# Media / Now Playing plugin: uses SketchyBar media_change + Music/Spotify AppleScript fallback
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

# Handle click toggle (Play/Pause)
if [ "${1:-}" = "toggle" ]; then
  if pgrep -x "Spotify" >/dev/null 2>&1; then
    osascript -e 'tell application "Spotify" to playpause' 2>/dev/null
  elif pgrep -x "Music" >/dev/null 2>&1; then
    osascript -e 'tell application "Music" to playpause' 2>/dev/null
  fi
  sleep 0.2
fi

STATE=""
TITLE=""
ARTIST=""

# 1. Native SketchyBar media_change JSON payload (when available)
if [ "${SENDER:-}" = "media_change" ] && [ -n "${INFO:-}" ]; then
  PARSED="$(printf '%s' "$INFO" | /usr/bin/python3 -c '
import sys, json
try:
    d = json.load(sys.stdin)
    print(d.get("state", ""))
    print(d.get("title", ""))
    print(d.get("artist", ""))
except Exception:
    pass
' 2>/dev/null)"
  STATE="$(printf '%s\n' "$PARSED" | sed -n '1p')"
  TITLE="$(printf '%s\n' "$PARSED" | sed -n '2p')"
  ARTIST="$(printf '%s\n' "$PARSED" | sed -n '3p')"
fi

# 2. Fallback: query Spotify if already running
if [ -z "$TITLE" ] && pgrep -x "Spotify" >/dev/null 2>&1; then
  SP_STATE="$(osascript -e 'tell application "Spotify" to player state as string' 2>/dev/null)"
  if [ "$SP_STATE" = "playing" ] || [ "$SP_STATE" = "paused" ]; then
    STATE="$SP_STATE"
    TITLE="$(osascript -e 'tell application "Spotify" to name of current track as string' 2>/dev/null)"
    ARTIST="$(osascript -e 'tell application "Spotify" to artist of current track as string' 2>/dev/null)"
  fi
fi

# 3. Fallback: query Apple Music if already running
if [ -z "$TITLE" ] && pgrep -x "Music" >/dev/null 2>&1; then
  AM_STATE="$(osascript -e 'tell application "Music" to player state as string' 2>/dev/null)"
  if [ "$AM_STATE" = "playing" ] || [ "$AM_STATE" = "paused" ]; then
    STATE="$AM_STATE"
    TITLE="$(osascript -e 'tell application "Music" to name of current track as string' 2>/dev/null)"
    ARTIST="$(osascript -e 'tell application "Music" to artist of current track as string' 2>/dev/null)"
  fi
fi

if [ "$STATE" = "playing" ] && [ -n "$TITLE" ]; then
  LABEL="$TITLE"
  [ -n "$ARTIST" ] && LABEL="$ARTIST — $TITLE"
  sketchybar --set media \
    drawing=on \
    icon="$ICON_MEDIA_PLAY" \
    icon.color="$PINK" \
    label="$LABEL" \
    label.color="$TEXT"
elif [ "$STATE" = "paused" ] && [ -n "$TITLE" ]; then
  LABEL="$TITLE"
  [ -n "$ARTIST" ] && LABEL="$ARTIST — $TITLE"
  sketchybar --set media \
    drawing=on \
    icon="$ICON_MEDIA_PAUSE" \
    icon.color="$SUBTEXT0" \
    label="$LABEL" \
    label.color="$SUBTEXT0"
else
  sketchybar --set media drawing=off
fi
