#!/usr/bin/env bash
# Homebrew updates widget for SketchyBar
# - Shows badge when Homebrew updates are available; auto-hides when up to date
# - Left-click: opens a tab in running Kitty (or Ghostty fallback) to run Homebrew upgrade
# - Right-click: opens popup with pending packages + Upgrade / Refresh actions

# SketchyBar sets SIGCHLD=SIG_IGN for plugin processes, which causes Homebrew's
# Ruby SystemCommand (and bash `wait`) to lose child exit statuses. Reset it once.
if [ -z "${_SKETCHYBAR_SIGCHLD_FIXED:-}" ] && [ -x /usr/bin/perl ]; then
  export _SKETCHYBAR_SIGCHLD_FIXED=1
  exec /usr/bin/perl -e '$SIG{CHLD}="DEFAULT"; exec @ARGV' -- "$0" "$@"
fi

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
PLUGIN_DIR="$CONFIG_DIR/plugins"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

CACHE_FILE="/tmp/sketchybar_brew_updates.txt"
MAX_AGE=3000 # 50 minutes

launch_upgrade_terminal() {
  sketchybar --set updates popup.drawing=off

  # 1. Prefer a new tab in an already-running Kitty (no extra terminal window)
  local kitten="/Applications/kitty.app/Contents/MacOS/kitten"
  if [ -x "$kitten" ]; then
    local sock ls_json wid
    for sock in /tmp/kitty-* /tmp/kitty; do
      [ -S "$sock" ] || continue
      if ls_json="$("$kitten" @ --to "unix:$sock" ls 2>/dev/null)" && [ -n "$ls_json" ]; then
        "$kitten" @ --to "unix:$sock" launch --type=tab --tab-title "Homebrew Update" "$PLUGIN_DIR/brew_upgrade.sh" </dev/null >/dev/null 2>&1
        wid="$(printf '%s' "$ls_json" | /usr/bin/python3 -c '
import json, sys
try:
    wins = json.load(sys.stdin)
    target = next((w for w in wins if w.get("last_focused") or w.get("is_focused")), wins[0] if wins else {})
    print(target.get("platform_window_id", ""))
except Exception:
    pass
' 2>/dev/null)"
        open -a /Applications/kitty.app </dev/null >/dev/null 2>&1
        if command -v aerospace >/dev/null 2>&1 && pgrep -x AeroSpace >/dev/null 2>&1; then
          if [ -n "$wid" ]; then
            aerospace focus --window-id "$wid" </dev/null >/dev/null 2>&1 || aerospace workspace 3 </dev/null >/dev/null 2>&1
          else
            aerospace workspace 3 </dev/null >/dev/null 2>&1
          fi
        fi
        return 0
      fi
    done
  fi

  # 2. Fallback: Ghostty with state restoration disabled so no extra blank window spawns
  if [ -d "/Applications/Ghostty.app" ]; then
    open -na /Applications/Ghostty.app --args --window-save-state=never --title="Homebrew Update" -e "$PLUGIN_DIR/brew_upgrade.sh" </dev/null >/dev/null 2>&1
    if command -v aerospace >/dev/null 2>&1 && pgrep -x AeroSpace >/dev/null 2>&1; then
      (sleep 0.35; aerospace workspace 1) </dev/null >/dev/null 2>&1 &
    fi
  elif [ -x "/Applications/kitty.app/Contents/MacOS/kitty" ]; then
    nohup /Applications/kitty.app/Contents/MacOS/kitty --title "Homebrew Update" "$PLUGIN_DIR/brew_upgrade.sh" </dev/null >/dev/null 2>&1 &
    if command -v aerospace >/dev/null 2>&1 && pgrep -x AeroSpace >/dev/null 2>&1; then
      (sleep 0.35; aerospace workspace 3) </dev/null >/dev/null 2>&1 &
    fi
  else
    osascript \
      -e "tell application \"Terminal\" to do script \"'$PLUGIN_DIR/brew_upgrade.sh'\"" \
      -e 'tell application "Terminal" to activate' </dev/null >/dev/null 2>&1
  fi
}

case "${1:-}" in
  click)
    if [ "${BUTTON:-left}" = "right" ]; then
      sketchybar --set updates popup.drawing=toggle
    else
      launch_upgrade_terminal
    fi
    exit 0
    ;;
  upgrade)
    launch_upgrade_terminal
    exit 0
    ;;
esac

command -v brew >/dev/null 2>&1 || exit 0

# Chromium.app was rebranded/wrapped as /Applications/lian.app, so Homebrew's
# ungoogled-chromium cask cannot upgrade in place. Skip it here.
SKIP_CHROMIUM=0
if [ -d "/Applications/lian.app" ] && [ ! -d "/Applications/Chromium.app" ]; then
  SKIP_CHROMIUM=1
fi

run_with_timeout() {
  local secs="$1"
  shift
  "$@" </dev/null >/dev/null 2>&1 &
  local pid=$!
  local elapsed=0
  while kill -0 "$pid" 2>/dev/null; do
    if [ "$elapsed" -ge "$secs" ]; then
      kill "$pid" 2>/dev/null || true
      sleep 0.2
      kill -9 "$pid" 2>/dev/null || true
      wait "$pid" 2>/dev/null || true
      return 124
    fi
    sleep 1
    elapsed=$((elapsed + 1))
  done
  wait "$pid" 2>/dev/null
}

NEED_FETCH=1
if [ "${1:-}" != "force" ] && [ -f "$CACHE_FILE" ]; then
  NOW_TS="$(date +%s)"
  FILE_TS="$(stat -f %m "$CACHE_FILE" 2>/dev/null || echo 0)"
  if [ $((NOW_TS - FILE_TS)) -lt "$MAX_AGE" ]; then
    NEED_FETCH=0
  fi
fi

if [ "$NEED_FETCH" -eq 1 ]; then
  # Refresh Homebrew API/tap metadata (bounded so offline checks never hang)
  run_with_timeout 25 env HOMEBREW_NO_ENV_HINTS=1 brew update --quiet || true
  TMP_FILE="${CACHE_FILE}.tmp.$$"
  if OUT="$(HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_ENV_HINTS=1 brew outdated --quiet 2>/dev/null)"; then
    if [ "$SKIP_CHROMIUM" -eq 1 ]; then
      printf '%s\n' "$OUT" | awk 'NF && $0 != "ungoogled-chromium"' >"$TMP_FILE"
    else
      printf '%s\n' "$OUT" | awk 'NF' >"$TMP_FILE"
    fi
    mv "$TMP_FILE" "$CACHE_FILE"
  else
    rm -f "$TMP_FILE"
  fi
fi

if [ ! -f "$CACHE_FILE" ]; then
  sketchybar --set updates drawing=off popup.drawing=off
  exit 0
fi

COUNT="$(awk 'NF { c++ } END { print c + 0 }' "$CACHE_FILE")"

if [ "$COUNT" -gt 0 ]; then
  PKG_LIST="$(awk '
    NF {
      n++;
      if (n <= 5) {
        out = (out == "" ? $0 : out ", " $0);
      }
    }
    END {
      if (n > 5) out = out " (+" (n - 5) " more)";
      print out;
    }
  ' "$CACHE_FILE")"

  UNIT="update"
  [ "$COUNT" -gt 1 ] && UNIT="updates"

  sketchybar \
    --set updates \
      drawing=on \
      icon="$ICON_UPDATES" \
      icon.color="$GREEN" \
      label="$COUNT" \
      label.color="$TEXT" \
    --set updates.summary label="${COUNT} Homebrew ${UNIT} available" \
    --set updates.list label="$PKG_LIST"
else
  sketchybar --set updates drawing=off popup.drawing=off
fi
