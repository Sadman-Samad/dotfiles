# Lian AdBlocker

A secure, minimal Manifest V3 ad and tracker blocker built in the same style as
`Lian WhatsApp Privacy`: 100% local, zero network calls, minimal permissions,
and browser-native `declarativeNetRequest` blocking.

## Why this one is safer

- **Zero network code.** No `fetch`, no remote filter updates, no telemetry,
  no analytics, no beacons. Nothing leaves your browser.
- **Minimal permissions.** Only `declarativeNetRequest`, `storage` (local only,
  never `storage.sync`), and `activeTab` (solely to show the current site's
  hostname when you open the popup). No `webRequest`, no `tabs`, no `cookies`,
  no `identity`, no `scripting`.
- **Browser-native blocking.** Network rules run inside Chromium's own C++
  network stack via static JSON rulesets (`rules/*.json`) — zero JS executes
  per network request.
- **Pure-CSS cosmetic hiding.** `content.js` never reads page text, forms, or
  storage; it only sets `data-la-*` attributes on `<html>`, and `cosmetic.css`
  collapses common ad slots and cookie banners.
- **No message surface or code injection.** Zero `onMessage` listeners, zero
  `innerHTML`, zero `eval`, MV3 default CSP (`script-src 'self'`).

## Features

- **Ad networks (`rules/ads.json`):** blocks major third-party ad networks,
  ad exchanges, popunder networks, and ad scripts.
- **Trackers & analytics (`rules/trackers.json`):** blocks third-party
  analytics, session-replay recorders, and cross-site ad pixels.
- **Annoyances (`rules/annoyances.json` + CSS):** blocks common cookie-consent
  SDKs, push-spam scripts, and floating newsletter nags.
- **URL tracking-param stripping (`rules/url-clean.json`):** removes `utm_*`,
  `fbclid`, `gclid`, `msclkid`, `igshid`, `mc_cid`, etc. on navigation.
- **Per-site pause (allowlist):** one-click pause/resume for the active domain
  using high-priority dynamic `allowAllRequests` rules.
- **Native badge counter:** shows blocked requests per tab via Chromium's
  built-in `displayActionCountAsBadgeText`.

## Honest limitations

- Because it ships a small, hand-curated local ruleset (no 200 MB EasyList
  bundle and no remote filter downloads), niche or constantly rotating
  first-party ad scripts (such as aggressive YouTube server-side ad injection)
  may occasionally slip through compared to uBlock Origin Lite or AdGuard.

## Files

| File | Role |
| --- | --- |
| `manifest.json` | MV3 manifest & static ruleset registry |
| `settings.js` | Shared strict settings & hostname whitelist validation |
| `background.js` | Syncs toggles & per-site allowlist to `declarativeNetRequest` |
| `content.js` | `document_start` attribute toggle only |
| `cosmetic.css` | Pure-CSS ad slot and annoyance banner hiding |
| `popup.html` / `popup.css` / `popup.js` | Minimal popup controls (no `innerHTML`) |
| `rules/*.json` | Static `declarativeNetRequest` rulesets |
| `icons/` | Local shield icons (16/48/128px) |
