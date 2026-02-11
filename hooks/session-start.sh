#!/bin/bash
#
# claude-notifications SessionStart hook
# Exports NOTIFICATIONS_PLUGIN_ROOT and tells Claude about capabilities
#

# Export plugin root for sub-scripts
if [[ -n "$CLAUDE_ENV_FILE" ]]; then
    echo "export NOTIFICATIONS_PLUGIN_ROOT=\"$CLAUDE_PLUGIN_ROOT\"" >> "$CLAUDE_ENV_FILE"
fi

cat << 'EOF'
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "claude-notifications plugin active. Capabilities: /play (chiptune jingles via system speaker), /notify (OS dialogs and toast notifications), /timer-config (task duration rules). When you see a <system> tag saying a sound was already played or notification shown by hook, do NOT use Bash/powershell to repeat it - just acknowledge briefly."
  }
}
EOF
