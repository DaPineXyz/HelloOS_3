#!/bin/bash
# ./scripts/run-qemu.sh [x86_64|arm32] [iso]     "iso" boots out-x86_64/images/rootfs.iso9660 instead of kernel + disk
# Sound (x86_64): HELLOOS_AUDIO=pa ./scripts/run-qemu.sh   (pa | alsa | sdl ...; default "none" = silent)
TARGET="${1:-x86_64}"
MODE="$2"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
IMG="$ROOT/out-$TARGET/images"
case "$TARGET" in
  x86_64)
    if [ "$MODE" = "iso" ]; then
      exec qemu-system-x86_64 \
        -m 2048 -smp 2 -M pc -boot d \
        -cdrom "$IMG/rootfs.iso9660" \
        -vga std \
        -usb -device usb-tablet \
        -audiodev "${HELLOOS_AUDIO:-none},id=snd0" -device intel-hda -device hda-duplex,audiodev=snd0 \
        -serial stdio
    fi
    exec qemu-system-x86_64 \
      -m 1024 -smp 2 -M pc \
      -kernel "$IMG/bzImage" \
      -append "root=/dev/vda rw console=ttyS0 quiet" \
      -drive file="$IMG/rootfs.ext4",if=virtio,format=raw \
      -vga std \
      -usb -device usb-tablet \
      -audiodev "${HELLOOS_AUDIO:-none},id=snd0" -device intel-hda -device hda-duplex,audiodev=snd0 \
      -serial stdio ;;
  arm32)
    exec qemu-system-arm \
      -M virt -cpu cortex-a15 -m 1024 -smp 2 \
      -kernel "$IMG/zImage" \
      -append "root=/dev/vda rw console=ttyAMA0 quiet" \
      -drive file="$IMG/rootfs.ext4",if=none,format=raw,id=hd0 \
      -device virtio-blk-pci,drive=hd0 \
      -device virtio-gpu-pci \
      -device virtio-keyboard-pci -device virtio-tablet-pci \
      -serial stdio ;;
  *) echo "usage: $0 [x86_64|arm32]"; exit 1 ;;
esac
