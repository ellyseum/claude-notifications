---
name: add-sound
description: Add a new jingle or notification sound to the claude-notifications library
---

## Instructions

Add custom sounds to the jingle library so they can be played instantly via hooks.

### Usage

- `/add-sound <name> <notes>` - Add a new jingle
- `/add-sound <name> alias <existing>` - Create an alias to an existing sound
- `/add-sound <name> random <sound1> <sound2> ...` - Create a random picker

### Examples

**Add a custom jingle:**
```
/add-sound doorbell [[440,150],[550,150],[440,300]]
```

**Add an alias:**
```
/add-sound ding alias doorbell
```

**Add a random picker:**
```
/add-sound celebration random zelda victory fanfare
```

### Notes Format

Notes are an array of `[frequency, duration_ms]` pairs:
- Frequency: Hz (e.g., 440 = A4, 523 = C5, 659 = E5)
- Duration: milliseconds

Common frequencies:
- C4: 262, D4: 294, E4: 330, F4: 349, G4: 392, A4: 440, B4: 494
- C5: 523, D5: 587, E5: 659, F5: 698, G5: 784, A5: 880, B5: 988

### Implementation

1. Parse the name and notes/alias/random from arguments
2. Read the current sounds.json file from the plugin directory
3. Add the new entry to the appropriate section (jingles or notify)
4. Write back to sounds.json
5. Confirm the addition

The plugin root is at: `$NOTIFICATIONS_PLUGIN_ROOT`
The sounds file is at: `$NOTIFICATIONS_PLUGIN_ROOT/sounds.json`

### Example Implementation

```bash
# Read current sounds.json
SOUNDS_FILE="$NOTIFICATIONS_PLUGIN_ROOT/sounds.json"

# Add a new jingle using jq
jq '.jingles.doorbell = {"name": "Doorbell", "notes": [[440,150],[550,150],[440,300]]}' "$SOUNDS_FILE" > tmp.json && mv tmp.json "$SOUNDS_FILE"
```

After adding, the new sound is immediately available for `/play doorbell` without inference.
