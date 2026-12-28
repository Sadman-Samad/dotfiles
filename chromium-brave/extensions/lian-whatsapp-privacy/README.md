# Lian WhatsApp Privacy

A secure, minimal privacy extension for WhatsApp Web (`web.whatsapp.com`).
It blurs messages, contact/group names, profile pictures, the last-message
preview, chat media, and the media gallery in contact/group info — plus a
panic mode that blurs everything. You peek at a blurred item by pressing
and holding it; a glance at your screen never reveals it.

## Why this one is safer

Built as a replacement for the generic "Privacy Extension for WhatsApp web"
already in this folder, which requests Google identity, inspects tabs,
talks to its own backend, and reads your phone number out of WhatsApp storage.
This extension is designed so that class of failure is impossible:

- **Zero network code.** No `fetch`, no beacons, no analytics, no remote
  hosts. The browser can verify this: there is exactly one host
  permission, `https://web.whatsapp.com/*`.
- **One permission.** `storage` only. No `tabs`, no `identity`, no
  cookies, no `webRequest`, no `scripting`. Settings live in
  `storage.local` (this device), never `storage.sync` (Google's servers).
- **It never reads your chats.** The content script does not look at
  message text, names, or numbers, and never touches WhatsApp's
  `localStorage`. It only sets `data-lp-*` attributes on `<html>`; all
  blurring is done by `privacy.css` selectors.
- **No message surface.** There is no `onMessage` listener anywhere. The
  popup and the `Alt+L` shortcut write settings to storage and the
  content script re-validates them with `settings.js` before applying —
  unknown keys are dropped, numbers are clamped, everything else falls
  back to a safe default.
- **No code injection paths.** No `innerHTML`, no `eval`, no remote code.
  Blur strength reaches CSS via `setProperty` with a validated integer.
- **Fail-closed, no flash.** `privacy.css` blurs by default, including
  before settings load at `document_start`. If storage is corrupt or JS
  fails, chats stay blurred instead of leaking readable.
- **MV3 default CSP** (`script-src 'self'`, `object-src 'self'`): no inline
  scripts and no remote resources anywhere in the popup or pages.

## Features

- Per-category blur toggles (messages, preview, names, avatars, media,
  gallery) with a 4–30px strength slider.
- **Panic lock** — popup toggle — blurs the entire WhatsApp UI.
- **Auto-lock** — blurs everything when the window loses focus or is
  hidden (second-screen shoulder surfing), restores on return.
- **Reveal modes** — press-and-hold (default), hover (classic behavior),
  or never (unlock first).
- Pure-CSS application: no `MutationObserver`, so new messages are covered
  instantly with no per-message JavaScript and no readable flash.

## Honest limitations

- This is visual privacy for people near your screen. It cannot stop
  browser screenshots, screen recording, or someone reading the page DOM —
  nothing running in the page can.
- Screen readers still read the underlying text (blur is visual only).
  If that matters, use the "never" reveal mode and your OS privacy tools.
- Blur is only as strong as the slider: below ~8px, determined readers
  can squint through it. Default is 12px.

## Install (unpacked, Chrome/Edge/Brave)

1. Open `chrome://extensions` (or `edge://extensions` / `brave://extensions`).
2. Turn on **Developer mode**.
3. **Load unpacked** → select this folder
   (`lian-whatsapp-privacy`).
4. Open <https://web.whatsapp.com> and pin the extension.

## Files

| File | Role |
| --- | --- |
| `manifest.json` | MV3 manifest; the whole security surface in one screen |
| `settings.js` | Whitelist validation shared by every context |
| `content.js` | `document_start` applicator; attributes only, no chat access |
| `privacy.css` | Fail-closed blur rules and reveal modes |
| `popup.html` / `popup.css` / `popup.js` | Settings UI (storage only) |
| `background.js` | Seeds validated defaults on install |
| `_locales/en/messages.json` | Name/description |
| `icons/` | Extension icon |
