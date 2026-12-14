#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

CORES="$(sysctl -n hw.logicalcpu 2>/dev/null || echo 1)"
CPU_PCT="$(ps -A -o %cpu 2>/dev/null | awk -v cores="$CORES" 'NR>1 {sum+=$1} END {v=int(sum/cores + 0.5); if (v>100) v=100; printf "%d", v}')"
CPU_PCT="${CPU_PCT:-0}"

COLOR="$PEACH"
if [ "$CPU_PCT" -ge 80 ]; then
  COLOR="$RED"
elif [ "$CPU_PCT" -ge 55 ]; then
  COLOR="$YELLOW"
fi

sketchybar --set cpu icon="$ICON_CPU" icon.color="$COLOR" label="${CPU_PCT}%"
