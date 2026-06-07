# Test results

## Before fix

```text
/proc/asound/pcm:
00-00:  Analog :  Analog : playback 1
00-03: HDMI 0 : HDMI 0 : playback 1
00-07: HDMI 1 : HDMI 1 : playback 1
00-08: HDMI 2 : HDMI 2 : playback 1

arecord -l:
**** List of CAPTURE Hardware Devices ****
```

## After fix

```text
/proc/asound/pcm:
00-00: CS4208 Analog : CS4208 Analog : playback 1 : capture 1

arecord -l:
**** List of CAPTURE Hardware Devices ****
card 0: PCH [HDA Intel PCH], device 0: CS4208 Analog [CS4208 Analog]
  Subdevices: 1/1
  Subdevice #0: subdevice #0
```

PipeWire:

```text
alsa_input.pci-0000_00_1f.3.analog-stereo
Built-in Audio Analog Stereo source
```

Functional recordings:

```text
alsa-phase1-20260607-164002.wav:     channels=2 rate=48000 width=16bit frames=240000 duration=5.00s rms=706  max=32767 maxpp=39731 size=960044
pipewire-phase1-20260607-164051.wav: channels=2 rate=48000 width=16bit frames=147456 duration=3.07s rms=2778 max=32767 maxpp=11542 size=589868
```

The WAV files are not committed to this repository; the stats are enough to show non-silent capture without publishing local audio.
