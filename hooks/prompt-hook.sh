#!/bin/bash
#
# claude-notifications UserPromptSubmit hook
# Handles /play and /notify from prompt text, and always records timer start
#

INPUT=$(cat)
PLUGIN_ROOT="$CLAUDE_PLUGIN_ROOT"
SOUNDS_FILE="$PLUGIN_ROOT/sounds.json"
PROMPT=$(echo "$INPUT" | jq -r '.prompt // empty')

# Always record timer start
TIMER_DIR="${CLAUDE_TIMER_DIR:-/tmp/claude-timer}"
mkdir -p "$TIMER_DIR"
date +%s%3N > "$TIMER_DIR/start_time"

# ─── /notify ───────────────────────────────────────────────
if [[ "$PROMPT" =~ ^/notify[[:space:]]*(.*) ]]; then
    NOTIFY_ARGS="${BASH_REMATCH[1]}"
    NOTIFY_TYPE="dialog"
    MESSAGE=""

    if [[ "$NOTIFY_ARGS" =~ ^(dialog|toast)[[:space:]]+(.*) ]]; then
        NOTIFY_TYPE="${BASH_REMATCH[1]}"
        MESSAGE="${BASH_REMATCH[2]}"
    elif [[ "$NOTIFY_ARGS" =~ ^(dialog|toast)$ ]]; then
        NOTIFY_TYPE="${BASH_REMATCH[1]}"
        MESSAGE="Claude Code notification"
    elif [[ -n "$NOTIFY_ARGS" ]]; then
        MESSAGE="$NOTIFY_ARGS"
    fi

    MESSAGE="${MESSAGE#\"}"
    MESSAGE="${MESSAGE%\"}"
    MESSAGE="${MESSAGE#\'}"
    MESSAGE="${MESSAGE%\'}"
    [[ -z "$MESSAGE" ]] && MESSAGE="Claude Code needs your attention!"

    escape_powershell() { echo "$1" | sed "s/'/''/g"; }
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

    echo "<system>Notification '$NOTIFY_TYPE' was shown by hook. Do NOT call powershell or osascript. Give a brief acknowledgment.</system>"
    exit 0
fi

# ─── /play ─────────────────────────────────────────────────
if [[ "$PROMPT" == *"/play"* ]]; then
    SOUND_ARG=$(echo "$PROMPT" | sed 's/.*\/play[[:space:]]*//' | awk '{print $1}')
    SOUND_KEY=$(echo "${SOUND_ARG:-random}" | tr '[:upper:]' '[:lower:]')

    if ! command -v jq &>/dev/null || [[ ! -f "$SOUNDS_FILE" ]]; then
        exit 0
    fi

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
        echo "Sound '$SOUND_KEY' not found in library. Generate the sound, play it, and ask if they'd like to add it with /add-sound."
        exit 0
    fi

    SOUND_NAME=$(jq -r ".jingles.\"$RESOLVED\".name // \"$RESOLVED\"" "$SOUNDS_FILE" 2>/dev/null)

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

    echo "<system>Sound '$SOUND_NAME' was already played by hook. Do NOT call Bash or powershell. Give a brief, playful one-liner acknowledging the sound (vary it, be fun).</system>"
    exit 0
fi

# Not a command we handle — exit silently
exit 0
