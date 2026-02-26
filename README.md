# RTS Sounds for Claude Code

Warcraft Peon, StarCraft SCV, and Star Trek TNG sound effects for Claude Code sessions. Each event randomly picks from all three universes.

Inspired by [this tweet](https://x.com/delba_oliveira/status/2020515023412744477).

## Sound Map

| Event | Peon | SCV | Star Trek |
|-------|------|-----|-----------|
| **Session Start** | "Something need doing?" | "SCV ready, sir" | TNG communicator chirp |
| **Prompt Submit** | "Work work" / "Yes me lord" | "Yes sir" / "Roger" | LCARS beep |
| **Notification** | "Huh?" / "What?" | "Go ahead" / "What you want?" | Hailing beep / Alert |
| **Task Complete** | "Job's done!" | "SCV reporting" | "Program complete" |
| **Tool Failure** | *angry peon grumbling* | "Not enough minerals" | Error tone |

## Install as Plugin

```bash
# Add as a marketplace (once)
/plugin marketplace add boldflight/claude-code-rts-sounds

# Install
/plugin install rts-sounds@claude-code-rts-sounds
```

Or test locally:

```bash
git clone https://github.com/boldflight/claude-code-rts-sounds.git
claude --plugin-dir ./claude-code-rts-sounds
```

## Install Manually

If you prefer not to use the plugin system, copy the sounds and script to `~/.claude/hooks/` and add the hooks to `~/.claude/settings.json`:

```json
{
  "hooks": {
    "SessionStart": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/play.sh ready", "timeout": 5 }] }],
    "UserPromptSubmit": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/play.sh yes", "timeout": 5 }] }],
    "Notification": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/play.sh what", "timeout": 5 }] }],
    "Stop": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/play.sh complete", "timeout": 5 }] }],
    "PostToolUseFailure": [{ "hooks": [{ "type": "command", "command": "~/.claude/hooks/play.sh error", "timeout": 5 }] }]
  }
}
```

## Mute

```bash
# Mute all sessions (including background agents)
touch ~/.claude/rts-muted

# Unmute
rm ~/.claude/rts-muted
```

Takes effect immediately — no restart needed.

## Add Your Own Sounds

Drop `.wav` files into the appropriate `sounds/` subdirectory:

```
sounds/
├── peon/     # Warcraft Peon sounds (PeonYes1.wav, PeonReady1.wav, etc.)
├── scv/      # StarCraft SCV sounds (SCVYes1.wav, SCVReady1.wav, etc.)
└── trek/     # Star Trek sounds (TrekChirp.wav, TrekBeep1.wav, etc.)
```

Naming convention: `<Prefix><Event><Number>.wav`
- Prefix: `Peon`, `SCV`, `Trek` (or add your own universe)
- Event: `Ready`, `Yes`, `What`, `Complete`, `Error`, `Pissed`, etc.
- The play script globs by prefix, so multiple numbered variants get randomly selected

To add a new universe (e.g., Zerg), create `sounds/zerg/` and update `scripts/play.sh` to include the new paths in the `candidates` arrays.

## Platform Support

| Platform | Player |
|----------|--------|
| macOS | `afplay` (built-in) |
| Linux | `paplay`, `aplay`, or `mpv` |
| Windows | PowerShell `Media.SoundPlayer` |

## Sound Sources

- **Warcraft Peon**: [Wowhead Sound Database](https://wowhead.com/sounds/name:peon)
- **StarCraft SCV**: [The Sounds Resource](https://sounds.spriters-resource.com/pc_computer/starcraft/)
- **Star Trek TNG**: [TrekCore Audio](https://www.trekcore.com/audio/)

## License

MIT. Game sound effects belong to their respective copyright holders (Blizzard Entertainment, Paramount). This project is for personal/educational use.
