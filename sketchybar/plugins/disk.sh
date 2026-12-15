#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

# Use /System/Volumes/Data on APFS so we measure the actual container
# instead of only the sealed read-only root OS snapshot.
TARGET="/System/Volumes/Data"
[ -d "$TARGET" ] || TARGET="/"

IFS='|' read -r DISK_PCT USED_STR FREE_STR TOTAL_STR <<<"$(df -kP "$TARGET" 2>/dev/null | awk '
  function fmt(kb,    gb) {
    gb = kb * 1024.0 / 1000000000.0;
    if (gb >= 1000.0) return sprintf("%.2f TB", gb / 1000.0);
    return sprintf("%.1f GB", gb);
  }
  NR == 2 {
    total = $2 + 0;
    avail = $4 + 0;
    used = total - avail;
    if (used < 0) used = 0;
    pct = (total > 0) ? int((used / total) * 100 + 0.5) : 0;
    if (pct > 100) pct = 100;
    printf "%d|%s|%s|%s", pct, fmt(used), fmt(avail), fmt(total);
  }
')"

DISK_PCT="${DISK_PCT:-0}"
USED_STR="${USED_STR:---}"
FREE_STR="${FREE_STR:---}"
TOTAL_STR="${TOTAL_STR:---}"

COLOR="$BLUE"
if [ "$DISK_PCT" -ge 93 ]; then
  COLOR="$RED"
elif [ "$DISK_PCT" -ge 85 ]; then
  COLOR="$YELLOW"
fi

sketchybar \
  --set disk icon="$ICON_DISK" icon.color="$COLOR" label="${DISK_PCT}%" \
  --set disk.usage label="Used: ${USED_STR} / ${TOTAL_STR}" \
  --set disk.free label="Free: ${FREE_STR}"
