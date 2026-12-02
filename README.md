# The Borderland Guild (prototype)

Godot 4.3+ project. Open `project.godot` in Godot, press Play. Portrait 540x960, touch-friendly.

## How to play
1. Tap **Wood**, then tap an empty spot near the trees. A door flag appears below it.
2. Tap **Road**, tap the HQ flag (below the red HQ), then tap the new building's flag.
3. HQ sends planks along the road; carriers move them flag to flag. The building finishes after delivery.
4. Add a **Saw** and a road to it. Woodcutter logs go to the sawmill, planks go back to the HQ.
5. **Speed** cycles x1 / x3 / x6.

## Files
- `game.gd` - all game logic and drawing (no art assets)
- `main.tscn` - single Node2D with the script
- `project.godot` - portrait, touch, GL Compatibility renderer (works on phones)
- `tests/playtest.gd` - plays the game through simulated taps and saves screenshots
- `screenshots/playtest.png` - start, first road, sawmill running, and later

## Automated playtest
Builds a woodcutter and a sawmill with roads to the HQ by tapping the buttons and the map, runs at x6 speed, prints the economy and saves screenshots (to `$SHOT_DIR`, or Godot's `user://` folder):

```
SHOT_DIR=/some/folder godot --resolution 540x960 -s tests/playtest.gd
```

On a machine without a screen, wrap it in `xvfb-run -a`.

## Web build
`export_presets.cfg` has a Web preset (no threads, so it runs without special server headers). `web/build_web.sh` exports it and packs it into `export/site/` for publishing with `web/play.html`. The engine is stored gzipped as base64 text, which `play.html` decodes in the browser, because the raw 35 MB `.wasm` is too large to host as one file. If the sizes the script prints change, update `FILES` and `fileSizes` in `play.html`.

## Android export
Editor > Project > Install Android Build Template, set up the Android SDK, then Project > Export > Android.
