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
gzip -9 -n -c export/web/index.wasm | base64 -w0 > export/site/index.wasm.gz.txt
base64 -w0 export/web/index.pck > export/site/index.pck.txt
# play.html needs the exact sizes of the two .txt files and the raw pck/wasm sizes.
WT=$(stat -c %s export/site/index.wasm.gz.txt); PT=$(stat -c %s export/site/index.pck.txt)
WR=$(stat -c %s export/web/index.wasm); PR=$(stat -c %s export/web/index.pck)
sed -i "s/'index.wasm.gz.txt', size: [0-9]\+,/'index.wasm.gz.txt', size: $WT,/; s/'index.pck.txt', size: [0-9]\+,/'index.pck.txt', size: $PT,/; s/'index.pck': [0-9]\+,/'index.pck': $PR,/; s/'index.wasm': [0-9]\+/'index.wasm': $WR/" web/play.html
cp web/play.html web/logo.jpg export/web/index.js export/web/index.audio.worklet.js export/site/
# The claude.ai artifact copy of the page (no cache-busting query strings).
python3 tools/artifact_page.py web/play.html export/site/borderland-guild.html
echo "index.wasm.gz.txt: $WT bytes"
echo "index.pck.txt:     $PT bytes"
echo "index.wasm (raw):  $WR bytes"
echo "index.pck (raw):   $PR bytes"
