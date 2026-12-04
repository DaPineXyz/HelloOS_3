#!/bin/bash
# Run HelloOS on a desktop: pack the .pkg files, build the shell, start it in a window.
#   sudo apt install qtbase5-dev qtdeclarative5-dev cmake g++
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
"$ROOT/scripts/pack.sh" "$ROOT/out/pkgs"
cmake -S "$ROOT/shell" -B "$ROOT/out/shell-build" >/dev/null
cmake --build "$ROOT/out/shell-build" -j"$(nproc)"
HELLOOS_DEV=1 HELLOOS_BOOTANIM="$ROOT/bootanim/boot_anim.zip" HELLOOS_PKG_DIR="$ROOT/out/pkgs" HELLOOS_RUNTIME=/tmp/helloos-dev \
  "$ROOT/out/shell-build/helloos-shell"
