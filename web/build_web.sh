#!/usr/bin/env bash
# Exports the Web build and packs it for publishing as a page next to web/play.html.
# Usage: web/build_web.sh [path-to-godot]   (needs Godot 4.3 web export templates installed)
set -euo pipefail
GODOT="${1:-godot}"
cd "$(dirname "$0")/.."
mkdir -p export/web export/site
touch export/.gdignore   # keep earlier exports out of the game data
"$GODOT" --headless --import >/dev/null 2>&1 || true
"$GODOT" --headless --export-release "Web" export/web/index.html
# A fingerprint of the game data, so browsers fetch it afresh after every change.
sed -i "s/hash: '[0-9a-f]*'/hash: '$(md5sum export/web/index.pck | cut -c1-10)'/" web/play.html
cp web/play.html web/logo.jpg export/web/index.js export/web/index.audio.worklet.js export/site/
gzip -9 -n -c export/web/index.wasm | base64 -w0 > export/site/index.wasm.gz.txt
base64 -w0 export/web/index.pck > export/site/index.pck.txt
# play.html needs the exact sizes of the two .txt files and the raw pck/wasm sizes.
echo "index.wasm.gz.txt: $(stat -c %s export/site/index.wasm.gz.txt) bytes"
echo "index.pck.txt:     $(stat -c %s export/site/index.pck.txt) bytes"
echo "index.wasm (raw):  $(stat -c %s export/web/index.wasm) bytes"
echo "index.pck (raw):   $(stat -c %s export/web/index.pck) bytes"
