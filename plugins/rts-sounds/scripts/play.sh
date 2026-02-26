#!/bin/bash
# Play a sound for a Claude Code hook event.
# Usage: play.sh <event_type>
#   event_type: ready | yes | what | complete | error | beep
#
# Config: ~/.claude/rts-sounds.json (optional, defaults apply if missing)
# Mute:   ~/.claude/rts-muted (touch to mute, rm to unmute)

set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SOUNDS_DIR="$SCRIPT_DIR/../sounds"
CONFIG_FILE="$HOME/.claude/rts-sounds.json"
MUTE_FILE="$HOME/.claude/rts-muted"
LAST_SOUND_FILE="$HOME/.claude/.rts-last-sound"
SPAM_FILE="$HOME/.claude/.rts-spam-times"

EVENT="${1:-}"
[ -z "$EVENT" ] && exit 0

# --- Mute check ---
[ -f "$MUTE_FILE" ] && exit 0

# --- Read config (pure bash JSON parsing for simple flat values) ---
# Defaults
VOLUME="0.7"
PACK="mixed"
HEADPHONES_ONLY="false"
USE_SFX_DEVICE="false"
CAT_ENABLED="true"

if [ -f "$CONFIG_FILE" ]; then
  # Extract volume
  val=$(grep -o '"volume"[[:space:]]*:[[:space:]]*[0-9.]*' "$CONFIG_FILE" | head -1 | grep -o '[0-9.]*$')
  [ -n "$val" ] && VOLUME="$val"

  # Extract pack
  val=$(grep -o '"pack"[[:space:]]*:[[:space:]]*"[^"]*"' "$CONFIG_FILE" | head -1 | sed 's/.*"pack"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/')
  [ -n "$val" ] && PACK="$val"

  # Extract headphones_only
  val=$(grep -o '"headphones_only"[[:space:]]*:[[:space:]]*[a-z]*' "$CONFIG_FILE" | head -1 | grep -o '[a-z]*$')
  [ -n "$val" ] && HEADPHONES_ONLY="$val"

  # Extract use_sound_effects_device
  val=$(grep -o '"use_sound_effects_device"[[:space:]]*:[[:space:]]*[a-z]*' "$CONFIG_FILE" | head -1 | grep -o '[a-z]*$') || true
  [ -n "${val:-}" ] && USE_SFX_DEVICE="$val"

  # Check if this event category is disabled
  # Look for "ready": false (etc) — match the event name as a key
  cat_val=$(grep -o "\"$EVENT\"[[:space:]]*:[[:space:]]*[a-z]*" "$CONFIG_FILE" | head -1 | grep -o '[a-z]*$') || true
  [ -n "${cat_val:-}" ] && CAT_ENABLED="$cat_val"
fi

# --- Category check ---
[ "$CAT_ENABLED" = "false" ] && exit 0

# --- Spam detection (only for "yes" event) ---
if [ "$EVENT" = "yes" ]; then
  now=$(date +%s)
  threshold=3
  window=10

  # Append current timestamp
  echo "$now" >> "$SPAM_FILE" 2>/dev/null

  # Count recent timestamps within window
  recent=0
  if [ -f "$SPAM_FILE" ]; then
    while IFS= read -r ts; do
      [ -z "$ts" ] && continue
      diff=$((now - ts))
      if [ "$diff" -le "$window" ]; then
        recent=$((recent + 1))
      fi
    done < "$SPAM_FILE"

    # Prune old entries (keep only those within window)
    tmpfile=$(mktemp)
    while IFS= read -r ts; do
      [ -z "$ts" ] && continue
      diff=$((now - ts))
      [ "$diff" -le "$window" ] && echo "$ts"
    done < "$SPAM_FILE" > "$tmpfile"
    mv "$tmpfile" "$SPAM_FILE"
  fi

  # Switch to spam category if threshold exceeded
  if [ "$recent" -ge "$threshold" ]; then
    EVENT="spam"
  fi
fi

# --- Headphones-only check (macOS only) ---
if [ "$HEADPHONES_ONLY" = "true" ] && [ "$(uname)" = "Darwin" ]; then
  default_output=$(system_profiler SPAudioDataType 2>/dev/null | grep -B10 -A5 "Default Output Device: Yes" | tr '[:upper:]' '[:lower:]')
  if echo "$default_output" | grep -q "transport: built-in" && echo "$default_output" | grep -q "speaker"; then
    exit 0  # Built-in speakers, skip
  fi
fi

# --- Collect candidates from manifests ---
shopt -s nullglob

collect_from_pack() {
  local pack_dir="$1"
  local manifest="$pack_dir/manifest.json"
  [ ! -f "$manifest" ] && return

  # Extract sound files for this event category from manifest
  # Parse the category array: "ready": ["File1.wav", "File2.wav"]
  # Handles both single-line and multi-line arrays
  local in_category=false
  while IFS= read -r line; do
    if echo "$line" | grep -q "\"$EVENT\""; then
      in_category=true
      # Check if the entire array is on this same line (single-line format)
      if echo "$line" | grep -q '\]'; then
        # Extract all .wav filenames from this line
        while IFS= read -r fname; do
          [ -n "${fname:-}" ] && [ -f "$pack_dir/$fname" ] && candidates+=("$pack_dir/$fname")
        done < <(echo "$line" | grep -o '"[^"]*\.wav"' | tr -d '"')
        break
      fi
      continue
    fi
    if $in_category; then
      # End of array
      if echo "$line" | grep -q ']'; then
        # Check if this line also has a filename
        local fname
        fname=$(echo "$line" | grep -o '"[^"]*\.wav"' | tr -d '"') || true
        [ -n "${fname:-}" ] && [ -f "$pack_dir/$fname" ] && candidates+=("$pack_dir/$fname")
        break
      fi
      # Extract filename from line like:  "PeonYes1.wav",
      local fname
      fname=$(echo "$line" | grep -o '"[^"]*\.wav"' | tr -d '"') || true
      [ -n "${fname:-}" ] && [ -f "$pack_dir/$fname" ] && candidates+=("$pack_dir/$fname")
    fi
  done < "$manifest"
}

candidates=()

if [ "$PACK" = "mixed" ]; then
  for pack_dir in "$SOUNDS_DIR"/*/; do
    collect_from_pack "$pack_dir"
  done
else
  collect_from_pack "$SOUNDS_DIR/$PACK"
fi

[ ${#candidates[@]} -eq 0 ] && exit 0

# --- No-repeat: filter out last played sound ---
if [ ${#candidates[@]} -gt 1 ] && [ -f "$LAST_SOUND_FILE" ]; then
  last_sound=$(cat "$LAST_SOUND_FILE" 2>/dev/null) || true
  filtered=()
  for c in "${candidates[@]}"; do
    [ "$c" != "${last_sound:-}" ] && filtered+=("$c")
  done
  [ ${#filtered[@]} -gt 0 ] && candidates=("${filtered[@]}")
fi

# --- Pick random ---
FILE="${candidates[$((RANDOM % ${#candidates[@]}))]}"

# --- Save last played ---
echo "$FILE" > "$LAST_SOUND_FILE" 2>/dev/null

# --- Play with volume ---
case "$(uname)" in
  Darwin)
    if [ "$USE_SFX_DEVICE" = "true" ]; then
      sfx_device=$(defaults read com.apple.systemsound "com.apple.sound.beep.sound.output" 2>/dev/null | tr -d '"' || true)
      if [ -n "${sfx_device:-}" ]; then
        afplay -v "$VOLUME" --audio-device "$sfx_device" "$FILE" &
      else
        afplay -v "$VOLUME" "$FILE" &
      fi
    else
      afplay -v "$VOLUME" "$FILE" &
    fi ;;
  Linux)
    # paplay volume is 0-65536, convert from 0.0-1.0
    if command -v paplay &>/dev/null; then
      pa_vol=$(awk "BEGIN {printf \"%d\", $VOLUME * 65536}")
      paplay --volume="$pa_vol" "$FILE" &
    elif command -v aplay &>/dev/null; then
      aplay -q "$FILE" &  # aplay has no volume flag
    elif command -v mpv &>/dev/null; then
      mpv_vol=$(awk "BEGIN {printf \"%d\", $VOLUME * 100}")
      mpv --no-terminal --no-video --volume="$mpv_vol" "$FILE" &
    fi ;;
  MINGW*|MSYS*|CYGWIN*)
    powershell.exe -c "(New-Object Media.SoundPlayer '$FILE').PlaySync()" & ;;
esac

exit 0
