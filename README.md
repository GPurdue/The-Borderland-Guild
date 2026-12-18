# The Borderland Guild

**Play it in your browser: https://gpurdue.github.io/The-Borderland-Guild/**

An original Settlers-style economy game made in Godot 4.3, for phones, desktop and the web.
Place buildings, link their flags with roads, and carriers pass goods hand to hand along the
network: logs become planks, wheat becomes flour and bread, pigs raised on wheat and water go to
the butcher for meat, fish and meat become rations, a brewery makes beer that an inn serves
with bread to cheer the workers around it, the quarry digs stone, and miners in the dry rocky wastes dig coal and iron ore for the smelter and toolmaker, and up in the
highlands sheep graze for the weaver, granite is cut and gold ore is struck into coins, and by the river clay is fired
into bricks and sand from over a bridge melted into glass. All the pixel art is drawn in code, and every sound is synthesised by a script.

![The game running on a phone](screenshots/playtest.png)

## How to play
1. Tap **Build** and pick a **Woodcutter**, then tap an empty spot near trees. Its flag appears below it.
2. Tap **Road**, tap the HQ's flag, then tap the new building's flag. Carriers bring planks and it gets built.
3. Add a **Sawmill** next and link it with a road: logs go in, planks come out. A **Forester** replants trees.
4. The build menu lists buildings in the order you need them, with what goes in, what comes out and the cost.
5. Every new worker needs a tool. The HQ starts with 12, and building the quarry brings two more;
   after that, the toolmaker makes them. While tools are short the woodcutter, sawmill, quarry
   and the bread chain get them first, and removing a building gives its tool back.
   Mines go on the rocky wastes in a far corner of the map, next to boulders veined with coal or iron ore.
6. You start with the land within 8 tiles of the HQ; beyond it the map is dark. Build a **Watchtower**
   inside your land and the land within 6 tiles of it becomes yours. You can only build, and your
   workers only gather, on your own land. Removing a watchtower gives its land back.
   Large buildings (sawmill, farm, mill, bakery, pig farm, smokehouse, smelter, toolmaker, storehouse, brewery, inn) also need the
   tiles either side and the one behind clear; if anything is in the way those tiles flash red.
7. Tap a building to see the area it works. **Remove** takes away buildings, flags and roads (tap twice).
   Tap the HQ (or a storehouse) and then **Distribution** to choose where shared goods go first:
   tap a building to move it up the queue, or tap **On** to stop sending that good there.
8. **Speed** cycles x1 / x3 / x6 / x0.5. Drag to look around; pinch, scroll or use the + / - buttons to zoom.
   On desktop, arrows or WASD pan, + and - zoom, and Esc closes menus.
9. The note and speaker buttons under the zoom turn the music and the sound effects on or off.
10. The game saves itself every 15 seconds and when you leave, and picks up where you left off.
   The map button under the speaker starts a new map (tap it twice; the old one is lost).
   New maps are 64 x 64 tiles; a game saved on the older 40 x 40 map keeps it until you start a new one.
   The star button opens a demo town with every building up and working (tap it twice). Nothing
   there is saved; tap the star again to go back to your own game.
11. The board at the top left shows your current goal. Reach it and its reward is added to the HQ;
   33 goals take you through every production chain, ending with the Guild Hall.
12. Build a **Market** and a merchant with a pack mule calls every few minutes, walking in from the
   edge of the map. Tap him (or the market) for his card, with his portrait and two or three deals: goods you have plenty of for
   goods you are short of. The price comes out of your stores (the HQ first), what you buy goes into
   the HQ, and he moves on after one deal or when he tires of waiting.
13. Build an **Inn** among your busiest buildings and keep it in bread and beer (from a **Brewery**).
   Every 30 seconds it serves a round, one loaf and one beer, and while the round lasts every
   building within 4 tiles of it works a quarter faster: drinkers sit out on its bench and notes
   float up over the buildings it cheers. Tap it to see its area and how many it cheers. Two inns
   don't add up, so spread them out.
14. In one corner of the map rise the **Highlands**: green hills with snowy mountains. Nothing can
   be built on a mountain and roads must go round. Reach them with watchtowers for granite, gold
   and open pasture: the granite pit, gold mine and sheep farm can only go on the hills.
15. The stock bar at the top only shows goods you have had in your stores, so it starts small and
   grows (onto a second row) as your economy does. Its boards group the goods by kind: building
   materials (with clay, bricks, sand and glass), food and drink, metal and coins, and wool and cloth.
16. Tap the stock bar for the stores list: every good, with how many your stores hold and how many
   have been made since the start ("23 Stored / 82 Made"). Goods not found yet show as dark shapes. Tap the bar again to
   close it.
17. A **river** curls round another corner of the map, with red **clay banks** on your side and
   **sand** on the far side. Reach it with watchtowers: a **clay pit** goes on the clay and a
   **brick kiln** fires the clay with coal into bricks. Roads can't cross water, so build a
   **Bridge** (Land & Trade): tap the river where it is narrow and it is laid straight across
   (up to 5 tiles), with a flag on each bank. Or just draw a road from a flag on one bank to a
   flag on the other: if both banks are your land, a bridge is laid at the best crossing, with
   the road to it on each side. Once built it carries a road over and claims a
   little land round its far end, enough for a watchtower; then a **sand pit** goes on the sand
   and a **glassworks** melts it with coal into glass. Remove takes a bridge down again.

## Production chains
- Wood: woodcutter → sawmill (planks), forester replants
- Bread: farm (wheat) → mill (flour) + well (water) → bakery
- Food: fisher (near ponds) and hunter (in forests) → smokehouse (rations)
- Meat: pig farm (wheat and water; its pigs root about in the pen) → butcher (two meat from each pig),
  a steady supply of meat for the smokehouse that doesn't depend on forests
- Beer: brewery (wheat and water) → inn (beer and bread), which makes the work within 4 tiles go
  25% faster while it is served
- Stone: quarry, fed with bread or rations
- Land: watchtower (planks and stone) claims the land around it
- Storage: storehouse (planks and stone) keeps spare goods out where they are made and needed
- Trade: market (planks and stone): a visiting merchant swaps spare goods for scarce ones, at a
  fair price a little in his favour (tools and iron are worth more than logs and planks)
- Metal: coal mine and iron mine on the rocky wastes (fed with bread or rations) → smelter (iron) → toolmaker (tools, with a plank)
- Granite: granite pit on the hills by the speckled boulders (fed with bread or rations), a
  harder stone for the mint
- Coins: gold mine on the hills by the gold-veined boulders (fed) → mint (gold ore and coal, two coins)
- Cloth: sheep farm on open hills (its flock grazes the free hill tiles around it) → weaver (two wool, one cloth)
- Bricks: clay pit (on the clay banks) → brick kiln (clay and coal, two bricks)
- Glass: sand pit (on the sand over the river) → glassworks (two sand and coal, one glass)
- Bridge (planks and stone): carries a road over the river
- **Guild Hall** (granite, coins, cloth, bricks and glass, one per map): finishing it founds the guild and wins
  the game, with a screen showing how long it took, how many buildings are at work and how many
  goods were made. Tap Keep building to play on.

Goods go straight to the building that needs them. A building that has none comes first, so
no kind of building is starved. When several kinds want the same good (logs, planks, wheat,
water, bread and rations), the distribution settings decide which kind is served first among
equals; by default building sites come first for logs and planks, the mill and bakery before
the pig farm and then the brewery, the quarry first for bread (the inn last) and the mines first
for rations. Building sites are
supplied in the order they were placed. Then the shortest walk by road wins, though a building
with fewer in hand can win from a little further away. Workshops hold up to 4 of each input.
Some workers rest while the stores have plenty of what they make: the quarry at 10 stone, each
mine at 8 of its ore, the mill at 8 flour, the bakery at 20 bread, the brewery at 6 beer and the
smelter and toolmaker at 8 iron and 8 tools; they keep going while the current goal asks for more. Goods nobody needs go to the nearest store by road
(the HQ or a storehouse), and a building that asks for a good gets it from the nearest store
that has one. The bar at the top shows the total in all stores.

## Future updates

### Next up (to decide)
- **River and bridges** (added): a river round one corner, clay banks, sand over the water and
  bridges. See How to play and Production chains.

### Not planned
Tapping a boulder to build its mine, seasons, houses for settlers, save slots, a kingdom of
separate maps, pack donkeys, pausing a building, graphs in the Stores list, and a construction
priority.

### End game
- **The Guild Hall is the win** (added): see Production chains.
- **One map that keeps growing.** The new biomes below are added to the same map as regions you
  unlock as you expand, like the river corner. The map may grow a little to fit them, about one
  extra ring of land per biome.
- **Sandbox afterwards.** You can keep playing a finished map, with a stats screen (goods made
  over time, idle or short buildings) and achievements to chase, such as "never ran out of bread".

### New biomes
The map gets distinct regions to expand into with watchtowers, each with resources found
nowhere else. They sit in different corners and edges from the rocky wastes.
- **Marsh**: shallow green water, reed beds and boardwalk roads.
  - Reed cutter: reeds for thatch, or baskets for rations.
  - Peat cutter: peat burns like coal in the smelter.
  - Eels: a second source of fish.
- **Highlands** (added): see the How to play and Production chains sections. Still to come:
  silver veins.
- **Clay riverbank** (added): see River and bridges above. Glass could also go into windows for
  a later building tier.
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
- `tests/dev/` - small scripts that save sprite sheets and UI screenshots (usage at the top of `CLAUDE.md`)
- `web/` - web build script and the page that loads it
- `tools/artifact_page.py` - makes the claude.ai artifact copy of `web/play.html`
- `docs/chains.html` - the Production Chains and assets page (every sprite and chain)
- `screenshots/` - pictures of the game

## Automated playtest
Builds every production chain on a generated map by tapping the buttons and the map, runs the
economy, checks that every good gets made, that an inn speeds up the work around it, checks the highlands (mountains, hill-only
buildings, the stock bar, and the highland goods), checks the river (its banks, a bridge built, a road drawn across laying out a bridge,
crossed, saved and removed, and the river's goods), trades with a merchant at a market, checks that
removals leave roads, flags and goods consistent, and saves screenshots (to `$SHOT_DIR`, or Godot's `user://` folder):

```
SHOT_DIR=/some/folder MAP_SEED=1 godot --resolution 540x960 -s tests/playtest.gd
```

On a machine without a screen, wrap it in `xvfb-run -a`.

## Web build
`export_presets.cfg` has a Web preset (no threads, so it runs without special server headers).
`web/build_web.sh` exports it and packs it into `export/site/` for publishing with `web/play.html`.
The engine is stored gzipped as base64 text, which `play.html` decodes in the browser, because
the raw 35 MB `.wasm` is too large to host as one file. The script writes the new file sizes and
a fingerprint of the game data into `play.html` itself.

## Android export
Editor > Project > Install Android Build Template, set up the Android SDK, then Project > Export > Android.
