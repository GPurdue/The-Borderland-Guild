# The Borderland Guild: notes for Claude

An original Settlers-style economy game in Godot 4.3 (GDScript). See README.md for the game
itself, the production chains and the plan ("Future updates").

- Live game: https://gpurdue.github.io/The-Borderland-Guild/ (served from the `gh-pages` branch)
- Game artifact on claude.ai: https://claude.ai/artifact/JugxdWDmTxfauMUbAzeRM8
- Production Chains / assets page artifact: https://claude.ai/artifact/JXws7LPiybRrcf6rBb4dqZ
  (source: `docs/chains.html`)

## Working with the user
- Keep replies short. Tell them when something is live, with the links above.
- A question gets an answer, and a preview (picture or mock-up) before anything is built.
  A direct request gets built and shipped.
- Work one step at a time. Don't run subagents in parallel.
- When looking at how other games do something, always consider: **Foundation, Manor Lords,
  Age of Empires, Settlers, Pioneers of Pagonia and Fabledom.**
- Rejected ideas, don't suggest again: tapping a boulder to build its mine, seasons, houses for
  settlers (workers just appear, as in Settlers), save slots, a kingdom of separate maps
  (new biomes go on the one map as regions you unlock), pack donkeys (x6 speed covers busy
  roads), pausing a building, graphs in the Stores list, construction priority.
- Art: original pixel art drawn in code in `art.gd`. No harsh dark outlines; frame things in a
  darker shade of their own colour. Buildings sit on the grass with tufts at their base.
  Never recreate art, names or characters from an existing game.
- **Odd-Lease is a different game in a different repository. Never mention it or mix it in.**

## Git
- Commit straight to `main`; no pull requests, no feature branches.
- No model names in commits or files. End commit messages with:
  ```
  Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
  ```
  (plus the session line the harness gives, if any).
- Never commit debug files, screenshots made for checking, or `export/`.

## Setting up Godot (a fresh cloud session has none)
```
cd /tmp && curl -LO https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_linux.x86_64.zip
curl -LO https://github.com/godotengine/godot/releases/download/4.3-stable/Godot_v4.3-stable_export_templates.tpz
unzip -o Godot_v4.3-stable_linux.x86_64.zip && mv Godot_v4.3-stable_linux.x86_64 /usr/local/bin/godot
mkdir -p ~/.local/share/godot/export_templates/4.3.stable
unzip -o Godot_v4.3-stable_export_templates.tpz -d /tmp/tpl && mv /tmp/tpl/templates/* ~/.local/share/godot/export_templates/4.3.stable/
```
Then `godot --headless --import` once in the repo.

## Checking changes
- Parse check: `godot --headless --check-only -s game.gd 2>&1 | grep -i error` (also art.gd,
  tests/playtest.gd).
- Full playtest (about 20 minutes, run it in the background and wait for it):
  `SHOT_DIR=/some/dir MAP_SEED=1 xvfb-run -a godot --resolution 540x960 -s tests/playtest.gd`
  It must end with `RESULT: all checks passed`. Add checks there for new features.
- Helpers in `tests/dev/` (run with `godot --headless -s tests/dev/<name>.gd`, or with
  `xvfb-run -a godot --resolution 540x960 -s ...` for the UI ones):
  - `bgal.gd` NAMES=a,b OUT=x.png [ART=other_art.gd]: sprite gallery, to compare art versions.
  - `one.gd` NAMES=a,b SC=8 OUT=x.png: a row of sprites at a given scale.
  - `sprjson2.gd` NAMES=a,b OUT=x.json: sprite pixel data for the `const SPR = {...};` line in
    `docs/chains.html` (merge it in with Python's json module).
  - `winshot.gd` OUT=dir TAB=land: demo town shots of the build menu and the win screen.
  - `storeshot.gd` OUT=dir: shots of the Stores list.

## Publishing (after the playtest passes)
1. `web/build_web.sh godot` exports to `export/site/` and writes the new sizes and fingerprint
   into `web/play.html`. It also writes `export/site/borderland-guild.html`, the artifact copy.
2. Commit and push `main` (including `web/play.html`).
3. Website: on `gh-pages`, `git show main:web/play.html > index.html`, copy
   `export/site/index.pck.txt` over, commit, push, switch back to `main`. Only those two files
   change normally. Check with `cmp` and `git ls-remote`.
4. Game artifact: publish `export/site/borderland-guild.html` to the game artifact URL with
   `files: {"index.pck.txt": "export/site/index.pck.txt"}` (the engine files are already there
   and unchanged).
5. If sprites or chains changed, update `docs/chains.html`, publish it to the chains artifact
   URL, and commit it.
