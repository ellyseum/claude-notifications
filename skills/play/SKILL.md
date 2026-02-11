---
name: play
description: Play chiptune jingles and sound effects through the system speaker
---

## Instructions

Play sound effects and jingles using system beeps. Works on Windows/WSL via PowerShell.

### Usage

- `/play` - Play a random jingle
- `/play zelda` - Play Zelda secret discovery sound
- `/play victory` or `/play ff` - Play Final Fantasy victory fanfare
- `/play mario` - Play Super Mario Bros theme
- `/play coin` - Play Mario coin sound
- `/play 1up` - Play 1-up sound
- `/play sad` or `/play trombone` - Play sad trombone
- `/play beep` or `/play ascending` - Play 3-tone ascending beep
- `/play <frequency> <duration>` - Play custom tone (e.g., `/play 440 200`)

### Platform Support

**Windows/WSL:**
```bash
powershell.exe -c "[console]::beep(frequency, duration)"
```

**macOS:** (future)
```bash
afplay /System/Library/Sounds/Ping.aiff
```

**Linux:** (future)
```bash
paplay /usr/share/sounds/freedesktop/stereo/complete.oga
```

### Jingle Library

**Zelda Secret:**
```bash
powershell.exe -c "[console]::beep(784,100);[console]::beep(740,100);[console]::beep(622,100);[console]::beep(440,100);[console]::beep(415,100);[console]::beep(659,100);[console]::beep(831,100);[console]::beep(1047,300)"
```

**FF Victory Fanfare:**
```bash
powershell.exe -c "[console]::beep(523,150);[console]::beep(523,150);[console]::beep(523,150);[console]::beep(523,400);[console]::beep(415,400);[console]::beep(466,400);[console]::beep(523,150);Start-Sleep -m 50;[console]::beep(466,150);[console]::beep(523,500)"
```

**Super Mario Theme:**
```bash
powershell.exe -c "[console]::beep(659,125);[console]::beep(659,125);Start-Sleep -m 125;[console]::beep(659,125);Start-Sleep -m 167;[console]::beep(523,125);[console]::beep(659,125);Start-Sleep -m 125;[console]::beep(784,125);Start-Sleep -m 375;[console]::beep(392,125)"
```

**Mario Coin:**
```bash
powershell.exe -c "[console]::beep(988,80);[console]::beep(1319,200)"
```

**1-Up:**
```bash
powershell.exe -c "[console]::beep(330,100);[console]::beep(392,100);[console]::beep(523,100);[console]::beep(659,100);[console]::beep(784,100);[console]::beep(1047,150)"
```

**Sad Trombone:**
```bash
powershell.exe -c "[console]::beep(392,400);[console]::beep(370,400);[console]::beep(349,400);[console]::beep(311,800)"
```

**3-Tone Ascending:**
```bash
powershell.exe -c "[console]::beep(400,150);[console]::beep(600,150);[console]::beep(800,150)"
```

### Implementation

1. Detect platform (check for `powershell.exe`, `afplay`, or `paplay`)
2. Look up the requested jingle or parse custom frequency/duration
3. Execute the appropriate command
4. If platform not supported, silently skip (don't error)
