#!/bin/bash
#
# claude-notifications Stop hook
# Calculates task duration and triggers actions based on config rules
#

TIMER_DIR="${CLAUDE_TIMER_DIR:-/tmp/claude-timer}"
START_FILE="$TIMER_DIR/start_time"

# Check if we have a start time
if [[ ! -f "$START_FILE" ]]; then
    exit 0
fi

# Calculate duration
START_TIME=$(cat "$START_FILE")
END_TIME=$(date +%s%3N)
DURATION_MS=$((END_TIME - START_TIME))
DURATION_SEC=$((DURATION_MS / 1000))

# Clean up
rm -f "$START_FILE"

# Find config file (project first, then global)
CONFIG_FILE=""
if [[ -f ".claude/timer.json" ]]; then
    CONFIG_FILE=".claude/timer.json"
elif [[ -f "$HOME/.claude/timer.json" ]]; then
    CONFIG_FILE="$HOME/.claude/timer.json"
fi

# No config = no action
if [[ -z "$CONFIG_FILE" ]] || ! command -v jq &>/dev/null; then
    exit 0
fi

# Read config
CONFIG=$(cat "$CONFIG_FILE")

# Check if timer is enabled
ENABLED=$(echo "$CONFIG" | jq -r '.enabled // true')
if [[ "$ENABLED" != "true" ]]; then
    exit 0
fi

# Find matching rule (rules are checked in order)
RULES=$(echo "$CONFIG" | jq -c '.rules // []')
RULE_COUNT=$(echo "$RULES" | jq 'length')

MATCHED_ACTION=""
MATCHED_SOUND=""
MATCHED_MESSAGE=""
MATCHED_COMMAND=""

for ((i=0; i<RULE_COUNT; i++)); do
    RULE=$(echo "$RULES" | jq -c ".[$i]")
    MIN_SEC=$(echo "$RULE" | jq -r '.min_seconds // 0')
    MAX_SEC=$(echo "$RULE" | jq -r '.max_seconds // "null"')

    # Check if duration matches this rule
    if [[ $DURATION_SEC -ge $MIN_SEC ]]; then
        if [[ "$MAX_SEC" == "null" ]] || [[ $DURATION_SEC -lt $MAX_SEC ]]; then
            MATCHED_ACTION=$(echo "$RULE" | jq -r '.action // "none"')
            MATCHED_SOUND=$(echo "$RULE" | jq -r '.sound // "beep"')
            MATCHED_MESSAGE=$(echo "$RULE" | jq -r '.message // ""')
            MATCHED_COMMAND=$(echo "$RULE" | jq -r '.command // ""')
            break
        fi
    fi
done

# No matching rule
if [[ -z "$MATCHED_ACTION" ]] || [[ "$MATCHED_ACTION" == "none" ]]; then
    exit 0
fi

# Format duration nicely (needed for command substitution)
if [[ $DURATION_SEC -lt 60 ]]; then
    DURATION_STR="${DURATION_SEC}s"
else
    MINS=$((DURATION_SEC / 60))
    SECS=$((DURATION_SEC % 60))
    DURATION_STR="${MINS}m ${SECS}s"
fi

# Execute action
case "$MATCHED_ACTION" in
    command|custom)
        # Run custom command with variable substitution (no eval — use env vars)
        if [[ -n "$MATCHED_COMMAND" ]]; then
            CMD="$MATCHED_COMMAND"
            CMD="${CMD//\$\{DURATION_SEC\}/$DURATION_SEC}"
            CMD="${CMD//\$\{DURATION_MS\}/$DURATION_MS}"
            CMD="${CMD//\$\{DURATION_STR\}/$DURATION_STR}"
            CMD="${CMD//\$\{MESSAGE\}/$MATCHED_MESSAGE}"
            bash -c "$CMD" &>/dev/null &
        fi
        ;;
    beep|sound)
        # Play sound using the notifications plugin's sounds.json
        BEEP_SOUNDS_FILE="$NOTIFICATIONS_PLUGIN_ROOT/sounds.json"
        if [[ -f "$BEEP_SOUNDS_FILE" ]] && command -v powershell.exe &>/dev/null; then
            NOTES=$(jq -r ".jingles.\"$MATCHED_SOUND\".notes | .[] | \"[console]::beep(\(.[0]),\(.[1]));\"" "$BEEP_SOUNDS_FILE" 2>/dev/null | tr -d '\n')
            if [[ -n "$NOTES" ]]; then
                powershell.exe -c "$NOTES" &>/dev/null &
            else
                powershell.exe -c "[console]::beep(800,200)" &>/dev/null &
            fi
        fi
        ;;
    message)
        # Just output a message (no sound)
        ;;
esac

# Output context for Claude
if [[ -n "$MATCHED_MESSAGE" ]]; then
    MSG="$MATCHED_MESSAGE (took $DURATION_STR)"
else
    MSG="Task completed in $DURATION_STR"
fi

echo "$MSG"
