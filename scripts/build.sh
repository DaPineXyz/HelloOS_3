#!/bin/bash
# Builds HelloOS (Linux kernel + rootfs + shell + .pkg files) with Buildroot. Needs a Linux host.
#   ./scripts/build.sh            -> x86_64 (QEMU)      output in out-x86_64/
#   ./scripts/build.sh arm32      -> 32-bit ARM (QEMU)  output in out-arm32/
set -e
TARGET="${1:-x86_64}"
case "$TARGET" in x86_64|arm32) ;; *) echo "usage: $0 [x86_64|arm32]"; exit 1;; esac
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BR_VERSION="2024.02.6"

if [ ! -d "$ROOT/buildroot" ]; then
  git clone --depth 1 --branch "$BR_VERSION" https://gitlab.com/buildroot.org/buildroot.git "$ROOT/buildroot"
fi

cd "$ROOT/buildroot"
make BR2_EXTERNAL="$ROOT/external" O="$ROOT/out-$TARGET" helloos_qemu_${TARGET}_defconfig
make O="$ROOT/out-$TARGET" -j"$(nproc)"
echo
echo "Done. Run:  scripts/run-qemu.sh $TARGET"
echo "After editing packages/ or shell/:  make -C buildroot O=../out-$TARGET helloos-rebuild"
