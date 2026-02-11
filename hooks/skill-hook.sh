#!/bin/bash
#
# claude-notifications PreToolUse hook
# Dispatches /play, /add-sound, and /notify skills
#

INPUT=$(cat)
PLUGIN_ROOT="$CLAUDE_PLUGIN_ROOT"
SOUNDS_FILE="$PLUGIN_ROOT/sounds.json"

SKILL_NAME=$(echo "$INPUT" | jq -r '.tool_input.skill // empty')
SKILL_ARGS=$(echo "$INPUT" | jq -r '.tool_input.args // empty')

# ─── /notify ───────────────────────────────────────────────
if [[ "$SKILL_NAME" == "notify" ]]; then
    # Parse arguments: /notify [dialog|toast] "message"
    NOTIFY_TYPE="dialog"
    MESSAGE=""

    if [[ "$SKILL_ARGS" =~ ^(dialog|toast)[[:space:]]+(.*) ]]; then
        NOTIFY_TYPE="${BASH_REMATCH[1]}"
        MESSAGE="${BASH_REMATCH[2]}"
    elif [[ "$SKILL_ARGS" =~ ^(dialog|toast)$ ]]; then
        NOTIFY_TYPE="${BASH_REMATCH[1]}"
        MESSAGE="Claude Code notification"
    elif [[ -n "$SKILL_ARGS" ]]; then
        MESSAGE="$SKILL_ARGS"
    fi

    # Strip quotes
    MESSAGE="${MESSAGE#\"}"
    MESSAGE="${MESSAGE%\"}"
    MESSAGE="${MESSAGE#\'}"
    MESSAGE="${MESSAGE%\'}"
    [[ -z "$MESSAGE" ]] && MESSAGE="Claude Code needs your attention!"

    # Escape for PowerShell (double single quotes)
    escape_powershell() { echo "$1" | sed "s/'/''/g"; }
    # Escape for AppleScript (backslashes + double quotes)
    escape_osascript() { echo "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

    if command -v powershell.exe &>/dev/null; then
        ps_msg=$(escape_powershell "$MESSAGE")
        if [[ "$NOTIFY_TYPE" == "dialog" ]]; then
            powershell.exe -c "Add-Type -AssemblyName System.Windows.Forms; [System.Windows.Forms.MessageBox]::Show('$ps_msg', 'Claude Code', 'OK', 'Information')" &>/dev/null &
        else
            powershell.exe -c "Add-Type -AssemblyName System.Windows.Forms; \$n = New-Object System.Windows.Forms.NotifyIcon; \$n.Icon = [System.Drawing.SystemIcons]::Information; \$n.BalloonTipIcon = 'Info'; \$n.BalloonTipTitle = 'Claude Code'; \$n.BalloonTipText = '$ps_msg'; \$n.Visible = \$true; \$n.ShowBalloonTip(5000); Start-Sleep -Seconds 6; \$n.Dispose()" &>/dev/null &
        fi
    elif command -v notify-send &>/dev/null; then
        notify-send -- "Claude Code" "$MESSAGE" &
    elif command -v osascript &>/dev/null; then
        as_msg=$(escape_osascript "$MESSAGE")
        if [[ "$NOTIFY_TYPE" == "dialog" ]]; then
            osascript -e "display dialog \"$as_msg\" with title \"Claude Code\" buttons {\"OK\"} default button \"OK\"" &>/dev/null &
        else
            osascript -e "display notification \"$as_msg\" with title \"Claude Code\"" &>/dev/null &
        fi
    fi

    CONTEXT_JSON=$(printf '%s' "<system>Notification '$NOTIFY_TYPE' shown by hook with message: $MESSAGE. Do NOT execute notification commands yourself.</system>" | jq -Rs .)
    cat <<EOF
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "additionalContext": $CONTEXT_JSON
  }
}
EOF
    exit 0
fi

# ─── /play or /add-sound ──────────────────────────────────
if [[ "$SKILL_NAME" != "play" && "$SKILL_NAME" != "add-sound" ]]; then
    exit 0
fi

# For add-sound, just pass through — Claude handles the jq editing
if [[ "$SKILL_NAME" == "add-sound" ]]; then
    exit 0
fi

# /play — resolve and play sound
SOUND_ARG=$(echo "$SKILL_ARGS" | awk '{print $1}')
SOUND_KEY=$(echo "${SOUND_ARG:-random}" | tr '[:upper:]' '[:lower:]')

if ! command -v jq &>/dev/null || [[ ! -f "$SOUNDS_FILE" ]]; then
    exit 0
fi

# Resolve aliases and random selections
resolve_sound() {
    local key="$1"
    local depth="${2:-0}"
    [[ $depth -gt 5 ]] && { echo ""; return; }

    local alias=$(jq -r ".jingles.\"$key\".alias // empty" "$SOUNDS_FILE" 2>/dev/null)
    if [[ -n "$alias" ]]; then
        resolve_sound "$alias" $((depth + 1))
        return
    fi

    local random_arr=$(jq -r ".jingles.\"$key\".random // empty" "$SOUNDS_FILE" 2>/dev/null)
    if [[ -n "$random_arr" && "$random_arr" != "null" ]]; then
        local count=$(jq -r ".jingles.\"$key\".random | length" "$SOUNDS_FILE" 2>/dev/null)
        local idx=$((RANDOM % count))
        local picked=$(jq -r ".jingles.\"$key\".random[$idx]" "$SOUNDS_FILE" 2>/dev/null)
        resolve_sound "$picked" $((depth + 1))
        return
    fi

    local has_notes=$(jq -r ".jingles.\"$key\".notes // empty" "$SOUNDS_FILE" 2>/dev/null)
    if [[ -n "$has_notes" && "$has_notes" != "null" ]]; then
        echo "$key"
    fi
}

RESOLVED=$(resolve_sound "$SOUND_KEY")

if [[ -z "$RESOLVED" ]]; then
    CONTEXT="Sound '$SOUND_KEY' not found in library. Generate the sound, play it, and ask if they'd like to add it with /add-sound."
    ESCAPED=$(echo "$CONTEXT" | jq -Rs .)
    cat << EOF
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "additionalContext": $ESCAPED
  }
}
EOF
    exit 0
fi

SOUND_NAME=$(jq -r ".jingles.\"$RESOLVED\".name // \"$RESOLVED\"" "$SOUNDS_FILE" 2>/dev/null)

# Build PowerShell command from notes/sleep sequences
build_ps_command() {
    local resolved="$1"
    local cmd=""
    local jingle=$(jq -c ".jingles.\"$resolved\"" "$SOUNDS_FILE" 2>/dev/null)

    for key in notes sleep notes2 sleep2 notes3 sleep3 notes4 sleep4 notes5 sleep5; do
        val=$(echo "$jingle" | jq -r ".${key} // empty" 2>/dev/null)
        if [[ -n "$val" && "$val" != "null" ]]; then
            if [[ "$key" == sleep* ]]; then
                cmd="${cmd}Start-Sleep -m ${val};"
            else
                notes_cmd=$(echo "$val" | jq -r '.[] | "[console]::beep(\(.[0]),\(.[1]));"' 2>/dev/null | tr -d '\n')
                cmd="${cmd}${notes_cmd}"
            fi
        fi
    done
    echo "$cmd"
}

PS_CMD=$(build_ps_command "$RESOLVED")

if command -v powershell.exe &>/dev/null && [[ -n "$PS_CMD" ]]; then
    powershell.exe -c "$PS_CMD" &>/dev/null &
fi

CONTEXT="<system>Sound '$SOUND_NAME' was already played by hook. Do NOT call Bash or powershell. Give a brief, playful one-liner acknowledging the sound (vary it, be fun).</system>"
ESCAPED=$(echo "$CONTEXT" | jq -Rs .)
cat << EOF
{
  "hookSpecificOutput": {
    "hookEventName": "PreToolUse",
    "additionalContext": $ESCAPED
  }
}
EOF
