#!/system/bin/sh
# BT Alarm Stop + 3 Click Call with minimalist tts (Production Optimized)

# ==========================================
# CONFIGURATION
# ==========================================
TARGET_NAME="Peter"        # Removed trailing space for better matching
REQUIRED_CLICKS=3
MAX_GAP_CS=200             # 2.0 Seconds (Proven to work for you)
DEBOUNCE_CS=8              # 0.08s Hardware bounce protection
COOLDOWN_SEC=10            # Anti-spam cooldown after call

[ "$(id -u)" -ne 0 ] && { echo "Need Root"; exit 1; }

# Termux Environment Variables
H="/data/data/com.termux/files/home"
ID=$(stat -c '%u' "$H")

# State Variables
CLICK_COUNT=0
LAST_CS=0
ALARM_STATE=1
LAST_ALARM_CHECK=0
IGNORE_UNTIL=0

# ==========================================
# MINIMALIST TTS FUNCTION
# ==========================================
speak() {
    # 1. Kill & Wipe (Memory safety)
    killall -9 pulseaudio 2>/dev/null
    rm -rf "$H/.config/pulse"
    
    # 2. Run as User (Env -> Start -> AAudio -> Play -> Kill)
    su "$ID" -c "export HOME=$H PREFIX=$H/../usr LD_LIBRARY_PATH=$H/../usr/lib:/system/lib64 PATH=$H/../usr/bin:\$PATH; pulseaudio --start; pactl load-module module-aaudio-sink 2>/dev/null; espeak -v fr '$1' | paplay; pulseaudio -k"
    
    # 3. Final Wipe
    rm -rf "$H/.config/pulse"
}

# ==========================================
# FUNCTIONS
# ==========================================

call_gate() {
    # Wake screen to allow Activity Start
    input keyevent KEYCODE_WAKEUP
    
    # Query Contact
    PHONE=$(content query --uri content://com.android.contacts/data \
        --projection data1 \
        --where "display_name LIKE '%$TARGET_NAME%' AND mimetype='vnd.android.cursor.item/phone_v2'" \
        | grep "data1=" | cut -d "=" -f 2 | tr -d '-' | tr -d ' ' | head -n1)

    if [ -n "$PHONE" ]; then
        # TTS Announcement
        speak "Termux starts call to $TARGET_NAME"

        # Safety Delay
        sleep 3

        # Place Call
        am start -a android.intent.action.CALL -d tel:"$PHONE" >/dev/null 2>&1
        
        # Reset State
        CLICK_COUNT=0
        IGNORE_UNTIL=$(( $(date +%s) + COOLDOWN_SEC ))
    fi
}

is_alarm_ringing() {
    NOW_SEC=$(date +%s)
    # CPU Optimization: Only check dumpsys once per second max
    [ $((NOW_SEC - LAST_ALARM_CHECK)) -lt 1 ] && return $ALARM_STATE
    LAST_ALARM_CHECK=$NOW_SEC
    
    if dumpsys media_session 2>/dev/null | grep -q -iE "deskclock|clock.*alarm"; then
        ALARM_STATE=0; return 0
    fi
    ALARM_STATE=1; return 1
}

stop_alarm() {
    for PATTERN in "deskclock" "android.deskclock" "lineageos.clock" "clock"; do
        PID=$(ps -A -o PID,NAME | awk "/$PATTERN/ {print \$1; exit}")
        [ -n "$PID" ] && { kill -9 "$PID" 2>/dev/null; return 0; }
    done
}

cleanup() { killall logcat 2>/dev/null; exit 0; }
trap cleanup INT TERM EXIT

# ==========================================
# MAIN LOOP (OPTIMIZED)
# ==========================================

# Clear old logs to prevent triggering on past events
logcat -c

# SINGLE PROCESS FILTER
# Combines 3 greps into 1. CPU usage is ~0% until a button is pressed.
# strictly matches: AvrcpNativeInterface ... sendMediaKeyEvent ... pushed=true

logcat -v brief 2>/dev/null | \
grep --line-buffered -E "AvrcpNativeInterface.*sendMediaKeyEvent.*pushed=true" | \
while read -r line; do
    
    # 1. Get Timestamp (High Performance)
    read UP_RAW _ < /proc/uptime
    CURRENT_CS=$(echo "$UP_RAW" | tr -d '.')
    
    # 2. Calculate Diff
    DIFF=$((CURRENT_CS - LAST_CS))
    
    # 3. Time Gate (Debounce & Check current time)
    NOW_SEC=$(date +%s)
    [ $NOW_SEC -lt $IGNORE_UNTIL ] && continue
    [ $DIFF -lt $DEBOUNCE_CS ] && continue 

    # 4. Sequence Logic
    if [ $DIFF -lt $MAX_GAP_CS ]; then
        CLICK_COUNT=$((CLICK_COUNT + 1))
    else
        CLICK_COUNT=1
    fi
    LAST_CS=$CURRENT_CS

    # 5. Check Alarm (Highest Priority)
    if is_alarm_ringing; then
        stop_alarm
        CLICK_COUNT=0
        continue
    fi

    # 6. Trigger Call
    if [ $CLICK_COUNT -ge $REQUIRED_CLICKS ]; then
        call_gate
    fi

done
