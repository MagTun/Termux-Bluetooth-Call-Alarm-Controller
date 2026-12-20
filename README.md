[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](https://github.com/the-shop/mitnc/blob/main/LICENSE)

# 🎧 Bluetooth Headset Automation (Root)

**Stop Alarms & Speed Dial with Bluetooth Buttons**

This project is a lightweight **Bash script for Termux (Android)** that repurposes the generic "Media Button" on Bluetooth headsets. It runs in the background and monitors system logs to detect button presses.

## 🚀 Features

1.  **Alarm Killer:** Automatically detects if an alarm (Clock/DeskClock) is ringing. **1 Click** on the headset stops the alarm immediately.
2.  **Speed Dial:** If no alarm is ringing, clicking the button **3 times** initiates a call to a specific contact (default: "Peter").
3.  **Voice Feedback (TTS):** Uses `espeak` to announce actions ("Termux starts call to Peter") before dialing.
4.  **Optimized:** Uses `logcat` filters for near-zero CPU usage while waiting.

---

## 📋 Prerequisites

*   **Android Device** (Rooted with Magisk)
*   **Termux** (Installed via F-Droid)
*   **Bluetooth Headset**

---

## 🛠️ Installation Guide

### 1. Install Termux via F-Droid
Do not use the Google Play Store version (it is outdated).
1.  Download **F-Droid** from [f-droid.org](https://f-droid.org).
2.  Search for **Termux** inside F-Droid and install it.
3.  Open Termux.

### 2. Install Dependencies
We only need `espeak` for the text-to-speech feedback.
*Note: The script handles PulseAudio internally.*

```bash
pkg update
pkg install espeak
```
## 3. Setup the Script
Create the script file in your home directory.

nano bt_call_alarmstop.sh



Paste the code below into the file, then save (CTRL+O, Enter) and exit (CTRL+X).
###  4. Grant Permissions
Make the script executable and ensure you have Root access.
```
Bash
chmod +x bt_call_alarmstop.sh
su
```
# Grant Root permissions on the pop-up if asked

⚙️ Configuration
You can edit the top of the script to change settings:
TARGET_NAME: The exact contact name to call (e.g., "Peter", "Mom").
REQUIRED_CLICKS: How many clicks to trigger the call (Default: 3).
COOLDOWN_SEC: Time to wait after a call to prevent spam.



#  Run on Boot (Termux:Boot)
To make this run automatically when you restart your phone:
Install Termux:Boot from F-Droid.
Open the Termux:Boot app once to initialize it.
Create the boot folder and script:
```
Bash
mkdir -p ~/.termux/boot
nano ~/.termux/boot/start_service.sh
```
Add the following lines to start_service.sh:
```
Bash
#!/data/data/com.termux/files/usr/bin/bash

# Wait 60s for Bluetooth to connect, then run in background
(
  sleep 60
  su -c "sh $HOME/bt_call_alarmstop.sh" >/dev/null 2>&1
) &```


