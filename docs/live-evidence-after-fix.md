# Live evidence after fix

Captured from Sebastian's MacBook10,1 after patch, DKMS rebuild, reboot, and PipeWire duplex profile selection.

```text
### system
Linux TheAgend 6.17.0-35-generic #35~24.04.1-Ubuntu SMP PREEMPT_DYNAMIC Tue May 26 19:30:42 UTC 2 x86_64 x86_64 x86_64 GNU/Linux
product_name=MacBook10,1
product_version=1.0
sys_vendor=Apple Inc.
board_name=Mac-EE2EBD4B90B839A8
board_vendor=Apple Inc.
### modinfo
filename:       /lib/modules/6.17.0-35-generic/updates/dkms/snd-hda-codec-cs420x.ko.zst
srcversion:     69BAF5A7EC47CEC1EADA260
vermagic:       6.17.0-35-generic SMP preempt mod_unload modversions 
### pcm
00-00: CS4208 Analog : CS4208 Analog : playback 1 : capture 1
00-03: HDMI 0 : HDMI 0 : playback 1
00-07: HDMI 1 : HDMI 1 : playback 1
00-08: HDMI 2 : HDMI 2 : playback 1
### arecord
**** List of CAPTURE Hardware Devices ****
card 0: PCH [HDA Intel PCH], device 0: CS4208 Analog [CS4208 Analog]
  Subdevices: 1/1
  Subdevice #0: subdevice #0
### scontrols
Simple mixer control 'Mic Boost',0
Simple mixer control 'Capture',0
Simple mixer control 'Internal Mic Boost',0
### pactl sources
50	alsa_output.pci-0000_00_1f.3.analog-stereo.monitor	PipeWire	s16le 2ch 44100Hz	RUNNING
51	alsa_input.pci-0000_00_1f.3.analog-stereo	PipeWire	s32le 2ch 48000Hz	SUSPENDED
### wpctl
Audio
 ├─ Devices:
 │      47. Built-in Audio                      [alsa]
 │  
 ├─ Sinks:
 │  *   50. Built-in Audio Analog Stereo        [vol: 0.05]
 │  
 ├─ Sink endpoints:
 │  
 ├─ Sources:
 │  *   51. Built-in Audio Analog Stereo        [vol: 0.75]
 │  
 ├─ Source endpoints:
 │  
 └─ Streams:
        58. Google Chrome                                               
             61. output_FL       > CS4208 Analog:playback_FL	[active]
             63. output_FR       > CS4208 Analog:playback_FR	[active]

Video
         0. Audio/Sink    alsa_output.pci-0000_00_1f.3.analog-stereo
         1. Audio/Source  alsa_input.pci-0000_00_1f.3.analog-stereo
### dmesg
[    0.000000] Linux version 6.17.0-35-generic (buildd@lcy02-amd64-079) (x86_64-linux-gnu-gcc-13 (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, GNU ld (GNU Binutils for Ubuntu) 2.42) #35~24.04.1-Ubuntu SMP PREEMPT_DYNAMIC Tue May 26 19:30:42 UTC 2 (Ubuntu 6.17.0-35.35~24.04.1-generic 6.17.13)
[    0.079332] Dynamic Preempt: voluntary
[    0.086517] SRBDS: Mitigation: Microcode
[    0.093775] DMA: preallocated 1024 KiB GFP_KERNEL pool for atomic allocations
[    0.093858] DMA: preallocated 1024 KiB GFP_KERNEL|GFP_DMA pool for atomic allocations
[    0.093919] DMA: preallocated 1024 KiB GFP_KERNEL|GFP_DMA32 pool for atomic allocations
[    0.116097] ACPI: Dynamic OEM Table Load:
[    0.116905] ACPI: Dynamic OEM Table Load:
[    0.117612] ACPI: Dynamic OEM Table Load:
[    0.332817] mousedev: PS/2 mouse device common for all mice
[    0.342013] microcode: Current revision: 0x000000f6
[    1.665158] EXT4-fs (nvme0n1p2): Supports (experimental) DIO atomic writes awu_min: 4096, awu_max: 4096
[    3.776133] videodev: Linux video capture interface: v2.00
[    5.692344] FWMSG: ERR: ./H4ISPCD/filters/IC/CImageCaptureH4.cpp, 2667: Sensor is null after hNVStorage Validate
[    6.233163] snd_hda_intel 0000:00:1f.3: bound 0000:00:02.0 (ops intel_audio_component_bind_ops [i915])
[    6.337574] snd_hda_codec_cs420x hdaudioC0D0: CS4208: picked fixup  for codec SSID 106b:0000
[    6.337927] snd_hda_codec_cs420x hdaudioC0D0: autoconfig for CS4208: line_outs=1 (0x1d/0x0/0x0/0x0/0x0) type:speaker
[    6.337931] snd_hda_codec_cs420x hdaudioC0D0:    speaker_outs=0 (0x0/0x0/0x0/0x0/0x0)
[    6.337933] snd_hda_codec_cs420x hdaudioC0D0:    hp_outs=1 (0x10/0x0/0x0/0x0/0x0)
[    6.337936] snd_hda_codec_cs420x hdaudioC0D0:    mono: mono_out=0x0
[    6.337938] snd_hda_codec_cs420x hdaudioC0D0:    inputs:
[    6.337940] snd_hda_codec_cs420x hdaudioC0D0:      Mic=0x18
[    6.337942] snd_hda_codec_cs420x hdaudioC0D0:      Internal Mic=0x19
[    6.357129] input: HDA Intel PCH Mic as /devices/pci0000:00/0000:00:1f.3/sound/card0/input7
[    6.357218] input: HDA Intel PCH Headphone as /devices/pci0000:00/0000:00:1f.3/sound/card0/input8
[    6.358524] input: HDA Intel PCH HDMI/DP,pcm=3 as /devices/pci0000:00/0000:00:1f.3/sound/card0/input9
[    6.358635] input: HDA Intel PCH HDMI/DP,pcm=7 as /devices/pci0000:00/0000:00:1f.3/sound/card0/input10
[    6.358733] input: HDA Intel PCH HDMI/DP,pcm=8 as /devices/pci0000:00/0000:00:1f.3/sound/card0/input11
[  190.858483] FWMSG: ERR: ./H4ISPCD/filters/IC/CImageCaptureH4.cpp, 2667: Sensor is null after hNVStorage Validate
[  378.601989] FWMSG: [DSC] CH = 0   Dynamic Buffers Recycling Mode Set [EMPTY ONLY] 
[  408.420444] FWMSG: [DSC] CH = 0   Dynamic Buffers Recycling Mode Set [EMPTY ONLY] 
[  409.571771] FWMSG: ERR: ./H4ISPCD/filters/IC/CImageCaptureH4.cpp, 777: FlowIC00: SIF errors: sifIrq = 0x8a!
[  423.232457] FWMSG: [DSC] CH = 0   Dynamic Buffers Recycling Mode Set [EMPTY ONLY] 
[  555.276605] FWMSG: [DSC] CH = 0   Dynamic Buffers Recycling Mode Set [EMPTY ONLY] 
[  558.979605] FWMSG: [DSC] CH = 0   Dynamic Buffers Recycling Mode Set [EMPTY ONLY] 
[  565.811336] FWMSG: [DSC] CH = 0   Dynamic Buffers Recycling Mode Set [EMPTY ONLY] 

```
