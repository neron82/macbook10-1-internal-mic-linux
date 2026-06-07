# Upstream and fork tracking

## Current upstream status

`leifliddy/macbook12-audio-driver` master already contains the conservative generic-builder fix that restores ALSA HDA capture plumbing for the A1534 path.

Observed local upstream commit:

```text
d5e2313 Merge pull request #54 from eddiehan/fix/macbook9-1-input-path
```

Relevant behavior in current `leifliddy` master:

- `cs_4208_build_controls_explicit()` calls `snd_hda_gen_build_controls(codec)`.
- `cs_4208_build_pcms_explicit()` calls `snd_hda_gen_build_pcms(codec)` and then overrides playback only.
- `cs_4208_init_explicit()` calls `snd_hda_gen_init(codec)`.

## juicecultus fork

Issues are disabled on `juicecultus/macbook12-audio-driver`, so the fix/hint was submitted as a pull request instead.

- PR: https://github.com/juicecultus/macbook12-audio-driver/pull/1
- Status at creation: OPEN
- Author: neron82
- Branch: `neron82:fix-a1534-generic-capture`
- Commit: `ab89efc8b540aaef9f946e77e54876f965a604c5`
- File changed: `patch_cirrus/patch_cirrus_a1534_pcm.h`

The PR restores generic ALSA HDA controls/PCM/init in the A1534 explicit path and keeps only the custom playback override.
