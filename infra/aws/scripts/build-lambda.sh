#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/lambda/image_processor"
OUT="$ROOT/.build/image-processor"
ZIP="$ROOT/.build/image-processor.zip"

rm -rf "$OUT" "$ZIP"
mkdir -p "$OUT"
python3 -m pip install --quiet -r "$SRC/requirements.txt" -t "$OUT" --upgrade
cp "$SRC/handler.py" "$OUT/"
(cd "$OUT" && zip -qr "$ZIP" .)

echo "Built $ZIP"