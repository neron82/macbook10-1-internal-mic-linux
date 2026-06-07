#!/usr/bin/env bash
set -euo pipefail

echo '### module'
modinfo snd_hda_codec_cs420x 2>/dev/null | grep -E 'filename|srcversion|vermagic' || true

echo '### ALSA PCM'
cat /proc/asound/pcm 2>&1 || true

echo '### capture devices'
arecord -l 2>&1 || true

echo '### mixer controls'
amixer -c 0 scontrols 2>&1 | grep -Ei 'capture|mic|input|boost' || true

echo '### PipeWire sources'
pactl list short sources 2>&1 || true

echo '### WirePlumber audio graph'
wpctl status 2>&1 | sed -n '/Audio/,/Video/p' || true

echo '### recent dmesg'
sudo dmesg | grep -Ei 'snd_hda_codec_cs420x|CS4208|autoconfig|Mic|Internal Mic|capture|hda' | tail -80 || true
