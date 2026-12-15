#!/usr/bin/env bash
# Interactive Homebrew upgrade runner launched from the SketchyBar updates item
if [ -z "${_SKETCHYBAR_SIGCHLD_FIXED:-}" ] && [ -x /usr/bin/perl ]; then
  export _SKETCHYBAR_SIGCHLD_FIXED=1
  exec /usr/bin/perl -e '$SIG{CHLD}="DEFAULT"; exec @ARGV' -- "$0" "$@"
fi

export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"
export HOMEBREW_NO_ENV_HINTS=1

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
PLUGIN_DIR="$CONFIG_DIR/plugins"

SKIP_CHROMIUM=0
if [ -d "/Applications/lian.app" ] && [ ! -d "/Applications/Chromium.app" ]; then
  SKIP_CHROMIUM=1
fi

brew update

echo
echo "==> Checking outdated packages..."
FORMULAE=()
while IFS= read -r pkg; do
  [ -n "$pkg" ] && FORMULAE+=("$pkg")
done <<<"$(HOMEBREW_NO_AUTO_UPDATE=1 brew outdated --formula --quiet 2>/dev/null || true)"

CASKS=()
SKIPPED_CHROMIUM=0
while IFS= read -r pkg; do
  [ -z "$pkg" ] && continue
  if [ "$SKIP_CHROMIUM" -eq 1 ] && [ "$pkg" = "ungoogled-chromium" ]; then
    SKIPPED_CHROMIUM=1
    continue
  fi
  CASKS+=("$pkg")
done <<<"$(HOMEBREW_NO_AUTO_UPDATE=1 brew outdated --cask --quiet 2>/dev/null || true)"

if [ "${#FORMULAE[@]}" -eq 0 ] && [ "${#CASKS[@]}" -eq 0 ]; then
  echo "All Homebrew packages are already up to date."
else
  if [ "$SKIP_CHROMIUM" -eq 1 ]; then
    HOMEBREW_NO_AUTO_UPDATE=1 brew outdated --verbose 2>/dev/null | awk 'NF && $1 != "ungoogled-chromium"' || true
  else
    HOMEBREW_NO_AUTO_UPDATE=1 brew outdated --verbose 2>/dev/null || true
  fi

  echo
  echo "==> Upgrading Homebrew packages..."
  RC=0
  if [ "${#FORMULAE[@]}" -gt 0 ]; then
    brew upgrade --formula "${FORMULAE[@]}" || RC=$?
  fi
  if [ "${#CASKS[@]}" -gt 0 ]; then
    brew upgrade --cask "${CASKS[@]}" || RC=$?
  fi

  if [ "$RC" -eq 0 ]; then
    echo
    echo "==> Cleaning up old versions..."
    brew cleanup || true
  else
    echo
    echo "Homebrew upgrade finished with errors (see output above)."
  fi
fi

if [ "$SKIPPED_CHROMIUM" -eq 1 ]; then
  echo
  echo "Note: skipped ungoogled-chromium (installed and wrapped as /Applications/lian.app)."
fi

# Refresh SketchyBar updates badge right away
"$PLUGIN_DIR/updates.sh" force </dev/null >/dev/null 2>&1 || true

echo
printf "Done. Press Enter to close... "
read -r _
