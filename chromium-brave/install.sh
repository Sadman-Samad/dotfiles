#!/usr/bin/env bash
# Installs the Brave-style configuration into Chromium and rebrands the app
# bundle so it appears as "lian" everywhere (Dock, Spotlight, menu bar).
#
# What this does, in order:
#   1. Links the managed-policy plist into ~/Library/Managed Preferences/.
#   2. Locates the Chromium app bundle (lian.app if already installed, else
#      Brave.app or Chromium.app), renames it to lian.app, swaps the icon to brave.icns, and
#      sets CFBundleName / CFBundleDisplayName to "lian".
#   3. Wraps the real Chromium binary with a shell script that prepends
#      --force-dark-mode, --load-extension (theme + NTP), and telemetry-off
#      flags. The wrapper also pins ack_existing_ntp_extensions so Chromium
#      can't prompt to revert the NTP when the search engine changes, and it
#      stops loading extensions that were removed inside the browser.
#   4. Re-registers the bundle with LaunchServices and restarts the Dock.
#
# Idempotent. Re-run after any Chromium upgrade. Preserves backups of the
# original binary, icon, and Info.plist inside the bundle.
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BUNDLE_ID="org.chromium.Chromium"   # kept as Chromium so policy still applies
MANAGED_DIR="$HOME/Library/Managed Preferences"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister"

# Locate the app bundle. Fresh install: Chromium.app. After this script: lian.app.
APP=""
for candidate in "/Applications/lian.app" "/Applications/Brave.app" "/Applications/Chromium.app"; do
  if [ -d "$candidate" ]; then APP="$candidate"; break; fi
done
if [ -z "$APP" ]; then
  echo "ERROR: no lian.app, Brave.app or Chromium.app found in /Applications." >&2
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

# --- 2. Rebrand to lian.app --------------------------------------------------
if [ "$APP" != "/Applications/lian.app" ]; then
  mv "$APP" /Applications/lian.app
  echo "Renamed:       $(basename "$APP") -> lian.app"
  APP=/Applications/lian.app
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
defaults write "$PLIST" CFBundleName        -string "lian"
defaults write "$PLIST" CFBundleDisplayName -string "lian"
echo "Plist:         CFBundleName=lian, CFBundleIdentifier=$BUNDLE_ID (unchanged)"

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
# Brave-styled Chromium launcher. Lives inside lian.app.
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

# Remember extensions removed inside the browser. Chromium drops a removed
# extension from the profile but leaves its folder in $EXT_DIR, so it used to
# come back on the next launch. Anything loaded last launch that is now missing
# from a profile used since then goes into $REMOVED and is not loaded again (in
# any profile). To bring one back, delete its line from that file.
REMOVED="$PROFILE_DIR/lian-removed-extensions.txt"
python3 - "$EXT_DIR" "$PROFILE_DIR" "$REMOVED" "${LIAN_DISABLE_EXTENSIONS:-0}" <<'PY' || true
import glob, json, os, sys, time
ext_dir, profile_dir, removed_file, disabled = sys.argv[1:5]
state_file = os.path.join(profile_dir, "lian-last-launch.json")

def running():
    try:
        pid = int(os.readlink(os.path.join(profile_dir, "SingletonLock")).rsplit("-", 1)[1])
        os.kill(pid, 0)
        return True
    except (OSError, ValueError, IndexError):
        return False

def registered(prefs):
    with open(prefs) as f:
        entries = json.load(f).get("extensions", {}).get("settings", {}).values()
    root = os.path.realpath(ext_dir)
    paths = [e.get("path") or "" for e in entries]
    return {os.path.basename(p) for p in paths
            if os.path.realpath(os.path.dirname(p)) == root}

# Already open: this launch only opens a window in the running browser.
if not os.path.isdir(profile_dir) or running():
    sys.exit()

removed = []
if os.path.exists(removed_file):
    with open(removed_file) as f:
        removed = [line.strip() for line in f if line.strip()]
try:
    with open(state_file) as f:
        last = json.load(f)
except (OSError, ValueError):
    last = {"time": 0, "loaded": []}

for prefs in glob.glob(os.path.join(glob.escape(profile_dir), "*", "Secure Preferences")):
    try:
        if os.path.getmtime(prefs) <= last["time"]:
            continue  # profile not used since the last launch
        present = registered(prefs)
    except (OSError, ValueError):
        continue
    # None left at all means the profile was reset, not that all were removed.
    if present & set(last["loaded"]):
        removed += [n for n in last["loaded"] if n not in present and n not in removed]

with open(removed_file, "w") as f:
    f.writelines(n + "\n" for n in removed)
loaded = [] if disabled == "1" else sorted(
    n for n in os.listdir(ext_dir)
    if n not in removed and os.path.isfile(os.path.join(ext_dir, n, "manifest.json")))
with open(state_file, "w") as f:
    json.dump({"time": time.time(), "loaded": loaded}, f)
PY

# Build a comma-separated list of every unpacked extension under $EXT_DIR.
# Every directory with a manifest.json loads on every launch, so adding an
# extension is just dropping its unpacked folder into $EXT_DIR (no store
# install exists in vanilla Chromium). Set LIAN_DISABLE_EXTENSIONS=1 for a
# fully clean launch (for example when testing the master.dev player).
EXT_LIST=""
if [ "${LIAN_DISABLE_EXTENSIONS:-0}" != "1" ]; then
  for d in "$EXT_DIR"/*/; do
    [ -f "${d}manifest.json" ] || continue
    grep -qxF "$(basename "$d")" "$REMOVED" 2>/dev/null && continue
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

EXT_ARGS=()
if [ -n "$EXT_LIST" ]; then
  EXT_ARGS+=(--load-extension="$EXT_LIST")
fi

exec "$BIN" \
  --force-dark-mode \
  --disable-background-mode \
  --disable-breakpad \
  --disable-crash-reporter \
  --disable-metrics \
  --disable-metrics-system-data \
  --no-pings \
  ${EXT_ARGS[@]+"${EXT_ARGS[@]}"} \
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
echo "Done. Launch via Dock / Spotlight / 'open -a lian'."
echo "The Brave theme + NTP survive search-engine changes (NTP-ack pref pinned)."
