#!/bin/bash
# Packs every directory in packages/ into <outdir>/<name>.pkg.
# A .pkg is a plain ustar tar archive with manifest.json at its root.
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/out/pkgs}"
mkdir -p "$OUT"; rm -f "$OUT"/*.pkg
for d in "$ROOT"/packages/*/; do
  name="$(basename "$d")"
  [ -f "$d/manifest.json" ] || { echo "skip $name (no manifest.json)"; continue; }
  tar --format=ustar --owner=0 --group=0 --numeric-owner --sort=name -cf "$OUT/$name.pkg" -C "$d" .
  echo "packed $name.pkg"
done
