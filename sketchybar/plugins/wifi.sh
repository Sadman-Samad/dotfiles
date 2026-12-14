#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

WIFI_DEV="en0"
IP_ADDR="$(ipconfig getifaddr "$WIFI_DEV" 2>/dev/null || true)"
SSID="$(ipconfig getsummary "$WIFI_DEV" 2>/dev/null | awk -F' : ' '/^[[:space:]]*SSID : /{print $2; exit}' || true)"

if [ -n "$IP_ADDR" ]; then
  if [ -n "$SSID" ] && [ "$SSID" != "<redacted>" ]; then
    LABEL="$SSID"
  else
    LABEL="Wi-Fi"
  fi
  sketchybar \
    --set wifi icon="$ICON_WIFI_ON" icon.color="$TEAL" label="$LABEL" label.color="$TEXT" \
    --set wifi.ip label="IP: $IP_ADDR"
else
  sketchybar \
    --set wifi icon="$ICON_WIFI_OFF" icon.color="$RED" label="Off" label.color="$SUBTEXT0" \
    --set wifi.ip label="Disconnected"
fi
