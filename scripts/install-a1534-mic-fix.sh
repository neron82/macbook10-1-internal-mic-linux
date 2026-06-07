#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="${1:-/usr/src/macbook12-audio-0.1}"
DKMS_VERSION="${2:-0.1}"
MODULE_NAME="macbook12-audio"
PATCH_FILE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/patches/0001-a1534-restore-generic-hda-capture-plumbing.patch"
TARGET="patch_cirrus/patch_cirrus_a1534_pcm.h"

if [[ $EUID -ne 0 ]]; then
  echo "Run as root: sudo $0 [src_dir] [dkms_version]" >&2
  exit 1
fi

if [[ ! -d "$SRC_DIR" ]]; then
  echo "Source directory not found: $SRC_DIR" >&2
  exit 1
fi

cd "$SRC_DIR"

if grep -q 'retval = snd_hda_gen_build_pcms(codec);' "$TARGET" && grep -q 'retval = snd_hda_gen_init(codec);' "$TARGET"; then
  echo "This source tree already appears to contain the generic HDA capture fix."
else
  STAMP="$(date +%Y%m%d-%H%M%S)"
  cp "$TARGET" "$TARGET.before-a1534-mic-fix-$STAMP"
  patch -p1 < "$PATCH_FILE"
fi

# Do not live-unload HDA in a desktop session. Rebuild/install DKMS and reboot.
dkms build "$MODULE_NAME/$DKMS_VERSION" -k "$(uname -r)"
dkms install "$MODULE_NAME/$DKMS_VERSION" -k "$(uname -r)" --force

echo "Installed DKMS build for $MODULE_NAME/$DKMS_VERSION on $(uname -r). Reboot before final verification."
