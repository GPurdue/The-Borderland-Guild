# The Borderland Guild

An original Settlers-style economy game made in Godot 4.3, for phones, desktop and the web.
Place buildings, link their flags with roads, and carriers pass goods hand to hand along the
network: logs become planks, wheat becomes flour and bread, pigs raised on wheat and water go to
the butcher for meat, fish and meat become rations, the
quarry digs stone, and miners in the dry rocky wastes dig coal and iron ore for the smelter and toolmaker. All the pixel art is drawn in code, and every sound is synthesised by a script.

![The game running on a phone](screenshots/playtest.png)

## How to play
1. Tap **Build** and pick a **Woodcutter**, then tap an empty spot near trees. Its flag appears below it.
2. Tap **Road**, tap the HQ's flag, then tap the new building's flag. Carriers bring planks and it gets built.
3. Add a **Sawmill** next and link it with a road: logs go in, planks come out. A **Forester** replants trees.
4. The build menu lists buildings in the order you need them, with what goes in, what comes out and the cost.
5. Every new worker needs a tool. The HQ starts with 10; after that, the toolmaker makes them.
   Mines go on the rocky wastes in a far corner of the map, next to boulders veined with coal or iron ore.
6. You start with the land within 8 tiles of the HQ; beyond it the map is dark. Build a **Watchtower**
   inside your land and the land within 6 tiles of it becomes yours. You can only build, and your
   workers only gather, on your own land. Removing a watchtower gives its land back.
   Large buildings (sawmill, farm, mill, bakery, pig farm, smokehouse, smelter, toolmaker, storehouse) also need the
   tiles either side and the one behind clear; if anything is in the way those tiles flash red.
7. Tap a building to see the area it works. **Remove** takes away buildings, flags and roads (tap twice).
   Tap the HQ (or a storehouse) and then **Distribution** to choose where shared goods go first:
   tap a building to move it up the queue, or tap **On** to stop sending that good there.
8. **Speed** cycles x1 / x3 / x6 / x0.5. Drag to look around; pinch, scroll or use the + / - buttons to zoom.
   On desktop, arrows or WASD pan, + and - zoom, and Esc closes menus.
9. The note and speaker buttons under the zoom turn the music and the sound effects on or off.
10. The game saves itself every 15 seconds and when you leave, and picks up where you left off.
   The map button under the speaker starts a new map (tap it twice; the old one is lost).
   The star button opens a demo town with every building up and working (tap it twice). Nothing
   there is saved; tap the star again to go back to your own game.
11. The board at the top left shows your current goal. Reach it and its reward is added to the HQ;
   21 goals take you through every production chain.
12. Build a **Market** and a merchant with a pack mule calls every few minutes, walking in from the
   edge of the map. Tap him (or the market) for his two or three deals: goods you have plenty of for
   goods you are short of. The price comes out of your stores (the HQ first), what you buy goes into
   the HQ, and he moves on after one deal or when he tires of waiting.

## Production chains
- Wood: woodcutter → sawmill (planks), forester replants
- Bread: farm (wheat) → mill (flour) + well (water) → bakery
- Food: fisher (near ponds) and hunter (in forests) → smokehouse (rations)
- Meat: pig farm (wheat and water; its pigs root about in the pen) → butcher (two meat from each pig),
  a steady supply of meat for the smokehouse that doesn't depend on forests
- Stone: quarry, fed with bread or rations
- Land: watchtower (planks and stone) claims the land around it
- Storage: storehouse (planks and stone) keeps spare goods out where they are made and needed
- Trade: market (planks and stone): a visiting merchant swaps spare goods for scarce ones, at a
  fair price a little in his favour (tools and iron are worth more than logs and planks)
- Metal: coal mine and iron mine on the rocky wastes (fed with bread or rations) → smelter (iron) → toolmaker (tools, with a plank)

Goods go straight to the building that needs them. A building that has none comes first, so
no kind of building is starved. When several kinds want the same good (logs, planks, wheat,
water, bread and rations), the distribution settings decide which kind is served first among
equals; by default building sites come first for logs and planks, the mill and bakery before
the pig farm, the quarry first for bread and the mines first for rations. Building sites are
supplied in the order they were placed. Then the shortest walk by road wins, though a building
with fewer in hand can win from a little further away. Workshops hold up to 4 of each input. Goods nobody needs go to the nearest store by road
(the HQ or a storehouse), and a building that asks for a good gets it from the nearest store
that has one. The bar at the top shows the total in all stores.

## Future updates

### End game
- **The Guild Hall is the win.** It needs every production chain running (see below). Finishing
  it ends the map with a big celebration from the King.
- **A kingdom of maps.** Each new map is a region of the kingdom that adds one of the new biomes
  below, so every map brings something new to build. Finished regions are marked on a kingdom
  map.
- **Sandbox afterwards.** You can keep playing a finished map, with a stats screen (goods made
  over time, idle or short buildings) and achievements to chase, such as "never ran out of bread".

### New production chains
- **Brewery → inn**: wheat and water make beer; an inn serves bread and beer to grow the
  population, giving more carriers and workers.
- **Guild Hall**: a grand final building that needs stone (or granite), planks, iron, cloth and
  coins. It ties the chains together as the end goal, and the King celebrates it.
- Sheep and weaver (wool and cloth) and the gold mine and mint (coins) come with the
  highlands below.

### New biomes
Each map gets distinct regions to expand into with watchtowers, each with resources found
nowhere else. They sit in different corners and edges from the rocky wastes.
- **Marsh**: shallow green water, reed beds and boardwalk roads.
  - Reed cutter: reeds for thatch, or baskets for rations.
  - Peat cutter: peat burns like coal in the smelter.
  - Eels: a second source of fish.
- **Highlands**: mountain tiles block roads, so routes have to go around them.
  - Gold and silver veins, for a gold mine and a mint (coins, with coal).
  - Sheep graze only on the hills: wool for a weaver (cloth).
  - Granite: a stronger stone for grander buildings like a Guild Hall.
- **Clay riverbank**: a river runs across the map.
  - Clay pit → brickworks: bricks, fired with coal.
  - Sand → glassworks: glass for windows in a later building tier.
- **Deepwood**: dark, dense old trees.
  - Hardwood: slow to grow, for sturdy buildings and tools.
  - Beekeeper: honey for a mead brewery.
  - Mushrooms and richer game for hunters.
- **Coast**: along one map edge.
  - Salt pans: salt lets the smokehouse cure better rations.
  - Harbour: sea fish.
  - Pearls: rare, and worth a lot to a trader.

## Files
- `game.gd` - game logic, input, UI and drawing
- `art.gd` - every sprite, the ground, water, roads and the wind shader, drawn in code
- `main.tscn` - a single Node2D with the game script
- `project.godot` - GL Compatibility renderer, stretches to any screen, upright or sideways
- `sounds/` - music, birdsong, wind and effects, made by `tools/make_sounds.py`
- `tools/make_sounds.py` - synthesises every sound with numpy (run it again after changing a sound; needs ffmpeg)
- `fonts/` - Silkscreen pixel font (SIL Open Font License, see `fonts/OFL.txt`)
- `tests/playtest.gd` - plays the game through simulated taps and checks the economy
- `web/` - web build script and the page that loads it
- `screenshots/` - pictures of the game

## Automated playtest
Builds every production chain on a generated map by tapping the buttons and the map, runs the
economy, checks that every good gets made, trades with a merchant at a market, checks that
removals leave roads, flags and goods consistent, and saves screenshots (to `$SHOT_DIR`, or Godot's `user://` folder):

```
SHOT_DIR=/some/folder MAP_SEED=1 godot --resolution 540x960 -s tests/playtest.gd
```

On a machine without a screen, wrap it in `xvfb-run -a`.

## Web build
`export_presets.cfg` has a Web preset (no threads, so it runs without special server headers).
`web/build_web.sh` exports it and packs it into `export/site/` for publishing with `web/play.html`.
The engine is stored gzipped as base64 text, which `play.html` decodes in the browser, because
the raw 35 MB `.wasm` is too large to host as one file. If the sizes the script prints change,
update `FILES` and `fileSizes` in `play.html`.

## Android export
Editor > Project > Install Android Build Template, set up the Android SDK, then Project > Export > Android.
