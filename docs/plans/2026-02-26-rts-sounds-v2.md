# RTS Sounds v2 — Config, Packs & Polish

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Add a JSON config system to rts-sounds so users can control volume, select packs (per-session identity), toggle event categories, and get no-repeat playback — without losing the plugin's simplicity.

**Architecture:** A single `~/.claude/rts-sounds.json` config file read by the existing `play.sh` on every invocation. No new languages, no daemons, no network calls. Pack manifests (`manifest.json` in each `sounds/<pack>/` dir) replace hardcoded globs. Existing mute file (`~/.claude/rts-muted`) stays as-is for backward compat. Skills provide slash commands for config changes.

**Tech Stack:** Bash (play.sh), JSON (config + manifests), macOS `afplay` / Linux `paplay`/`aplay`/`mpv`

**Repo root:** `/Users/douglas/Developer/claude-code-rts-sounds`
**Plugin root:** `/Users/douglas/Developer/claude-code-rts-sounds/plugins/rts-sounds`

---

## Current State

```
plugins/rts-sounds/
├── .claude-plugin/plugin.json
├── hooks/hooks.json          # 5 hook events → play.sh <event>
├── scripts/play.sh           # 111 lines, hardcoded glob patterns per event
├── skills/mute/SKILL.md      # touch ~/.claude/rts-muted
├── skills/unmute/SKILL.md    # rm ~/.claude/rts-muted
└── sounds/
    ├── peon/   (9 .wav)
    ├── scv/    (20 .wav)
    └── trek/   (12 .wav)
```

## Target State

```
plugins/rts-sounds/
├── .claude-plugin/plugin.json
├── hooks/hooks.json
├── scripts/play.sh           # Reads config, reads manifests, no-repeat, volume
├── skills/
│   ├── mute/SKILL.md
│   ├── unmute/SKILL.md
│   └── config/SKILL.md       # NEW — view/change config via slash command
└── sounds/
    ├── peon/
    │   ├── manifest.json     # NEW — maps event categories to sound files
    │   └── *.wav
    ├── scv/
    │   ├── manifest.json
    │   └── *.wav
    └── trek/
        ├── manifest.json
        └── *.wav

~/.claude/rts-sounds.json     # NEW — user config (created on first run with defaults)
~/.claude/rts-muted           # EXISTING — backward compat mute toggle
~/.claude/.rts-last-sound     # NEW — last played file path (for no-repeat)
```

## Config File: `~/.claude/rts-sounds.json`

```json
{
  "volume": 0.7,
  "pack": "mixed",
  "headphones_only": false,
  "categories": {
    "ready": true,
    "yes": true,
    "what": true,
    "complete": true,
    "error": true
  }
}
```

- **volume** (0.0–1.0): Passed to `afplay -v` on macOS, `paplay --volume` on Linux. Default `0.7`.
- **pack** (`"mixed"` | `"peon"` | `"scv"` | `"trek"`): Which pack(s) to draw from. `"mixed"` picks from all. Default `"mixed"`.
- **headphones_only** (boolean): If `true`, skip playback when macOS default output is built-in speakers. Default `false`.
- **categories** (object): Per-event toggles. If a category is `false`, that event is silenced. Default all `true`.

Config file is optional — if missing, defaults apply. Created with defaults on first `/rts-sounds:config` invocation.

## Pack Manifest: `sounds/<pack>/manifest.json`

```json
{
  "name": "peon",
  "display_name": "Warcraft Peon",
  "categories": {
    "ready": ["PeonReady1.wav"],
    "yes": ["PeonYes1.wav", "PeonYes2.wav", "PeonYes3.wav"],
    "what": ["PeonWhat1.wav", "PeonWhat3.wav"],
    "complete": ["PeonBuildingComplete1.wav"],
    "error": ["PeonPissed1.wav"],
    "spam": ["PeonYesAttack1.wav"]
  }
}
```

- File paths are relative to the pack directory.
- `spam` is a bonus category for rapid-fire prompts (annoyed mode). Optional.
- Adding a new pack = new directory + manifest.json + sound files. No script changes needed.

---

## Task 1: Create pack manifests for existing sounds

**Files:**
- Create: `plugins/rts-sounds/sounds/peon/manifest.json`
- Create: `plugins/rts-sounds/sounds/scv/manifest.json`
- Create: `plugins/rts-sounds/sounds/trek/manifest.json`

These manifests capture the current hardcoded glob logic from `play.sh` into data.

**Step 1: Create peon manifest**

```json
{
  "name": "peon",
  "display_name": "Warcraft Peon",
  "categories": {
    "ready": ["PeonReady1.wav"],
    "yes": ["PeonYes1.wav", "PeonYes2.wav", "PeonYes3.wav"],
    "what": ["PeonWhat1.wav", "PeonWhat3.wav"],
    "complete": ["PeonBuildingComplete1.wav"],
    "error": ["PeonPissed1.wav"],
    "spam": ["PeonYesAttack1.wav"]
  }
}
```

**Step 2: Create scv manifest**

```json
{
  "name": "scv",
  "display_name": "StarCraft SCV",
  "categories": {
    "ready": ["SCVReady1.wav"],
    "yes": ["SCVYes1.wav", "SCVYes2.wav", "SCVYes3.wav"],
    "what": ["SCVWhat1.wav", "SCVWhat2.wav", "SCVWhat3.wav", "SCVWhat4.wav"],
    "complete": ["SCVComplete1.wav"],
    "error": ["SCVError1.wav", "SCVError2.wav", "SCVErr1.wav", "SCVErr2.wav"],
    "spam": ["SCVPissed1.wav", "SCVPissed2.wav", "SCVPissed3.wav"]
  }
}
```

Note: `SCVMove1.wav`, `SCVReport1-3.wav` are not mapped to current events. They can be added to future categories or left as available extras.

**Step 3: Create trek manifest**

```json
{
  "name": "trek",
  "display_name": "Star Trek TNG",
  "categories": {
    "ready": ["TrekChirp.wav"],
    "yes": ["TrekBeep5.wav", "TrekBeep1.wav"],
    "what": ["TrekHail.wav", "TrekAlertUser.wav"],
    "complete": ["TrekProgramComplete.wav", "TrekDataTransmitted.wav"],
    "error": ["TrekBeep55.wav", "TrekRedAlert.wav"],
    "beep": ["TrekBeep1.wav", "TrekBeep5.wav", "TrekBeep10.wav", "TrekWorking.wav"]
  }
}
```

Note: `TrekTransporter.wav` not mapped — available for future use.

**Step 4: Commit**

```bash
git add plugins/rts-sounds/sounds/*/manifest.json
git commit -m "feat: add pack manifests for peon, scv, and trek"
```

---

## Task 2: Rewrite play.sh to use config + manifests

**Files:**
- Modify: `plugins/rts-sounds/scripts/play.sh`

This is the core rewrite. The new script:
1. Reads `~/.claude/rts-sounds.json` (or uses defaults)
2. Checks mute file, headphones-only, category toggle
3. Collects candidates from manifest(s) based on pack selection
4. No-repeat: skips the last-played sound
5. Plays with volume control

**Step 1: Write the new play.sh**

Replace the entire file with:

```bash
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

EVENT="$1"
[ -z "${EVENT:-}" ] && exit 0

# --- Mute check ---
[ -f "$MUTE_FILE" ] && exit 0

# --- Read config (pure bash JSON parsing for simple flat values) ---
# Defaults
VOLUME="0.7"
PACK="mixed"
HEADPHONES_ONLY="false"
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

  # Check if this event category is disabled
  # Look for "ready": false (etc) — match the event name as a key
  cat_val=$(grep -o "\"$EVENT\"[[:space:]]*:[[:space:]]*[a-z]*" "$CONFIG_FILE" | head -1 | grep -o '[a-z]*$')
  [ -n "$cat_val" ] && CAT_ENABLED="$cat_val"
fi

# --- Category check ---
[ "$CAT_ENABLED" = "false" ] && exit 0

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
  local in_category=false
  while IFS= read -r line; do
    if echo "$line" | grep -q "\"$EVENT\""; then
      in_category=true
      continue
    fi
    if $in_category; then
      # End of array
      if echo "$line" | grep -q ']'; then
        # Check if this line also has a filename
        fname=$(echo "$line" | grep -o '"[^"]*\.wav"' | tr -d '"')
        [ -n "$fname" ] && [ -f "$pack_dir/$fname" ] && candidates+=("$pack_dir/$fname")
        break
      fi
      # Extract filename from line like:  "PeonYes1.wav",
      fname=$(echo "$line" | grep -o '"[^"]*\.wav"' | tr -d '"')
      [ -n "$fname" ] && [ -f "$pack_dir/$fname" ] && candidates+=("$pack_dir/$fname")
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
  last_sound=$(cat "$LAST_SOUND_FILE" 2>/dev/null)
  filtered=()
  for c in "${candidates[@]}"; do
    [ "$c" != "$last_sound" ] && filtered+=("$c")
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
    afplay -v "$VOLUME" "$FILE" & ;;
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
```

**Step 2: Verify the script is executable**

Run: `chmod +x plugins/rts-sounds/scripts/play.sh`

**Step 3: Manual smoke test**

Run: `plugins/rts-sounds/scripts/play.sh ready`
Expected: Hear a sound at 70% volume (default). Verify `~/.claude/.rts-last-sound` was created.

Run: `plugins/rts-sounds/scripts/play.sh ready`
Expected: Hear a different sound than the first (no-repeat). If the pack only has one ready sound, same sound is fine.

**Step 4: Test with config overrides**

Create a temp config:
```bash
echo '{"volume": 0.3, "pack": "trek", "categories": {"ready": true, "yes": false}}' > ~/.claude/rts-sounds.json
```

Run: `plugins/rts-sounds/scripts/play.sh ready`
Expected: Hear a Trek sound at low volume.

Run: `plugins/rts-sounds/scripts/play.sh yes`
Expected: Silence (category disabled).

Clean up: `rm ~/.claude/rts-sounds.json`

**Step 5: Commit**

```bash
git add plugins/rts-sounds/scripts/play.sh
git commit -m "feat: rewrite play.sh with config, manifests, volume, and no-repeat"
```

---

## Task 3: Add the /config skill

**Files:**
- Create: `plugins/rts-sounds/skills/config/SKILL.md`

This skill lets users view and modify settings via `/rts-sounds:config`.

**Step 1: Create the skill**

```markdown
---
name: config
description: View or change RTS sounds settings — volume, pack, headphones-only, event toggles
allowed-tools: Bash, Read, Edit, Write
user_invocable: true
---

# RTS Sounds Config

Config file: `~/.claude/rts-sounds.json`

## If user wants to VIEW current config

Read `~/.claude/rts-sounds.json` using the Read tool. If the file doesn't exist, report defaults:
- volume: 0.7
- pack: mixed
- headphones_only: false
- categories: all enabled

## If user wants to CHANGE config

1. Read `~/.claude/rts-sounds.json` (or create it with defaults if missing)
2. Edit the requested field(s) using the Edit tool
3. Confirm the change

## Available settings

- **volume** (0.0–1.0): Sound volume. Example: `0.5`
- **pack** (`mixed`, `peon`, `scv`, `trek`): Which sound universe to use. `mixed` picks randomly from all.
- **headphones_only** (true/false): Only play when headphones/external audio detected (macOS).
- **categories**: Toggle individual events:
  - `ready` — session start
  - `yes` — prompt submitted
  - `what` — notification
  - `complete` — task done
  - `error` — tool failure

## Default config (create if missing)

```json
{
  "volume": 0.7,
  "pack": "mixed",
  "headphones_only": false,
  "categories": {
    "ready": true,
    "yes": true,
    "what": true,
    "complete": true,
    "error": true
  }
}
```

Changes take effect immediately — no restart needed.
```

**Step 2: Commit**

```bash
git add plugins/rts-sounds/skills/config/SKILL.md
git commit -m "feat: add /config skill for viewing and changing settings"
```

---

## Task 4: Update mute/unmute skills to mention config

**Files:**
- Modify: `plugins/rts-sounds/skills/mute/SKILL.md`
- Modify: `plugins/rts-sounds/skills/unmute/SKILL.md`

Minor update — mention `/rts-sounds:config` for finer-grained control.

**Step 1: Update mute skill**

```markdown
---
name: mute
description: Mute RTS sounds
allowed-tools: Bash
user_invocable: true
---

Mute RTS sounds by creating the mute file:

!`touch ~/.claude/rts-muted`

RTS sounds are now muted. Run `/rts-sounds:unmute` to re-enable, or `/rts-sounds:config` to toggle individual events.
```

**Step 2: Update unmute skill**

```markdown
---
name: unmute
description: Unmute RTS sounds
allowed-tools: Bash
user_invocable: true
---

Unmute RTS sounds by removing the mute file:

!`rm -f ~/.claude/rts-muted`

RTS sounds are now unmuted. Run `/rts-sounds:mute` to silence them, or `/rts-sounds:config` to adjust volume and settings.
```

**Step 3: Commit**

```bash
git add plugins/rts-sounds/skills/mute/SKILL.md plugins/rts-sounds/skills/unmute/SKILL.md
git commit -m "chore: update mute/unmute skills to reference /config"
```

---

## Task 5: Add macOS Sound Effects device routing

**Files:**
- Modify: `plugins/rts-sounds/scripts/play.sh` (the Darwin case in play)

On macOS, `afplay` defaults to the system default output device. But macOS has a separate "Sound Effects" device (System Settings > Sound > "Play sound effects through"). Using `--audio-device` with `afplay` lets us route to that device so notification sounds don't interrupt music playback volume.

**Step 1: Add config field**

Add `"use_sound_effects_device": false` to the config defaults (in `config/SKILL.md` and in `play.sh` defaults section).

In `play.sh`, after reading other config values, add:

```bash
# Extract use_sound_effects_device
USE_SFX_DEVICE="false"
if [ -f "$CONFIG_FILE" ]; then
  val=$(grep -o '"use_sound_effects_device"[[:space:]]*:[[:space:]]*[a-z]*' "$CONFIG_FILE" | head -1 | grep -o '[a-z]*$')
  [ -n "$val" ] && USE_SFX_DEVICE="$val"
fi
```

**Step 2: Modify the Darwin playback case**

Replace the simple `afplay -v "$VOLUME" "$FILE" &` with:

```bash
Darwin)
  if [ "$USE_SFX_DEVICE" = "true" ]; then
    # Find the Sound Effects device name
    sfx_device=$(defaults read com.apple.systemsound "com.apple.sound.beep.sound.output" 2>/dev/null | tr -d '"' || true)
    if [ -n "$sfx_device" ]; then
      afplay -v "$VOLUME" --audio-device "$sfx_device" "$FILE" &
    else
      afplay -v "$VOLUME" "$FILE" &
    fi
  else
    afplay -v "$VOLUME" "$FILE" &
  fi ;;
```

**Step 3: Update config skill defaults**

Add `"use_sound_effects_device": false` to the default config block in `skills/config/SKILL.md` and to the available settings list:
- **use_sound_effects_device** (true/false): Route through macOS Sound Effects device instead of default output. Keeps notification sounds separate from music. macOS only.

**Step 4: Test**

Run: `plugins/rts-sounds/scripts/play.sh ready`
Expected: Plays through default device (use_sound_effects_device defaults to false).

**Step 5: Commit**

```bash
git add plugins/rts-sounds/scripts/play.sh plugins/rts-sounds/skills/config/SKILL.md
git commit -m "feat: add macOS Sound Effects device routing option"
```

---

## Task 6: Add spam/annoyed detection

**Files:**
- Modify: `plugins/rts-sounds/scripts/play.sh`

If the user sends 3+ prompts within 10 seconds, play from the `spam` category instead of `yes`. This uses the `spam` sounds already mapped in manifests (PeonYesAttack, SCVPissed, etc).

**Step 1: Add timestamp tracking**

After the mute check in `play.sh`, add:

```bash
SPAM_FILE="$HOME/.claude/.rts-spam-times"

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
```

**Step 2: Test**

Run 4 times rapidly (within 10 seconds):
```bash
for i in 1 2 3 4; do plugins/rts-sounds/scripts/play.sh yes; done
```
Expected: First 2 play normal "yes" sounds. 3rd and 4th play "spam" sounds (angry peon, pissed SCV, etc).

**Step 3: Commit**

```bash
git add plugins/rts-sounds/scripts/play.sh
git commit -m "feat: add spam detection — annoyed sounds on rapid prompts"
```

---

## Task 7: Update README

**Files:**
- Modify: `README.md`

**Step 1: Rewrite README to document all new features**

Update the README to cover:
- Config section (replace simple Mute section with full Configuration section)
- Pack selection
- Volume control
- Headphones-only mode
- Per-category toggles
- No-repeat behavior
- Spam detection
- Slash commands: `/rts-sounds:mute`, `/rts-sounds:unmute`, `/rts-sounds:config`
- Adding custom packs (manifest.json format)
- Keep: Sound Map table, Install sections, Platform Support, Sound Sources, License

**Step 2: Commit**

```bash
git add README.md
git commit -m "docs: update README for v2 config, packs, and features"
```

---

## Task 8: End-to-end smoke test

No files changed — just verify everything works together.

**Step 1: Clean slate**

```bash
rm -f ~/.claude/rts-sounds.json ~/.claude/.rts-last-sound ~/.claude/.rts-spam-times
```

**Step 2: Test defaults (no config file)**

```bash
plugins/rts-sounds/scripts/play.sh ready     # Should play at 0.7 volume, mixed pack
plugins/rts-sounds/scripts/play.sh complete   # Should play a different sound
plugins/rts-sounds/scripts/play.sh error      # Should work
```

**Step 3: Test pack selection**

```bash
echo '{"volume": 0.5, "pack": "peon"}' > ~/.claude/rts-sounds.json
plugins/rts-sounds/scripts/play.sh ready      # Should be Peon only
plugins/rts-sounds/scripts/play.sh yes        # Should be Peon only
```

**Step 4: Test category toggle**

```bash
echo '{"volume": 0.5, "pack": "mixed", "categories": {"yes": false}}' > ~/.claude/rts-sounds.json
plugins/rts-sounds/scripts/play.sh yes        # Should be silent
plugins/rts-sounds/scripts/play.sh ready      # Should play
```

**Step 5: Test mute backward compat**

```bash
touch ~/.claude/rts-muted
plugins/rts-sounds/scripts/play.sh ready      # Should be silent
rm ~/.claude/rts-muted
plugins/rts-sounds/scripts/play.sh ready      # Should play
```

**Step 6: Test no-repeat**

```bash
rm -f ~/.claude/rts-sounds.json
# Use trek pack (only 1 ready sound — TrekChirp) to verify no-repeat doesn't break with single candidate
echo '{"pack": "trek"}' > ~/.claude/rts-sounds.json
plugins/rts-sounds/scripts/play.sh ready      # TrekChirp.wav
plugins/rts-sounds/scripts/play.sh ready      # TrekChirp.wav again (only 1 candidate, no-repeat gracefully allows it)
```

**Step 7: Clean up**

```bash
rm -f ~/.claude/rts-sounds.json ~/.claude/.rts-last-sound ~/.claude/.rts-spam-times
```

---

## Task 9: Push and update installed plugin

**Step 1: Push**

```bash
git push origin main
```

**Step 2: Update local install**

```
/plugin update rts-sounds@claude-code-rts-sounds
```

Or manually pull in `~/.claude/plugins/marketplaces/claude-code-rts-sounds/`.

**Step 3: Verify in a new Claude Code session**

- `/rts-sounds:config` — should report defaults
- `/rts-sounds:mute` then `/rts-sounds:unmute` — should work
- Sounds should play on events

---

## Future Ideas (not in this plan)

- **More packs**: Zerg, Protoss, Marine, Red Alert, Halo, Portal GLaDOS — source clean audio from original game files
- **Pack rotation**: Random pack per session (each background agent gets a different identity)
- **Per-session pack assignment**: `CLAUDE_RTS_PACK=scv` env var override, so you can make one worktree a Peon and another an SCV
- **Silent window**: Suppress "complete" sounds for tasks shorter than N seconds
- **Custom user packs**: `~/.claude/rts-sounds/packs/` directory for user-added packs outside the plugin
