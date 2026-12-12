#!/usr/bin/env bash
# Populates ~/.config/chromium-brave/extensions/ with:
#   1. The three extensions from the real Brave profile (ColorZilla, Meta Pixel
#      Helper, Privacy Extension For WhatsApp Web).
#   2. uBlock Origin Lite (MV3) from the Chrome Web Store.
#
# Each extension's manifest.json has its `update_url` stripped so Chromium
# loads it as a truly-local unpacked extension via --load-extension without
# trying to reconcile it against the Web Store.
#
# brave-ntp and brave-theme are already in the repo (untracked), so this
# script leaves them alone.
set -euo pipefail

SRC="$HOME/.config/chromium-brave/extensions"
BRAVE_EXT="$HOME/Library/Application Support/BraveSoftware/Brave-Browser/Default/Extensions"

copy_from_brave() {
  local eid="$1"
  local latest
  latest=$(ls -d "$BRAVE_EXT/$eid"/*/ 2>/dev/null | sort -V | tail -1)
  if [ -z "$latest" ]; then
    echo "  WARN: $eid not found in Brave profile, skipping" >&2
    return 0
  fi
  rm -rf "$SRC/$eid"
  cp -R "$latest" "$SRC/$eid"
  python3 - "$SRC/$eid/manifest.json" <<'PY'
import json, sys
p = sys.argv[1]
with open(p) as f: m = json.load(f)
m.pop('update_url', None)
with open(p, 'w') as f: json.dump(m, f, indent=2)
PY
  echo "  copied $eid from Brave profile"
}

fetch_from_cws() {
  local eid="$1"
  local url="https://clients2.google.com/service/update2/crx?response=redirect&acceptformat=crx2,crx3&prodversion=152.0&x=id%3D${eid}%26uc"
  local tmp
  tmp=$(mktemp -t ext.XXXXXX).crx
  curl -sL "$url" -o "$tmp"
  rm -rf "$SRC/$eid"
  python3 - "$tmp" "$SRC/$eid" "$eid" <<'PY'
import struct, zipfile, io, os, sys, json, shutil
crx, dst, eid = sys.argv[1], sys.argv[2], sys.argv[3]
with open(crx, 'rb') as f:
    assert f.read(4) == b'Cr24'
    f.seek(8)
    hdr = struct.unpack('<I', f.read(4))[0]
    f.seek(12 + hdr)
    zip_bytes = f.read()
os.makedirs(dst)
with zipfile.ZipFile(io.BytesIO(zip_bytes)) as zf:
    zf.extractall(dst)
m = json.load(open(f"{dst}/manifest.json"))
m.pop('update_url', None)
with open(f"{dst}/manifest.json", 'w') as f: json.dump(m, f, indent=2)
print(f"  fetched {eid} ({m.get('name','?')} v{m.get('version','?')}, MV{m.get('manifest_version','?')})")
PY
  rm -f "$tmp"
}

echo "Populating extensions from Brave profile:"
copy_from_brave bhlhnicpbhignbdhedgjhgdocnmhomnp   # ColorZilla
copy_from_brave fdgfkebogiimcoedlicjlajpkdmockpc   # Meta Pixel Helper
copy_from_brave mbcghjiodcjankhkllfohcgnckhdbkmi   # Privacy Extension For WhatsApp Web

echo "Fetching from Chrome Web Store:"
fetch_from_cws  ddkjiahejlhfcafbddmgiahcphecmpfh   # uBlock Origin Lite (MV3)

echo
echo "Done. Extensions now under: $SRC"
ls -1 "$SRC"
