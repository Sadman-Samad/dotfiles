#!/usr/bin/env bash
# Per-display AeroSpace workspace updater (Bash 3.2 compatible)
# - 2 displays: Display 1 shows workspaces 1..10; Display 2 shows workspaces 11..20 labeled 1..10.
# - 1 display:  Shows only workspaces 1..10 cleanly (11..20 hidden unless holding a leftover window).
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

AEROSPACE="/opt/homebrew/bin/aerospace"
[ -x "$AEROSPACE" ] || exit 0

MONITORS="$("$AEROSPACE" list-monitors --format '%{monitor-id}|%{monitor-is-main}|%{monitor-appkit-nsscreen-screens-id}' 2>/dev/null)"
MON_COUNT="$(printf '%s\n' "$MONITORS" | grep -c '.')"
MAIN_SCREEN="$(printf '%s\n' "$MONITORS" | awk -F'|' '$2=="true"{print $3; exit}')"
SEC_SCREEN="$(printf '%s\n' "$MONITORS" | awk -F'|' '$2!="true"{print $3; exit}')"
MAIN_SCREEN="${MAIN_SCREEN:-1}"

FOCUSED="${FOCUSED_WORKSPACE:-$("$AEROSPACE" list-workspaces --focused 2>/dev/null)}"
VISIBLE_LIST="$("$AEROSPACE" list-workspaces --monitor all --visible 2>/dev/null)"
WINDOWS_RAW="$("$AEROSPACE" list-windows --all --format '%{workspace}|%{app-name}' 2>/dev/null)"

ARGS=()

for sid in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
  # Determine display assignment and displayed workspace number
  if [ "$sid" -le 10 ]; then
    DISP_NUM="$sid"
    TARGET_DISP="$MAIN_SCREEN"
    IS_SECONDARY=0
  else
    DISP_NUM=$((sid - 10))
    IS_SECONDARY=1
    if [ "${MON_COUNT:-1}" -gt 1 ] && [ -n "$SEC_SCREEN" ]; then
      TARGET_DISP="$SEC_SCREEN"
    else
      TARGET_DISP="$MAIN_SCREEN"
    fi
  fi

  # Collect unique app icons for this workspace (up to 3 icons to keep 10-workspace bar compact)
  ICONS=""
  SEEN="|"
  COUNT=0
  HAS_WINDOWS=0

  while IFS='|' read -r ws app; do
    [ "$ws" = "$sid" ] || continue
    HAS_WINDOWS=1
    [ -z "$app" ] && continue
    glyph="$(app_icon "$app")"
    case "$SEEN" in
      *"|$glyph|"*) ;;
      *)
        SEEN="${SEEN}${glyph}|"
        if [ "$COUNT" -lt 3 ]; then
          [ -n "$ICONS" ] && ICONS="$ICONS $glyph" || ICONS="$glyph"
          COUNT=$((COUNT + 1))
        fi
        ;;
    esac
  done <<< "$WINDOWS_RAW"

  IS_FOCUSED=0
  [ "$sid" = "$FOCUSED" ] && IS_FOCUSED=1

  IS_VISIBLE=0
  if printf '%s\n' "$VISIBLE_LIST" | grep -qx "$sid"; then
    IS_VISIBLE=1
  fi

  # Single-display mode: hide secondary workspaces (11..20) unless they still hold a window or focus
  if [ "$IS_SECONDARY" -eq 1 ] && [ "${MON_COUNT:-1}" -le 1 ]; then
    if [ "$HAS_WINDOWS" -eq 0 ] && [ "$IS_FOCUSED" -eq 0 ]; then
      ARGS+=(--set "space.$sid" drawing=off)
      continue
    fi
    DISP_NUM="2:${DISP_NUM}"
  fi

  if [ -n "$ICONS" ]; then
    LABEL_DRAW="on"
    ICON_PR=3
    LABEL_PR=7
  else
    LABEL_DRAW="off"
    ICON_PR=7
    LABEL_PR=0
  fi

  if [ "$IS_FOCUSED" -eq 1 ]; then
    ARGS+=(--set "space.$sid"
      display="$TARGET_DISP"
      drawing=on
      icon="$DISP_NUM"
      icon.color="$BASE"
      icon.padding_right="$ICON_PR"
      label="$ICONS"
      label.drawing="$LABEL_DRAW"
      label.color="$BASE"
      label.padding_right="$LABEL_PR"
      background.drawing=on
      background.color="$ACTIVE_BG"
      background.border_width=0
    )
  elif [ "$IS_VISIBLE" -eq 1 ]; then
    ARGS+=(--set "space.$sid"
      display="$TARGET_DISP"
      drawing=on
      icon="$DISP_NUM"
      icon.color="$BLUE"
      icon.padding_right="$ICON_PR"
      label="$ICONS"
      label.drawing="$LABEL_DRAW"
      label.color="$TEXT"
      label.padding_right="$LABEL_PR"
      background.drawing=on
      background.color="$VISIBLE_BG"
      background.border_width=1
      background.border_color="$VISIBLE_BORDER"
    )
  elif [ "$HAS_WINDOWS" -eq 1 ]; then
    ARGS+=(--set "space.$sid"
      display="$TARGET_DISP"
      drawing=on
      icon="$DISP_NUM"
      icon.color="$TEXT"
      icon.padding_right="$ICON_PR"
      label="$ICONS"
      label.drawing="$LABEL_DRAW"
      label.color="$SUBTEXT1"
      label.padding_right="$LABEL_PR"
      background.drawing=on
      background.color="$PILL_BG"
      background.border_width=0
    )
  else
    ARGS+=(--set "space.$sid"
      display="$TARGET_DISP"
      drawing=on
      icon="$DISP_NUM"
      icon.color="$OVERLAY0"
      icon.padding_right="$ICON_PR"
      label=""
      label.drawing=off
      label.padding_right=0
      background.drawing=off
      background.border_width=0
    )
  fi
done

if [ "${#ARGS[@]}" -gt 0 ]; then
  sketchybar "${ARGS[@]}"
fi
