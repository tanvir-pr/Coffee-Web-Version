#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/lambda/image_processor"
OUT="$ROOT/.build/image-processor"
ZIP="$ROOT/.build/image-processor.zip"

rm -rf "$OUT" "$ZIP"
mkdir -p "$OUT"
# Pillow has compiled code: fetch wheels for the Lambda runtime (python3.12, x86_64), not the host Python.
python3 -m pip install --quiet -r "$SRC/requirements.txt" -t "$OUT" --upgrade \
  --platform manylinux2014_x86_64 --implementation cp --python-version 3.12 --only-binary=:all:
cp "$SRC/handler.py" "$OUT/"
(cd "$OUT" && zip -qr "$ZIP" .)

echo "Built $ZIP"