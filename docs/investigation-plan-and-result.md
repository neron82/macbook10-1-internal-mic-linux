# MacBook10,1 Linux Internal Microphone Plan

> Goal: make the internal microphone on Sebastian's 2017 12-inch MacBook (MacBook10,1 / A1534) work under Linux without regressing the currently working speaker path.

## Current machine evidence

Host:

- Hardware model: Apple MacBook10,1
- Board: Mac-EE2EBD4B90B839A8
- OS: Linux Mint 22.3
- Kernel: 6.17.0-35-generic
- Audio PCI: Intel Sunrise Point-LP HD Audio [8086:9d71]
- Codec: Cirrus Logic CS4208 [10134208]
- Driver: out-of-tree DKMS `snd_hda_codec_cs420x`
- DKMS: `macbook12-audio/0.1` installed for 6.17.0-35-generic

Symptoms:

- Speakers work via custom MacBook12/A1534 CS4208 driver.
- ALSA exposes no capture hardware:
  - `arecord -l` -> no capture devices
  - `/proc/asound/pcm` -> playback only for analog device
  - PipeWire shows no real source, only monitor source
- dmesg/autoconfig does see microphone pins:
  - `Mic=0x18`
  - `Internal Mic=0x19`

Codec topology:

- ADC 0x06: analog input; connections `0x15 0x17 0x19`
- ADC 0x07: analog input; connections `0x16 0x18 0x1a`
- External mic pin 0x18: `[Jack] Mic`, VREF capable
- Internal mic pin 0x19: `[Fixed] Mic`, `Conn = Digital`, `NO_PRESENCE`, pin-ctls `IN`

Important conclusion:

The codec and pins are visible. This is not a pure hardware detection failure. The current custom driver bypasses ALSA HDA generic capture construction.

## Root cause found

Installed DKMS source:

`/usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h`

has three capture-breaking stubs:

1. `cs_4208_build_controls_explicit()` returns 0 without calling `snd_hda_gen_build_controls(codec)`.
2. `cs_4208_build_pcms_explicit()` has `snd_hda_gen_build_pcms(codec)` commented out, manually creates one analog PCM, and only fills `SNDRV_PCM_STREAM_PLAYBACK`.
3. `cs_4208_init_explicit()` returns 0 without calling `snd_hda_gen_init(codec)`.

That exactly explains the symptom:

- The auto-parser logs `Mic=0x18` / `Internal Mic=0x19`.
- But the explicit A1534 ops never build generic capture PCM, capture mixer controls, input muxes, or generic input init.
- Result: speakers work, no ALSA capture device exists.

## Existing upstream/fork evidence

Repos inspected under:

`/home/neron/research/macbook-mic-linux/`

- `leifliddy/macbook12-audio-driver`
- `juicecultus/macbook12-audio-driver`
- `tanisperez/macbook12-audio-driver`
- `davidjo/snd_hda_macbookpro`

Relevant findings:

- Latest `leifliddy` has a conservative fix in `patch_cirrus_a1534_pcm.h`: restore generic builders/init and override only playback. This is the preferred first attempt.
- `juicecultus`/`tanisperez` add a hardcoded custom capture PCM using ADC 0x06 and pin 0x19. This may work, but is riskier and should be fallback if generic capture appears but records silence.
- `davidjo/snd_hda_macbookpro` is CS8409/CS42L42-focused, not directly portable to CS4208, but confirms the architecture: use generic builders, then attach codec-specific playback/capture hooks as needed.

## Phase 0: Baseline capture before patch

Save evidence before changing anything:

```bash
mkdir -p ~/research/macbook-mic-linux/baseline
cp /proc/asound/card0/codec#0 ~/research/macbook-mic-linux/baseline/codec-before.txt
cat /proc/asound/cards > ~/research/macbook-mic-linux/baseline/cards-before.txt
cat /proc/asound/pcm > ~/research/macbook-mic-linux/baseline/pcm-before.txt
arecord -l > ~/research/macbook-mic-linux/baseline/arecord-before.txt 2>&1
amixer -c 0 controls > ~/research/macbook-mic-linux/baseline/amixer-controls-before.txt 2>&1
amixer -c 0 scontrols > ~/research/macbook-mic-linux/baseline/amixer-scontrols-before.txt 2>&1
dmesg | grep -Ei 'snd|hda|cs420|cirrus|audio|mic|codec' > ~/research/macbook-mic-linux/baseline/dmesg-audio-before.txt
modinfo snd_hda_codec_cs420x > ~/research/macbook-mic-linux/baseline/modinfo-before.txt
```

## Phase 1: Conservative DKMS patch

Patch target:

`/usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h`

Backup first:

```bash
sudo cp /usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h \
  /usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h.before-mic-fix
```

### Change 1: build controls

Replace:

```c
static int cs_4208_build_controls_explicit(struct hda_codec *codec)
{
	codec_dbg(codec, "cs_4208_build_controls_explicit start");
	codec_dbg(codec, "cs_4208_build_controls_explicit end");
	return 0;
}
```

with:

```c
static int cs_4208_build_controls_explicit(struct hda_codec *codec)
{
	int retval;

	codec_dbg(codec, "cs_4208_build_controls_explicit start");

	retval = snd_hda_gen_build_controls(codec);
	if (retval < 0)
		return retval;

	codec_dbg(codec, "cs_4208_build_controls_explicit end");
	return 0;
}
```

### Change 2: build PCMs

In `cs_4208_build_pcms_explicit()`, replace the manual playback-only PCM creation with generic build first, then override playback only.

Replace the block beginning at:

```c
	//retval =  snd_hda_gen_build_pcms(codec);

	cs_4208_fill_pcm_stream_name(...);
	info = snd_hda_codec_pcm_new(...);
	...
	gen_spec->pcm_rec[0] = info;
```

with:

```c
	retval = snd_hda_gen_build_pcms(codec);
	if (retval < 0)
		return retval;

	cs_4208_fill_pcm_stream_name(gen_spec->stream_name_analog,
					sizeof(gen_spec->stream_name_analog),
					" Analog", codec->core.chip_name);

	info = gen_spec->pcm_rec[0];
	if (!info)
		return -ENOMEM;
```

Keep the existing playback override:

```c
	info->stream[SNDRV_PCM_STREAM_PLAYBACK] = cs4208_pcm_analog_playback;
	info->stream[SNDRV_PCM_STREAM_PLAYBACK].nid = 0x04;
	info->stream[SNDRV_PCM_STREAM_PLAYBACK].channels_max = 4;
	info->pcm_type = HDA_PCM_TYPE_AUDIO;
```

Do not assign `info->stream[SNDRV_PCM_STREAM_CAPTURE]` in Phase 1. Let the generic parser create the capture stream.

### Change 3: init

Replace:

```c
static int cs_4208_init_explicit(struct hda_codec *codec)
{
	//struct cs_spec *spec = codec->spec;
	codec_dbg(codec, "cs_4208_init_explicit start");
	codec_dbg(codec, "cs_4208_init_explicit end");

	return 0;
}
```

with:

```c
static int cs_4208_init_explicit(struct hda_codec *codec)
{
	int retval;

	codec_dbg(codec, "cs_4208_init_explicit start");

	retval = snd_hda_gen_init(codec);
	if (retval < 0)
		return retval;

	codec_dbg(codec, "cs_4208_init_explicit end");
	return 0;
}
```

### Change 4: free function, optional but recommended

The file defines:

```c
#define cs_4208_free snd_hda_gen_free
```

but the explicit ops use:

```c
.free = cs_4208_free_explicit,
```

where `cs_4208_free_explicit()` only does `kfree(codec->spec)`. Since generic HDA allocates paths/controls, prefer:

```c
.free = snd_hda_gen_free,
```

or:

```c
static void cs_4208_free_explicit(struct hda_codec *codec)
{
	snd_hda_gen_free(codec);
}
```

This is more about correctness/cleanup than capture visibility.

## Phase 2: Rebuild DKMS module

From `/usr/src/macbook12-audio-0.1`:

```bash
cd /usr/src/macbook12-audio-0.1
sudo dkms remove macbook12-audio/0.1 -k "$(uname -r)" || true
sudo dkms build macbook12-audio/0.1 -k "$(uname -r)"
sudo dkms install macbook12-audio/0.1 -k "$(uname -r)" --force
```

Alternative if the repo script is known-good:

```bash
cd /usr/src/macbook12-audio-0.1
sudo ./install.cirrus.driver.sh -i
```

Then reboot.

Do not try to unload/reload HDA live while PipeWire and desktop are using it unless necessary. Reboot is cleaner. Yes, boring. Boring is what you want around kernel audio.

## Phase 3: Verification after reboot

Run:

```bash
modinfo snd_hda_codec_cs420x | grep -E 'filename|srcversion|vermagic'
dmesg | grep -Ei 'snd_hda_codec_cs420x|CS4208|autoconfig|Mic|Internal Mic' | tail -80
cat /proc/asound/pcm
arecord -l
amixer -c 0 scontrols | grep -Ei 'capture|mic|input|boost' || true
pactl list short sources || true
wpctl status | sed -n '/Audio/,/Video/p'
```

Expected improvement after Phase 1:

- `/proc/asound/pcm` should show `capture 1` on analog device.
- `arecord -l` should list at least one capture device.
- `amixer` should show capture/input controls.
- PipeWire should expose a real Built-in Audio source, not only a monitor source.

Functional test:

```bash
mkdir -p ~/research/macbook-mic-linux/tests
arecord -D plughw:0,0 -f S16_LE -r 48000 -c 1 -d 5 ~/research/macbook-mic-linux/tests/internal-mic-phase1.wav
aplay ~/research/macbook-mic-linux/tests/internal-mic-phase1.wav
```

If `plughw:0,0` is wrong after the patch, use the card/device shown by `arecord -l`.

## Phase 4: If capture appears but records silence

If Phase 1 gives an ALSA/PipeWire capture device but recordings are silent, do not revert immediately. That means the generic plumbing works and only ADC/pin runtime init is missing.

Then add a capture hook rather than replacing the whole capture PCM:

- Add `cs_4208_capture_pcm_hook(...)` in `patch_cirrus_a1534_pcm.h`.
- In the MacBook10,1/A1534 probe path, set:

```c
spec->gen.pcm_capture_hook = cs_4208_capture_pcm_hook;
```

Suggested first hook actions on `HDA_GEN_PCM_ACT_PREPARE`:

```c
snd_hda_set_pin_ctl(codec, 0x19, PIN_IN);
snd_hda_codec_write(codec, 0x06, 0, AC_VERB_SET_CONNECT_SEL, 2);
snd_hda_codec_write(codec, 0x06, 0, AC_VERB_SET_POWER_STATE, 0x00);
snd_hda_codec_amp_stereo(codec, 0x06, HDA_INPUT, 2, 0xff, 0x33);
```

Rationale:

- Internal mic pin 0x19 is connected to ADC 0x06 as connection index 2.
- The juicecultus/tanisperez fork hardcodes this path.
- We only want this after proving generic capture device creation works.

## Phase 5: If Phase 1 fails to create capture device

Add temporary `codec_info()` debug lines around build/init:

- In `cs_4208_build_pcms_explicit()` after `snd_hda_gen_build_pcms(codec)`:

```c
codec_info(codec, "A1534 mic debug: num_adc_nids=%d dyn_adc=%d input_mux=%d pcm_rec0=%p\n",
           gen_spec->num_adc_nids,
           gen_spec->dyn_adc_switch,
           gen_spec->input_mux.num_items,
           gen_spec->pcm_rec[0]);
```

- Also log `gen_spec->adc_nids[i]`.

If `num_adc_nids == 0`, the parser/build sequence is still wrong.
If `num_adc_nids > 0` but no capture PCM, the playback override is clobbering the stream or build ops are not the ones actually running.

## Rollback

Keep the pre-patch file:

`/usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h.before-mic-fix`

Rollback:

```bash
sudo cp /usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h.before-mic-fix \
  /usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h
cd /usr/src/macbook12-audio-0.1
sudo dkms build macbook12-audio/0.1 -k "$(uname -r)"
sudo dkms install macbook12-audio/0.1 -k "$(uname -r)" --force
sudo reboot
```

If the custom DKMS module must be removed entirely:

```bash
sudo dkms remove macbook12-audio/0.1 --all
sudo depmod -a
sudo reboot
```

This likely restores stock CS4208 behavior: probably headphones/limited playback, but not the custom speakers.

## Recommendation

Implement Phase 1 first. It directly addresses the proven root cause and matches the latest conservative leifliddy fix:

- restore generic controls
- restore generic PCM build
- restore generic init
- preserve only the custom speaker playback stream override

Only if that creates a capture device but silence remains should we add a CS4208-specific capture hook or adopt the juicecultus hardcoded capture stream.

## 2026-06-07 Phase 1 execution result

Conservative patch was applied and DKMS rebuilt for `6.17.0-35-generic`.

Build note:

- The first attempt changed `cs_4208_free_explicit()` to `snd_hda_gen_free(codec)`, but kernel 6.17's current HDA headers in this build context do not expose that symbol. Build failed with `implicit declaration of function 'snd_hda_gen_free'`.
- Repair: keep the original `kfree(codec->spec)` free function. The conservative controls/PCM/init restoration remains active.

Backups:

- `/usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h.before-conservative-mic-fix-20260607-163319`
- `/usr/src/macbook12-audio-0.1/patch_cirrus/patch_cirrus_a1534_pcm.h.before-free-repair-20260607-163559`

After reboot:

- Speakers still work.
- DKMS module loaded from `/lib/modules/6.17.0-35-generic/updates/dkms/snd-hda-codec-cs420x.ko.zst`.
- ALSA capture now exists:
  - `/proc/asound/pcm`: `00-00: CS4208 Analog : CS4208 Analog : playback 1 : capture 1`
  - `arecord -l`: `card 0: PCH, device 0: CS4208 Analog`
- Mixer controls now exist:
  - `Capture`
  - `Mic Boost`
  - `Internal Mic Boost`
- Direct ALSA recording works:
  - `/home/neron/research/macbook-mic-linux/tests/alsa-phase1-20260607-164002.wav`
  - RMS 706, max peak-to-peak 39731
- PipeWire initially stayed on output-only profile. Switching card profile fixed it:

```bash
pactl set-card-profile alsa_card.pci-0000_00_1f.3 output:analog-stereo+input:analog-stereo
pactl set-default-source alsa_input.pci-0000_00_1f.3.analog-stereo
```

- PipeWire recording works:
  - `/home/neron/research/macbook-mic-linux/tests/pipewire-phase1-20260607-164051.wav`
  - RMS 2778, max peak-to-peak 11542

Conclusion:

Phase 1 succeeded. No hardcoded ADC capture hook was needed. The root cause was the A1534 explicit driver path bypassing generic ALSA HDA controls/PCM/init, not missing hardware detection.
