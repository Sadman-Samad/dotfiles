# chromium-brave

Makes a single Chromium installation look and behave like Brave. Every launch
— Dock, Spotlight, Finder, `open`, HTTP/HTTPS link — passes through the same
Brave-style flags. No second app, no separate wrapper bundle.

This repo **is** the dotfile directory. Clone it to `~/.config/chromium-brave/`
and run `install.sh`.

## What you get

- Dark Chromium theme using Brave's color palette (`#1b1e22` / `#fb542b`).
- Dark Brave-style new-tab page: lion logo, orange-accented search pill,
  circular shortcut tiles, clock top-right.
- Brave Search as the default engine (policy-enforced).
- uBlock Origin force-installed via policy (closest thing to Brave Shields).
- Third-party cookies blocked, no Google signin/sync, no metrics.

## Install

```bash
# 1. Chromium must be at /Applications/Chromium.app
# 2. Clone this repo to the dotfile location
git clone <this-repo-url> ~/.config/chromium-brave

# 3. Clear Gatekeeper quarantine on Chromium (once)
xattr -dr com.apple.quarantine /Applications/Chromium.app

# 4. Run install
~/.config/chromium-brave/install.sh

# 5. Launch normally
open -a Chromium
```

## After every Chromium upgrade

Chromium upgrades replace `/Applications/Chromium.app/Contents/MacOS/Chromium`,
undoing the binary wrap. Re-run install:

```bash
~/.config/chromium-brave/install.sh
```

Policy settings (Brave Search, uBlock Origin, privacy) always survive; only
the dark theme + dark NTP need re-wrapping.

## Repo layout

| Path | Purpose |
|------|---------|
| `Chromium.managed.plist` | macOS enterprise-policy plist (source of truth). |
| `install.sh`             | Links policy + wraps the Chromium binary. Idempotent. |
| `extensions/brave-theme/`| Local Chromium theme extension (dark UI). |
| `extensions/brave-ntp/`  | Local extension overriding `chrome://newtab`. |
| `extensions/brave-ntp/brave-lion.svg` | Real Brave lion logo (embedded in NTP). |

## Verify it works

| Check | How |
|-------|-----|
| Wrapper in place | `file /Applications/Chromium.app/Contents/MacOS/Chromium` → "shell script" |
| Policy took effect | `chromium://policy` in Chromium — every key green OK |
| Flags applied | `ps -p $(pgrep -f 'Chromium.real') -o command=` shows `--force-dark-mode --load-extension=...` |
| Default search | Type in omnibox → results from `search.brave.com` |
| Theme + NTP | Open a new tab → dark page with lion logo + orange search |

## Revert to stock Chromium

```bash
cd /Applications/Chromium.app/Contents/MacOS
rm ./Chromium && mv ./Chromium.real ./Chromium
rm ~/Library/Managed\ Preferences/org.chromium.Chromium.plist
```

## Limitations

- **Tab shape, title bar, app icon** — not themeable in Chromium. Only colors
  and the new-tab page can be changed.
- **Shields button in toolbar** — Brave native UI; closest equivalent is the
  uBlock Origin icon (force-installed by policy).
- **Dev-mode infobar** — expected, because local extensions load via
  `--load-extension`. Do not click "disable".
- **Do Not Track** — not policy-controllable; toggle once under
  Settings → Privacy and security.
