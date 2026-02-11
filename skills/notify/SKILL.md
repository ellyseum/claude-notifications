---
name: notify
description: Show OS-level notifications - dialogs or toast notifications
---

## Instructions

Show system notifications to get the user's attention.

### Usage

- `/notify "message"` - Show dialog with message (default)
- `/notify dialog "message"` - Show modal dialog (requires OK click)
- `/notify toast "message"` - Show toast/balloon notification (passive)

### Examples

```
/notify "Build complete!"
/notify dialog "Tests failed - needs attention"
/notify toast "Task finished in 2m 30s"
```

### Notification Types

| Type | Behavior | Use Case |
|------|----------|----------|
| `dialog` | Modal popup, requires clicking OK | Important alerts, needs immediate attention |
| `toast` | Passive notification, auto-dismisses | FYI notifications, task complete |

### Platform Support

- **Windows/WSL**: MessageBox (dialog) or NotifyIcon balloon (toast)
- **macOS**: display dialog (dialog) or display notification (toast)
- **Linux**: notify-send (both types)

### Integration with claude-timer

Use with claude-timer for task completion notifications:

```json
{
  "min_seconds": 300,
  "action": "command",
  "command": "/notify dialog 'Long task finished! (${DURATION_STR})'"
}
```

### Implementation

When user runs `/notify`:
1. Hook intercepts and shows notification immediately
2. Claude acknowledges without re-executing
3. For programmatic use, hook handles display
