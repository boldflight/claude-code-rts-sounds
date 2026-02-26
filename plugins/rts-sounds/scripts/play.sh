#!/bin/bash
# Play a sound for a Claude Code hook event.
# Usage: play.sh <event_type>
#   event_type: ready | yes | what | complete | error | beep
#
# Randomly picks between Warcraft Peon, StarCraft SCV, and Star Trek sounds.
# Each event maps to thematically appropriate sounds from each universe.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SOUNDS_DIR="$SCRIPT_DIR/../sounds"
MUTE_FILE="$HOME/.claude/rts-muted"

# Mute mode: exit silently if mute file exists
# Toggle with: touch ~/.claude/rts-muted | rm ~/.claude/rts-muted
[ -f "$MUTE_FILE" ] && exit 0

EVENT="$1"
[ -z "$EVENT" ] && exit 0

shopt -s nullglob

pick_random() {
  local files=("$@")
  [ ${#files[@]} -eq 0 ] && return 1
  echo "${files[$((RANDOM % ${#files[@]}))]}"
}

play_file() {
  local f="$1"
  [ -z "$f" ] && return
  case "$(uname)" in
    Darwin) afplay "$f" & ;;
    Linux)
      if command -v paplay &>/dev/null; then paplay "$f" &
      elif command -v aplay &>/dev/null; then aplay -q "$f" &
      elif command -v mpv &>/dev/null; then mpv --no-terminal --no-video "$f" &
      fi ;;
    MINGW*|MSYS*|CYGWIN*)
      powershell.exe -c "(New-Object Media.SoundPlayer '$f').PlaySync()" & ;;
  esac
}

# Map events to sound candidates from all three universes
case "$EVENT" in
  ready)
    # Session start: "Something need doing?" / "SCV ready" / TNG chirp
    candidates=(
      "$SOUNDS_DIR"/peon/PeonReady*.wav
      "$SOUNDS_DIR"/scv/SCVReady*.wav
      "$SOUNDS_DIR"/trek/TrekChirp.wav
    )
    ;;
  yes)
    # Prompt submitted: "Work work" / "Yes sir" / LCARS beep
    candidates=(
      "$SOUNDS_DIR"/peon/PeonYes[0-9]*.wav
      "$SOUNDS_DIR"/scv/SCVYes*.wav
      "$SOUNDS_DIR"/trek/TrekBeep5.wav
      "$SOUNDS_DIR"/trek/TrekBeep1.wav
    )
    ;;
  what)
    # Notification: "Huh?" / "What?" / Alert sound
    candidates=(
      "$SOUNDS_DIR"/peon/PeonWhat*.wav
      "$SOUNDS_DIR"/scv/SCVWhat*.wav
      "$SOUNDS_DIR"/trek/TrekHail.wav
      "$SOUNDS_DIR"/trek/TrekAlertUser.wav
    )
    ;;
  complete)
    # Stop/done: "Job's done!" / SCV complete / "Program complete"
    candidates=(
      "$SOUNDS_DIR"/peon/PeonBuildingComplete*.wav
      "$SOUNDS_DIR"/scv/SCVComplete*.wav
      "$SOUNDS_DIR"/trek/TrekProgramComplete.wav
      "$SOUNDS_DIR"/trek/TrekDataTransmitted.wav
    )
    ;;
  error)
    # Tool failure: Peon pissed / SCV error / Trek alert
    candidates=(
      "$SOUNDS_DIR"/peon/PeonPissed*.wav
      "$SOUNDS_DIR"/scv/SCVError*.wav
      "$SOUNDS_DIR"/scv/SCVErr*.wav
      "$SOUNDS_DIR"/trek/TrekBeep55.wav
    )
    ;;
  beep)
    # Misc working sounds
    candidates=(
      "$SOUNDS_DIR"/trek/TrekBeep1.wav
      "$SOUNDS_DIR"/trek/TrekBeep5.wav
      "$SOUNDS_DIR"/trek/TrekBeep10.wav
      "$SOUNDS_DIR"/trek/TrekWorking.wav
    )
    ;;
  *)
    # Fallback: try all dirs with prefix match
    candidates=(
      "$SOUNDS_DIR"/peon/${EVENT}*.wav
      "$SOUNDS_DIR"/scv/${EVENT}*.wav
      "$SOUNDS_DIR"/trek/${EVENT}*.wav
    )
    ;;
esac

FILE=$(pick_random "${candidates[@]}")
play_file "$FILE"
exit 0
