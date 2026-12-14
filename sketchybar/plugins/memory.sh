#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

MEM_PCT="$(vm_stat 2>/dev/null | awk -v total="$(sysctl -n hw.memsize 2>/dev/null)" '
  /page size of/ { gsub(/[^0-9]/, "", $8); ps = $8 }
  /^Pages active:/ { gsub(/\./, "", $3); active = $3 }
  /^Pages wired down:/ { gsub(/\./, "", $4); wired = $4 }
  /^Pages occupied by compressor:/ { gsub(/\./, "", $5); comp = $5 }
  END {
    if (ps == 0) ps = 16384;
    used = (active + wired + comp) * ps;
    if (total > 0) printf "%d", int((used / total) * 100 + 0.5);
    else print 0;
  }
')"
MEM_PCT="${MEM_PCT:-0}"

COLOR="$MAUVE"
if [ "$MEM_PCT" -ge 88 ]; then
  COLOR="$RED"
elif [ "$MEM_PCT" -ge 72 ]; then
  COLOR="$YELLOW"
fi

sketchybar --set memory icon="$ICON_MEMORY" icon.color="$COLOR" label="${MEM_PCT}%"
