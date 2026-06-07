# Optional issue draft for forks still carrying the older playback-only A1534 path

Title:

```text
A1534 / MacBook10,1 internal microphone fixed by restoring generic HDA capture builders
```

Body:

```markdown
Hi,

On a 2017 12-inch MacBook (`MacBook10,1`, A1534, CS4208 codec), the internal microphone was not exposed to ALSA even though the codec parser detected the mic pins:

```text
Mic=0x18
Internal Mic=0x19
```

Before the fix:

```text
/proc/asound/pcm: analog playback only
arecord -l: no capture hardware
PipeWire: no real built-in input source
```

The root cause appears to be the explicit A1534 path in `patch_cirrus_a1534_pcm.h` bypassing generic HDA capture plumbing:

- `cs_4208_build_controls_explicit()` did not call `snd_hda_gen_build_controls(codec)`.
- `cs_4208_build_pcms_explicit()` did not call `snd_hda_gen_build_pcms(codec)` and manually created only a playback stream.
- `cs_4208_init_explicit()` did not call `snd_hda_gen_init(codec)`.

Restoring the generic builders/init, then overriding only the custom playback stream, fixes capture without needing a hardcoded capture PCM hook.

After patch/rebuild/reboot:

```text
/proc/asound/pcm:
00-00: CS4208 Analog : CS4208 Analog : playback 1 : capture 1

arecord -l:
card 0: PCH [HDA Intel PCH], device 0: CS4208 Analog [CS4208 Analog]
```

Direct ALSA and PipeWire recordings both worked.

I documented the verified MacBook10,1 result and patch here:

https://github.com/neron82/macbook10-1-internal-mic-linux

Note: current `leifliddy/macbook12-audio-driver` master already appears to contain the conservative generic-builder fix. This issue is mainly for forks or older trees that still have the playback-only A1534 path.
```
