#!/usr/bin/env bash
set -euo pipefail

SRC_DIR="${LOCAL_TARGET%/}/${LOCAL_SUBDIR}" 
DST_DIR="${SAMBA_MOUNT%/}/${SAMBA_SUBDIR}"

mkdir -p "$DST_DIR"

shopt -s nullglob

for f in "$SRC_DIR"/*; do
  # skip dirs, only move regular files; adjust if needed
  [ -f "$f" ] || continue
  echo "[move_files] moving $(basename "$f")"
  mv "$f" "$DST_DIR"/
done
