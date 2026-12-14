#!/usr/bin/env bash
# Dhaka weather widget for SketchyBar (wttr.in, cached to /tmp)
export PATH="/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

CONFIG_DIR="${CONFIG_DIR:-$HOME/.config/sketchybar}"
source "$CONFIG_DIR/colors.sh"

LOCATION="${WTTR_LOCATION:-Dhaka}"
CACHE_FILE="/tmp/sketchybar_weather_${LOCATION// /_}.json"
MAX_AGE=1500 # 25 minutes

NEED_FETCH=1
if [ "${1:-}" != "force" ] && [ -f "$CACHE_FILE" ]; then
  NOW_TS="$(date +%s)"
  FILE_TS="$(stat -f %m "$CACHE_FILE" 2>/dev/null || echo 0)"
  if [ $((NOW_TS - FILE_TS)) -lt "$MAX_AGE" ] && [ -s "$CACHE_FILE" ]; then
    NEED_FETCH=0
  fi
fi

if [ "$NEED_FETCH" -eq 1 ]; then
  TMP_FILE="${CACHE_FILE}.tmp.$$"
  if curl -sf --max-time 8 "https://wttr.in/${LOCATION// /+}?format=j1" -o "$TMP_FILE" 2>/dev/null && [ -s "$TMP_FILE" ]; then
    mv "$TMP_FILE" "$CACHE_FILE"
  else
    rm -f "$TMP_FILE"
  fi
fi

if [ ! -s "$CACHE_FILE" ]; then
  sketchybar --set weather icon="󰖕" icon.color="$OVERLAY0" label="--°C" \
    --set weather.condition label="Weather unavailable"
  exit 0
fi

PARSED="$(/usr/bin/python3 -c '
import sys, json
try:
    with open(sys.argv[1], "r", encoding="utf-8") as f:
        d = json.load(f)
    c = d["current_condition"][0]
    print(c.get("temp_C", "--"))
    print(c.get("FeelsLikeC", "--"))
    print(c.get("humidity", "--"))
    print(c.get("windspeedKmph", "--"))
    print(c.get("weatherCode", "0"))
    print(c.get("weatherDesc", [{}])[0].get("value", "Unknown"))
except Exception:
    pass
' "$CACHE_FILE" 2>/dev/null)"

TEMP="$(printf '%s\n' "$PARSED" | sed -n '1p')"
FEELS="$(printf '%s\n' "$PARSED" | sed -n '2p')"
HUMIDITY="$(printf '%s\n' "$PARSED" | sed -n '3p')"
WIND="$(printf '%s\n' "$PARSED" | sed -n '4p')"
CODE="$(printf '%s\n' "$PARSED" | sed -n '5p')"
DESC="$(printf '%s\n' "$PARSED" | sed -n '6p')"

[ -z "$TEMP" ] && exit 0

case "$CODE" in
  113) ICON="󰖙"; COLOR="$YELLOW" ;;
  116) ICON="󰖕"; COLOR="$SKY" ;;
  119|122) ICON="󰖐"; COLOR="$SUBTEXT1" ;;
  143|248|260) ICON="󰖑"; COLOR="$SUBTEXT0" ;;
  200|386|389|392|395) ICON="󰖓"; COLOR="$PEACH" ;;
  176|263|266|281|284|293|296|299|302|305|308|311|353|356|359) ICON="󰖗"; COLOR="$BLUE" ;;
  179|182|185|227|230|320|323|326|329|332|335|338|368|371|374|377) ICON="󰖘"; COLOR="$LAVENDER" ;;
  *) ICON="󰔏"; COLOR="$SKY" ;;
esac

sketchybar \
  --set weather icon="$ICON" icon.color="$COLOR" label="${TEMP}°C" \
  --set weather.location label="$LOCATION" \
  --set weather.condition icon="$ICON" icon.color="$COLOR" label="$DESC" \
  --set weather.feels label="Feels like: ${FEELS}°C" \
  --set weather.details label="Humidity ${HUMIDITY}% · Wind ${WIND} km/h"
