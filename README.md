# MacBook10,1 Linux internal microphone fix

This repository documents the verified internal microphone fix for the 2017 12-inch MacBook (`MacBook10,1`, A1534) running Linux with the Cirrus Logic CS4208 HDA codec and the community `macbook12-audio` DKMS driver.

The short version: the codec parser already saw the microphone pins, but the A1534 explicit driver path bypassed generic ALSA HDA controls/PCM/init. Restoring the generic HDA builders makes ALSA expose capture again while keeping the custom speaker playback path.

## Verified machine

- Model: `MacBook10,1` / 2017 12-inch MacBook / A1534
- Board: `Mac-EE2EBD4B90B839A8`
- Kernel: `6.17.0-35-generic`
- Audio PCI: Intel Sunrise Point-LP HD Audio `[8086:9d71]`
- Codec: Cirrus Logic CS4208, vendor id `0x10134208`
- Module: `snd_hda_codec_cs420x`
- DKMS package: `macbook12-audio/0.1`
- Verified module path: `/lib/modules/6.17.0-35-generic/updates/dkms/snd-hda-codec-cs420x.ko.zst`

## Symptom before the fix

Speakers worked, but there was no capture device:

```text
/proc/asound/pcm:
00-00:  Analog :  Analog : playback 1

arecord -l:
**** List of CAPTURE Hardware Devices ****
```

But the kernel did detect the mic pins:

```text
snd_hda_codec_cs420x hdaudioC0D0: autoconfig for CS4208 ...
snd_hda_codec_cs420x hdaudioC0D0:    inputs:
snd_hda_codec_cs420x hdaudioC0D0:      Mic=0x18
snd_hda_codec_cs420x hdaudioC0D0:      Internal Mic=0x19
```

So this was not a hardware detection failure. The custom A1534 path simply never exposed generic capture plumbing to ALSA.

## Root cause

In older `macbook12-audio-driver` trees, `patch_cirrus/patch_cirrus_a1534_pcm.h` had an explicit A1534 path that did this:

- `cs_4208_build_controls_explicit()` returned success without calling `snd_hda_gen_build_controls(codec)`.
- `cs_4208_build_pcms_explicit()` had `snd_hda_gen_build_pcms(codec)` commented out, manually created one PCM, and filled only `SNDRV_PCM_STREAM_PLAYBACK`.
- `cs_4208_init_explicit()` returned success without calling `snd_hda_gen_init(codec)`.

That explains the exact failure:

1. HDA autoconfig sees `Mic=0x18` and `Internal Mic=0x19`.
2. The custom MacBook12 speaker path replaces the generic build/init functions.
3. ALSA never gets capture PCM, capture controls, input muxes, or capture init.
4. Speaker playback works; microphone is absent.

## Fix

Restore generic ALSA HDA plumbing first, then override only the custom playback stream:

```c
retval = snd_hda_gen_build_controls(codec);
retval = snd_hda_gen_build_pcms(codec);
retval = snd_hda_gen_init(codec);
```

For PCM setup, use the generic PCM record created by `snd_hda_gen_build_pcms(codec)`:

```c
info = gen_spec->pcm_rec[0];
info->stream[SNDRV_PCM_STREAM_PLAYBACK] = cs4208_pcm_analog_playback;
```

Do **not** manually replace/create a playback-only PCM. Let generic HDA keep the capture stream.

See:

- `patches/0001-a1534-restore-generic-hda-capture-plumbing.patch`

## Important upstream status

The current `leifliddy/macbook12-audio-driver` master already contains the conservative generic-builder fix.

Verified upstream commit in the local research clone:

```text
d5e2313 Merge pull request #54 from eddiehan/fix/macbook9-1-input-path
```

So if you are using current `leifliddy/macbook12-audio-driver`, you may not need this patch. This repository is mainly a MacBook10,1 verification record plus a patch for older/local/forked trees that still have the playback-only A1534 path.

Forks observed with the older playback-only pattern during this investigation:

- `juicecultus/macbook12-audio-driver`
- `tanisperez/macbook12-audio-driver`

## Verified result after patch/rebuild/reboot

ALSA capture exists:

```text
/proc/asound/pcm:
00-00: CS4208 Analog : CS4208 Analog : playback 1 : capture 1

arecord -l:
card 0: PCH [HDA Intel PCH], device 0: CS4208 Analog [CS4208 Analog]
```

Mixer controls exist:

```text
Simple mixer control 'Mic Boost',0
Simple mixer control 'Capture',0
Simple mixer control 'Internal Mic Boost',0
```

PipeWire exposes a real source:

```text
alsa_input.pci-0000_00_1f.3.analog-stereo
```

Functional recordings succeeded:

```text
ALSA recording:     5.00 s, 48 kHz, stereo, RMS 706,  max peak-to-peak 39731
PipeWire recording: 3.07 s, 48 kHz, stereo, RMS 2778, max peak-to-peak 11542
```

## PipeWire profile note

After the DKMS fix, PipeWire may still keep the card on an output-only profile. Switch it to duplex:

```bash
pactl set-card-profile alsa_card.pci-0000_00_1f.3 output:analog-stereo+input:analog-stereo
pactl set-default-source alsa_input.pci-0000_00_1f.3.analog-stereo
```

## Quick install for an older DKMS tree

If your `/usr/src/macbook12-audio-0.1` still has the old playback-only A1534 path:

```bash
git clone https://github.com/neron82/macbook10-1-internal-mic-linux.git
cd macbook10-1-internal-mic-linux
sudo ./scripts/install-a1534-mic-fix.sh /usr/src/macbook12-audio-0.1 0.1
sudo reboot
```

After reboot:

```bash
./scripts/verify-mic.sh
```

## Safer recommendation

If you can, update to the latest `leifliddy/macbook12-audio-driver` first. Use this patch for older installs or forks where the explicit A1534 path still bypasses generic HDA capture.

## Related MacBook10,1 hardware fix

The same machine also has a verified internal FaceTimeHD webcam fix documented here:

- https://github.com/neron82/macbook10-1-facetimehd-linux

## Fork tracking

A PR was opened against `juicecultus/macbook12-audio-driver`, where issues are disabled and the older playback-only A1534 path was still present:

- https://github.com/juicecultus/macbook12-audio-driver/pull/1
