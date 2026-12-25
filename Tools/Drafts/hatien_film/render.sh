#!/bin/sh
# Render the Ha Tien shot with huashu-art-motion (https://github.com/alchaincyf/huashu-art-motion, MIT).
#   sh render.sh <path to their checkout> [extra render.py arguments]
# Needs uv and ffmpeg, plus once: uv run --with playwright python -m playwright install chromium
set -e
here=$(cd "$(dirname "$0")" && pwd)
engine=$1/scripts/engine
shift
cp "$here/dongho_hatien.js" "$engine/scenes/"
cp "$here"/eras_dongho*.js "$engine/"
cp "$here/../../../Resources/Fonts/Itim/Itim-Regular.ttf" "$engine/lib/fonts/"
[ $# -gt 0 ] || set -- --fps 30 --out "$here/hatien.mp4"
cd "$engine"
uv run --no-project --with playwright python render.py --film dongho "$@"
