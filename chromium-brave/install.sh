#!/usr/bin/env bash
# Installs the Brave-style configuration into Chromium and rebrands the app
# bundle so it appears as "Brave" everywhere (Dock, Spotlight, menu bar).
#
# What this does, in order:
#   1. Links the managed-policy plist into ~/Library/Managed Preferences/.
#   2. Locates the Chromium app bundle (Chromium.app or Brave.app if previously
#      rebranded), renames it to Brave.app, swaps the icon to brave.icns, and
#      sets CFBundleName / CFBundleDisplayName to "Brave".
#   3. Wraps the real Chromium binary with a shell script that prepends
#      --force-dark-mode, --load-extension (theme + NTP), and telemetry-off
#      flags. The wrapper also pins ack_existing_ntp_extensions so Chromium
#      can't prompt to revert the NTP when the search engine changes.
#   4. Re-registers the bundle with LaunchServices and restarts the Dock.
#
# Idempotent. Re-run after any Chromium upgrade. Preserves backups of the
# original binary, icon, and Info.plist inside the bundle.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUNDLE_ID="org.chromium.Chromium"   # kept as Chromium so policy still applies
MANAGED_DIR="$HOME/Library/Managed Preferences"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister"

# Locate the app bundle. Fresh install: Chromium.app. After this script: Brave.app.
APP=""
for candidate in "/Applications/Brave.app" "/Applications/Chromium.app"; do
  if [ -d "$candidate" ]; then APP="$candidate"; break; fi
done
if [ -z "$APP" ]; then
  echo "ERROR: neither /Applications/Brave.app nor /Applications/Chromium.app found." >&2
  exit 1
fi

# --- 1. Managed policy plist -------------------------------------------------
mkdir -p "$MANAGED_DIR"
ln -sfh "$SRC/Chromium.managed.plist" "$MANAGED_DIR/$BUNDLE_ID.plist"
echo "Linked policy: $MANAGED_DIR/$BUNDLE_ID.plist"
if ! defaults read "$MANAGED_DIR/$BUNDLE_ID.plist" >/dev/null 2>&1; then
  echo "ERROR: policy plist failed to parse" >&2; exit 1
fi
echo "Policy plist:  OK"

# --- 2. Rebrand to Brave.app -------------------------------------------------
if [ "$APP" != "/Applications/Brave.app" ]; then
  if [ -d "/Applications/Brave.app" ]; then
    echo "ERROR: /Applications/Brave.app already exists but $APP also found." >&2
    echo "       Resolve manually before re-running." >&2; exit 1
  fi
  mv "$APP" /Applications/Brave.app
  APP=/Applications/Brave.app
  echo "Renamed:       Chromium.app -> Brave.app"
fi

BIN_DIR="$APP/Contents/MacOS"
PLIST="$APP/Contents/Info.plist"
ICON="$APP/Contents/Resources/app.icns"

# Icon swap (with backup of the original)
if [ ! -f "$ICON.chromium-backup" ]; then
  cp "$ICON" "$ICON.chromium-backup"
fi
cp "$SRC/brave.icns" "$ICON"
echo "Icon:          brave.icns installed"

# Plist name edit (with backup)
if [ ! -f "$PLIST.chromium-backup" ]; then
  cp "$PLIST" "$PLIST.chromium-backup"
fi
defaults write "$PLIST" CFBundleName        -string "Brave"
defaults write "$PLIST" CFBundleDisplayName -string "Brave"
echo "Plist:         CFBundleName=Brave, CFBundleIdentifier=$BUNDLE_ID (unchanged)"

# --- 3. Binary wrapper -------------------------------------------------------
if [ -x "$BIN_DIR/Chromium" ] && [ ! -x "$BIN_DIR/Chromium.real" ]; then
  if file "$BIN_DIR/Chromium" | grep -qi "Mach-O"; then
    mv "$BIN_DIR/Chromium" "$BIN_DIR/Chromium.real"
    echo "Renamed:       $BIN_DIR/Chromium -> Chromium.real"
  fi
fi
if [ ! -x "$BIN_DIR/Chromium.real" ]; then
  echo "ERROR: $BIN_DIR/Chromium.real not found. Reinstall Chromium first." >&2
  exit 1
fi

cat > "$BIN_DIR/Chromium" <<'WRAPPER'
#!/usr/bin/env bash
# Brave-styled Chromium launcher. Lives inside Brave.app.
#
# Loads every extension via --load-extension (unpacked dirs under
# ~/.config/chromium-brave/extensions/). This bypasses the macOS restriction
# that ExtensionInstallForcelist only works under MDM/Enterprise enrollment.
#
# The wrapper also:
#   - enables dark mode and suppresses telemetry
#   - pins ack_existing_ntp_extensions so the NTP can't be reverted by a
#     search-engine change.
set -euo pipefail
BIN="$(dirname "$0")/Chromium.real"
EXT_DIR="$HOME/.config/chromium-brave/extensions"
PROFILE_DIR="$HOME/Library/Application Support/Chromium"
PREFS="$PROFILE_DIR/Default/Preferences"

# Build a comma-separated list of every unpacked extension under $EXT_DIR.
# Every directory with a manifest.json loads on every launch, so adding an
# extension is just dropping its unpacked folder into $EXT_DIR (no store
# install exists in vanilla Chromium). Set LIAN_DISABLE_EXTENSIONS=1 for a
# fully clean launch (for example when testing the master.dev player).
EXT_LIST=""
if [ "${LIAN_DISABLE_EXTENSIONS:-0}" != "1" ]; then
  for d in "$EXT_DIR"/*/; do
    [ -f "${d}manifest.json" ] || continue
    EXT_LIST="${EXT_LIST:+$EXT_LIST,}${d%/}"
  done
fi

# Pin the NTP-ack pref so the search-engine-change prompt can't revert our NTP.
if [ -f "$PREFS" ]; then
  python3 - "$PREFS" <<'PY'
import json, sys
try:
    with open(sys.argv[1]) as f: d = json.load(f)
    d.setdefault("extensions", {})["ack_existing_ntp_extensions"] = True
    with open(sys.argv[1], "w") as f: json.dump(d, f)
except Exception:
    pass
PY
fi

exec "$BIN" \
  --force-dark-mode \
  --disable-background-mode \
  --disable-breakpad \
  --disable-crash-reporter \
  --disable-metrics \
  --disable-metrics-system-data \
  --no-pings \
  --load-extension="$EXT_LIST" \
  --user-data-dir="$PROFILE_DIR" \
  "$@"
WRAPPER
chmod +x "$BIN_DIR/Chromium"
echo "Installed:     $BIN_DIR/Chromium (wrapper script)"

# --- 4. Re-register with LaunchServices --------------------------------------
"$LSREGISTER" -u /Applications/Chromium.app 2>/dev/null || true
"$LSREGISTER" -f "$APP" >/dev/null 2>&1 || true
killall Dock >/dev/null 2>&1 || true
echo "Registered:    $APP with LaunchServices"

# --- Done --------------------------------------------------------------------
echo "Done. Launch via Dock / Spotlight / 'open -a Brave'."
echo "The Brave theme + NTP survive search-engine changes (NTP-ack pref pinned)."
