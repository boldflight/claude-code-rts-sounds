# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Claude Code plugin that plays RTS and sci-fi sound effects (Warcraft Peon, StarCraft SCV, Star Trek TNG) on Claude Code session events. Pure bash — no build step, no dependencies, no daemon.

## Repository Structure

This is a **Claude Code marketplace plugin** with a two-level layout:

- **Root level:** `.claude-plugin/marketplace.json` defines the marketplace package
- **`plugins/rts-sounds/`**: The actual plugin, containing:
  - `.claude-plugin/plugin.json` — plugin metadata
  - `hooks/hooks.json` — maps 5 Claude Code events to `play.sh` invocations
  - `scripts/play.sh` — core audio engine (~200 lines of bash)
  - `skills/` — slash commands (`/rts-sounds:config`, `mute`, `unmute`)
  - `sounds/{peon,scv,trek}/` — WAV files + `manifest.json` per pack

## How It Works

1. `hooks.json` registers handlers for 5 events: `SessionStart`, `UserPromptSubmit`, `Notification`, `Stop`, `PostToolUseFailure`
2. Each hook calls `play.sh <event>` where event is one of: `ready`, `yes`, `what`, `complete`, `error`
3. `play.sh` reads config from `~/.claude/rts-sounds.json`, checks mute/category toggles, collects candidates from pack manifest(s), applies no-repeat + spam detection, then plays a random sound via platform audio (`afplay` on macOS, `paplay`/`aplay`/`mpv` on Linux, PowerShell on Windows)

## Testing

No automated test framework. Smoke-test by running play.sh directly:

```bash
plugins/rts-sounds/scripts/play.sh ready
plugins/rts-sounds/scripts/play.sh yes
plugins/rts-sounds/scripts/play.sh error
```

## Key Implementation Details

- **Config parsing:** Pure bash `grep`/`sed` against JSON — no `jq` dependency. Keep this pattern when modifying config reading.
- **Manifest format:** Each pack has `manifest.json` mapping event categories (`ready`, `yes`, `what`, `complete`, `error`, `spam`) to arrays of WAV filenames. New packs only need a directory with sounds + manifest.
- **Spam detection:** Tracks rapid `yes` events via `~/.claude/.rts-spam-times`; 3+ within 10 seconds switches to `spam` category (annoyed sounds).
- **No-repeat:** Last played sound stored in `~/.claude/.rts-last-sound`; filtered from candidates when >1 option exists.
- **Runtime files** live in `~/.claude/`: `rts-sounds.json` (config), `rts-muted` (mute toggle), `.rts-last-sound`, `.rts-spam-times`.

## Sound Packs

- `mixed` (default) — draws from all installed packs
- `peon` — Warcraft Peon voice lines
- `scv` — StarCraft SCV voice lines
- `trek` — Star Trek TNG sound effects

## Platform Audio

All playback is backgrounded (`&`) to avoid blocking hooks:
- **macOS:** `afplay -v <volume>` with optional `--audio-device` for Sound Effects device routing
- **Linux:** `paplay` (PulseAudio) > `aplay` (ALSA) > `mpv` fallback chain
- **Windows:** PowerShell `Media.SoundPlayer`

## Conventions

- Sound files are WAV only (`.ogg` and `.mp3` are gitignored)
- Skills are Markdown files at `skills/<name>/SKILL.md` — they define slash commands and their allowed tools
- The `$CLAUDE_PLUGIN_ROOT` variable in hooks.json resolves to the plugin directory at runtime
