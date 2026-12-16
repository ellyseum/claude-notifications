# notifications

[![quality](https://github.com/ellyseum/claude-notifications/actions/workflows/quality.yml/badge.svg)](https://github.com/ellyseum/claude-notifications/actions/workflows/quality.yml)
[![license](https://img.shields.io/github/license/ellyseum/claude-notifications)](LICENSE)

A Claude Code plugin that plays chiptune jingles through the system speaker, shows OS dialogs and toasts, and runs configurable actions when a task finishes, based on how long it took.

## Status

An experiment from February 2026, not maintained. The hooks are bash scripts that need `jq`; sounds play through `powershell.exe` (`[console]::beep()`), so they work on Windows and WSL only. Dialogs use PowerShell on Windows, `osascript` on macOS and `notify-send` on Linux. A Node port of this plugin that avoids bash lives in [ellyseum/claude-plugins-v2](https://github.com/ellyseum/claude-plugins-v2).

## Install

```
/plugin marketplace add ellyseum/claude-notifications
/plugin install notifications@ellyseum-claude-notifications
```

## Skills

| Skill | Does |
|---|---|
| `/play [sound]` | plays a jingle from `sounds.json` (zelda, mario, victory, coin, and others) |
| `/add-sound <name> <notes>` | adds a custom jingle to the library |
| `/notify [dialog\|toast] "message"` | shows an OS dialog or toast |
| `/timer-config` | configures duration-based actions |

## Timer rules

The plugin records when each prompt starts and, when Claude stops, picks the first rule in `.claude/timer.json` (project) or `~/.claude/timer.json` (global) whose duration range matches. A rule can beep a jingle, show a notification or run a command. `timer.example.json` shows the shape.

## Files

| Path | Contents |
|---|---|
| `hooks/` | SessionStart, PreToolUse (skills), UserPromptSubmit and Stop hooks |
| `skills/` | the four skills |
| `sounds.json` | jingle library: notes, aliases, random pickers |
| `timer.example.json` | sample timer rules |

This repository does not accept outside contributions; issues are welcome.

By [ellyseum](https://github.com/ellyseum).
