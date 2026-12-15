#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"
source "$CONFIG_DIR/icons.sh"

CACHE_DIRS=(
  "Homebrew|$HOME/Library/Caches/Homebrew"
  "Go build|$HOME/Library/Caches/go-build"
  "Colima|$HOME/Library/Caches/colima"
  "Chromium|$HOME/Library/Caches/Chromium"
  "Xcode DerivedData|$HOME/Library/Developer/Xcode/DerivedData"
  "npm|$HOME/.npm/_cacache"
  "pip|$HOME/Library/Caches/pip"
  "Yarn|$HOME/Library/Caches/Yarn"
)

size_kb() {
  local kb
  kb=$(du -sk "$1" 2>/dev/null | cut -f1)
  echo "${kb:-0}"
}

human() {
  awk -v kb="$1" 'BEGIN {
    if (kb < 1024) printf "%dB", kb * 1024;
    else if (kb < 1048576) printf "%.1fM", kb / 1024;
    else printf "%.1fG", kb / 1048576;
  }'
}

total_kb() {
  local sum=0 entry
  for entry in "${CACHE_DIRS[@]}"; do
    sum=$((sum + $(size_kb "${entry#*|}")))
  done
  echo "$sum"
}

if [ "$1" = "clean" ]; then
  BEFORE=$(total_kb)
  for entry in "${CACHE_DIRS[@]}"; do
    rm -rf "${entry#*|}" 2>/dev/null
  done
  AFTER=$(total_kb)
  FREED=$((BEFORE - AFTER))
  [ "$FREED" -lt 0 ] && FREED=0
  osascript -e "display notification \"Freed $(human "$FREED") of cache space\" with title \"Caches cleaned\"" 2>/dev/null
fi

TOTAL_KB=$(total_kb)

ARGS=(--set cache label="$(human "$TOTAL_KB")" --set cache.total label="Total: $(human "$TOTAL_KB")")
for entry in "${CACHE_DIRS[@]}"; do
  NAME="${entry%%|*}"
  KEY=$(echo "$NAME" | tr '[:upper:] ' '[:lower:]' | tr -cd 'a-z')
  ARGS+=(--set "cache.$KEY" label="$NAME — $(human "$(size_kb "${entry#*|}")")")
done

sketchybar "${ARGS[@]}"
