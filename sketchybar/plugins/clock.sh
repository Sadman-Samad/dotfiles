#!/usr/bin/env bash
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

NOW="$(date "+%b %d  %I:%M %p")"
sketchybar --set clock label="$NOW"
