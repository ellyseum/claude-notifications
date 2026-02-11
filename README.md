# claude-notifications

Sounds, OS notifications, and task timing for Claude Code.

## Skills

- `/play [sound]` — Play chiptune jingles via system speaker (zelda, mario, victory, coin, etc.)
- `/add-sound <name> <notes>` — Add custom sounds to the jingle library
- `/notify [dialog|toast] "message"` — Show OS-level notifications (dialog or toast)
- `/timer-config` — Configure duration-based actions (sounds, notifications, custom commands)

## How It Works

**Sounds** play through `[console]::beep()` on Windows/WSL via PowerShell. The jingle library (`sounds.json`) supports multi-part melodies, aliases, and random pickers.

**Notifications** show native OS dialogs (Windows MessageBox, macOS display dialog, Linux notify-send) or passive toast notifications.

**Timer** records when each prompt starts and triggers configurable actions when Claude finishes. Rules in `.claude/timer.json` or `~/.claude/timer.json` map duration ranges to sounds, notifications, or custom commands.

## Install

```
claude plugin add ellyseum/claude-plugins claude-notifications
```

## License

MIT
