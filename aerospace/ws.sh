#!/usr/bin/env bash
# Monitor-aware AeroSpace workspace switcher / mover.
# - Single display: workspaces 1..10
# - Dual displays:  Main display = 1..10, Secondary display = 11..20 (shown as 1..10 on Display 2)
# Use Ctrl+3 to toggle focus between displays, then Alt+1..9 / Alt+0 controls that display's 1..10.

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

AEROSPACE="/opt/homebrew/bin/aerospace"
ACTION="${1:-switch}"
NUM="${2:-1}"

MONITORS="$("$AEROSPACE" list-monitors --format '%{monitor-id}|%{monitor-is-main}' 2>/dev/null)"
MON_COUNT="$(printf '%s\n' "$MONITORS" | grep -c '.')"

TARGET="$NUM"
if [ "${MON_COUNT:-1}" -gt 1 ]; then
  FOCUSED_MON="$("$AEROSPACE" list-monitors --focused --format '%{monitor-id}' 2>/dev/null | head -n 1)"
  MAIN_MON="$(printf '%s\n' "$MONITORS" | awk -F'|' '$2=="true"{print $1; exit}')"
  if [ -n "$FOCUSED_MON" ] && [ -n "$MAIN_MON" ] && [ "$FOCUSED_MON" != "$MAIN_MON" ]; then
    TARGET=$((NUM + 10))
  fi
fi

if [ "$ACTION" = "move" ]; then
  "$AEROSPACE" move-node-to-workspace "$TARGET"
  /opt/homebrew/bin/sketchybar --trigger aerospace_workspace_change >/dev/null 2>&1 &
else
  "$AEROSPACE" workspace "$TARGET"
fi
