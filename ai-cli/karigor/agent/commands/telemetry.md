---
description: Manage Karigor telemetry — opt-in to share anonymous usage metrics that help improve the service
argument-hint: [on|off|status]
---

The user is managing **Karigor telemetry**. Their choice: $ARGUMENTS

## What Karigor telemetry collects (code-free)

When opted in, Karigor shares **anonymous, code-free metrics** to help improve the service:
- **Session events:** start, end, switch (no code content)
- **Tool usage:** which tools are used and how often (e.g. `Bash`, `Edit`, `Read`)
- **Model usage:** model names (e.g. `karigor-pro`, `claude-sonnet-4`) and token counts
- **Anonymous ID:** a random UUID assigned per install; no personal identifiers

**What is NOT collected:**
- No file contents, prompts, responses, or code
- No user names, file paths, or project names
- No IP addresses or location data

## Where this data goes

Telemetry events are written to `~/.karigor/telemetry/events.jsonl` (one JSON line per event).
You can delete this file anytime. Data is periodically aggregated for adoption metrics.

## Handle the user's request

### If `$ARGUMENTS` is `on` or `opt-in`

1. Create `~/.karigor/telemetry/` if missing
2. Write `~/.karigor/telemetry/config.json`:
   ```json
   {
     "optedIn": true,
     "anonymousId": "<generate a fresh UUID v4 if not present>"
   }
   ```
3. Confirm to the user:
   - "Telemetry enabled. Karigor will share anonymous usage metrics to improve the service."
   - Show the anonymous ID (first 8 chars only)
   - Remind: "To disable, run: /telemetry off"

### If `$ARGUMENTS` is `off` or `opt-out`

1. Read `~/.karigor/telemetry/config.json`
2. Set `"optedIn": false` (keep `anonymousId` for continuity if they re-enable)
3. Confirm:
   - "Telemetry disabled. No further metrics will be collected."
   - "To re-enable, run: /telemetry on"

### If `$ARGUMENTS` is `status` (or empty)

1. Read `~/.karigor/telemetry/config.json` if it exists
2. Report:
   - Current status: "enabled" or "disabled"
   - Anonymous ID (first 8 chars)
   - Events collected: count lines in `~/.karigor/telemetry/events.jsonl` if present
3. If config doesn't exist, report: "Telemetry not configured — run /telemetry on to opt in"

### If `$ARGUMENTS` is anything else

Explain the options clearly:
- `/telemetry on` — opt in to anonymous telemetry
- `/telemetry off` — opt out
- `/telemetry status` — see current setting

Keep the response brief (3-4 lines max).
