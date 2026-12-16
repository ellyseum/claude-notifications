---
name: timer-config
description: Configure task timing rules for the current project or globally
---

## Instructions

Configure how the notifications plugin responds to different task durations.

### Usage

- `/timer-config` - Show current config and options
- `/timer-config setup` - Interactive setup for this project
- `/timer-config global` - Edit global config (~/.claude/timer.json)
- `/timer-config disable` - Disable timer for this project
- `/timer-config enable` - Enable timer for this project

### Config Location

- **Project**: `.claude/timer.json` (takes priority)
- **Global**: `~/.claude/timer.json`

### Config Format

```json
{
  "enabled": true,
  "rules": [
    {
      "min_seconds": 0,
      "max_seconds": 5,
      "action": "none"
    },
    {
      "min_seconds": 5,
      "max_seconds": 30,
      "action": "beep",
      "sound": "coin",
      "message": "Quick task!"
    },
    {
      "min_seconds": 30,
      "max_seconds": 120,
      "action": "beep",
      "sound": "zelda",
      "message": "Task complete!"
    },
    {
      "min_seconds": 120,
      "max_seconds": null,
      "action": "beep",
      "sound": "victory",
      "message": "Big task finished!"
    }
  ]
}
```

### Rule Fields

| Field | Description |
|-------|-------------|
| `min_seconds` | Minimum duration to trigger this rule |
| `max_seconds` | Maximum duration (null = no limit) |
| `action` | `none`, `beep`, `sound`, `message` |
| `sound` | Sound name from the notifications sound library |
| `message` | Optional message to show |

### Actions

- **none**: Do nothing
- **beep/sound**: Play a sound from the notifications sound library
- **command/custom**: Run any shell command
- **message**: Just show the message (no sound)

### Custom Commands

Use `action: "command"` with a `command` field. Variables available:
- `${DURATION_SEC}` - Duration in seconds
- `${DURATION_MS}` - Duration in milliseconds
- `${DURATION_STR}` - Formatted string (e.g., "2m 30s")
- `${MESSAGE}` - The message field value

```json
{
  "min_seconds": 60,
  "action": "command",
  "command": "curl -X POST https://api.example.com/notify -d 'Task took ${DURATION_STR}'"
}
```

### Example Configs

**Minimal (just sounds):**
```json
{
  "rules": [
    { "min_seconds": 10, "action": "beep", "sound": "coin" },
    { "min_seconds": 60, "action": "beep", "sound": "victory" }
  ]
}
```

**Productivity tracking:**
```json
{
  "rules": [
    { "min_seconds": 0, "max_seconds": 5, "action": "none" },
    { "min_seconds": 5, "max_seconds": 60, "action": "beep", "sound": "beep" },
    { "min_seconds": 60, "action": "beep", "sound": "zelda", "message": "Long task done!" }
  ]
}
```

**Custom commands (SMS, webhook, etc.):**
```json
{
  "rules": [
    { "min_seconds": 0, "max_seconds": 60, "action": "none" },
    {
      "min_seconds": 60,
      "action": "command",
      "command": "curl -s https://ntfy.sh/mytopic -d 'Claude task done (${DURATION_STR})'"
    }
  ]
}
```

### Implementation

When user runs `/timer-config`:
1. Check for existing config in `.claude/timer.json` and `~/.claude/timer.json`
2. Show current config or "no config found"
3. For `setup`, help user create rules interactively
4. Write config to appropriate location
