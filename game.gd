extends Node2D
# The Borderland Guild prototype: flags, roads, carriers, a woodcutter -> sawmill chain,
# and foresters that plant new trees. Drag to pan, pinch or scroll to zoom.
# Pixel art is drawn in code (art.gd) and shown at 2x. Written for Godot 4.x.

const Art = preload("res://art.gd")

# The map's size in tiles, and the castle's tile. New maps are 64 x 64; a game saved before
# the map grew keeps its 40 x 40 map (see _set_map_size).
const MAP_SIZE = 64
const OLD_MAP_SIZE = 40
var GW = MAP_SIZE
var GH = MAP_SIZE
const CELL = 32.0
const ORIGIN = Vector2(16, 16)   # world position of node (0, 0)
const PIX = 2.0                  # world pixels per art pixel
var HQ_POS = Vector2i(32, 29)
const CARRIER_SPEED = 3.0
const FLAG_CAP = 6
const HQ_QUEUE = 2     # goods the HQ puts out at its flag for each road
const INPUT_KEEP = 4      # a workshop asks for this many of each input (in stock plus on the way)
const STOCK_DETOUR = 6    # road tiles a good will go further to reach a building with one fewer in hand
const DIRS = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

const BUILD_TIME = 6.0
const CHOP_TIME = 6.0
# The woodcutter reaches further than the forester plants, so a woodcutter next to a forester
# can reach every tree it plants (otherwise the forester can fill up its far side and stop).
const WOOD_RADIUS = 6
const FOREST_RADIUS = 5
const FOREST_MAX = 20      # a forester stops planting when this many trees and saplings are in range
const PLANT_TIME = 7.0
const GROW_TIME = 30.0

const BOTTOM_BAR = 110.0
const ZOOM_MIN = 0.5
const ZOOM_MAX = 3.0
const ZOOM_START = 1.815
# Game speeds the speed button cycles through: the time scale, its label and its icon. "x1"
# runs a little slower than real time so there's time to watch; "x0.5" is half that.
const SPEEDS = [[0.75, "x1", "speed1"], [3.0, "x3", "speed2"], [6.0, "x6", "speed3"], [0.375, "x0.5", "speed_half"]]
const ZOOM_STEP = 1.1     # each scroll notch or zoom button press
const DRAG_START = 10.0    # pixels a finger must move before a touch counts as a drag, not a tap

const GOODS = ["log", "plank", "stone", "granite", "clay", "brick", "sand", "glass", "wheat", "flour", "water", "bread", "fish", "pig", "meat", "rations", "beer",
		"coal", "ironore", "goldore", "iron", "tools", "coins", "wool", "cloth"]
# The stock bar's boards, and the stores list's: each of these goods starts a new one
# (building materials, food and drink, ore and what is made of it, wool and cloth).
const BAR_GROUPS = ["log", "wheat", "coal", "wool"]
const BAR_GROUP_NAMES = ["Building materials", "Food & drink", "Metal & coins", "Wool & cloth"]
const GOOD_NAMES = {"log": "Logs", "plank": "Planks", "stone": "Stone", "wheat": "Wheat", "flour": "Flour",
	"water": "Water", "bread": "Bread", "fish": "Fish", "pig": "Pigs", "meat": "Meat", "rations": "Rations",
	"beer": "Beer", "coal": "Coal", "ironore": "Iron ore", "iron": "Iron", "tools": "Tools", "granite": "Granite",
	"goldore": "Gold ore", "coins": "Coins", "wool": "Wool", "cloth": "Cloth", "clay": "Clay", "brick": "Bricks",
	"sand": "Sand", "glass": "Glass"}
# In the order they are needed: wood first, then the food chain, then the quarry (its workers
# eat bread), then the metal chain that makes the tools every new worker needs. The brewery
# comes after the bakery and pig farm, so they are served wheat and water first.
const BUILDING_TYPES = ["woodcutter", "sawmill", "forester", "farm", "well", "mill", "bakery", "fisher", "hunter",
		"pigfarm", "butcher", "smokehouse", "brewery", "inn", "quarry", "watchtower", "storehouse", "coalmine", "ironmine", "smelter", "toolmaker", "marketplace",
		"granitequarry", "goldmine", "mint", "sheepfarm", "weaver", "claypit", "kiln", "bridge", "sandpit", "glassworks", "guildhall"]
# What each building takes in and gives out, shown as icons on its build button.
const CHAINS = {
	"woodcutter": [["tree_round"], ["log"]], "sawmill": [["log"], ["plank"]],
	"forester": [[], ["sapling2"]], "farm": [[], ["wheat"]], "well": [[], ["water"]],
	"mill": [["wheat"], ["flour"]], "bakery": [["flour", "water"], ["bread"]],
	"fisher": [["pond"], ["fish"]], "hunter": [["tree_pine"], ["meat"]],
	"pigfarm": [["wheat", "water"], ["pig"]], "butcher": [["pig"], ["meat", "meat"]],
	"smokehouse": [["fish", "meat", "log"], ["rations"]],
	"brewery": [["wheat", "water"], ["beer"]], "inn": [["bread", "beer"], ["cheer_note"]],
	"quarry": [["rock_small", "bread", "rations"], ["stone"]],
	"coalmine": [["ore_coal", "bread", "rations"], ["coal"]],
	"ironmine": [["ore_iron", "bread", "rations"], ["ironore"]],
	"smelter": [["coal", "ironore"], ["iron"]],
	"toolmaker": [["iron", "plank"], ["tools"]],
	"watchtower": [[], ["post"]],
	"storehouse": [["plank", "bread"], ["plank", "bread"]],
	"marketplace": [["plank", "stone"], ["iron", "tools"]],
	"granitequarry": [["ore_granite0", "bread", "rations"], ["granite"]],
	"goldmine": [["ore_gold0", "bread", "rations"], ["goldore"]],
	"mint": [["goldore", "coal"], ["coins", "coins"]],
	"sheepfarm": [["sheep_graze"], ["wool"]],
	"weaver": [["wool", "wool"], ["cloth"]],
	"claypit": [["clay_bank"], ["clay"]], "kiln": [["clay", "coal"], ["brick", "brick"]],
	"bridge": [["plank", "stone"], ["bridge_deck"]],
	"sandpit": [["sand_bank"], ["sand"]], "glassworks": [["sand", "coal"], ["glass"]],
	"guildhall": [["coins", "brick", "glass"], ["flag_icon"]],
}
const COSTS = {
	"woodcutter": {"plank": 2},
	"forester": {"plank": 2},
	"sawmill": {"plank": 2, "log": 1},
	"quarry": {"plank": 2},
	"well": {"plank": 1, "stone": 1},
	"farm": {"plank": 2, "stone": 1},
	"mill": {"plank": 2, "stone": 2},
	"bakery": {"plank": 2, "stone": 2},
	"fisher": {"plank": 2},
	"hunter": {"plank": 2},
	"pigfarm": {"plank": 3, "stone": 1},
	"butcher": {"plank": 2, "stone": 1},
	"smokehouse": {"plank": 2, "stone": 1},
	"brewery": {"plank": 2, "stone": 2},
	"inn": {"plank": 3, "stone": 3},
	"coalmine": {"plank": 3},
	"ironmine": {"plank": 3},
	"smelter": {"plank": 2, "stone": 3},
	"toolmaker": {"plank": 2, "stone": 2},
	"watchtower": {"plank": 3, "stone": 2},
	"storehouse": {"plank": 3, "stone": 2},
	"marketplace": {"plank": 3, "stone": 2},
	"granitequarry": {"plank": 2},
	"goldmine": {"plank": 3},
	"mint": {"plank": 2, "granite": 2},
	"sheepfarm": {"plank": 3, "stone": 1},
	"weaver": {"plank": 2, "stone": 1},
	"claypit": {"plank": 2},
	"kiln": {"plank": 2, "stone": 3},
	"bridge": {"plank": 4, "stone": 2},
	"sandpit": {"plank": 2},
	"glassworks": {"plank": 2, "stone": 2},
	"guildhall": {"granite": 6, "coins": 8, "cloth": 5, "brick": 6, "glass": 4},   # the last goal: building it wins
}
const TITLES = {
	"woodcutter": "Woodcutter", "forester": "Forester", "sawmill": "Sawmill", "quarry": "Quarry",
	"well": "Well", "farm": "Farm", "mill": "Mill", "bakery": "Bakery",
	"fisher": "Fisher", "hunter": "Hunter", "smokehouse": "Smokehouse",
	"pigfarm": "Pig farm", "butcher": "Butcher", "brewery": "Brewery", "inn": "Inn",
	"coalmine": "Coal mine", "ironmine": "Iron mine", "smelter": "Smelter", "toolmaker": "Toolmaker",
	"watchtower": "Watchtower", "storehouse": "Storehouse", "marketplace": "Market",
	"granitequarry": "Granite pit", "goldmine": "Gold mine", "mint": "Mint",
	"sheepfarm": "Sheep farm", "weaver": "Weaver", "guildhall": "Guild Hall",
	"claypit": "Clay pit", "kiln": "Brick kiln", "bridge": "Bridge", "sandpit": "Sand pit", "glassworks": "Glassworks",
}
# Buildings that work the land around them: how far they reach (in tiles) and what they do there.
const AREAS = {
	"woodcutter": WOOD_RADIUS, "forester": FOREST_RADIUS, "quarry": QUARRY_RADIUS, "farm": FARM_RADIUS,
	"fisher": FISH_RADIUS, "hunter": HUNT_RADIUS, "coalmine": MINE_RADIUS, "ironmine": MINE_RADIUS,
	"granitequarry": MINE_RADIUS, "goldmine": MINE_RADIUS, "sheepfarm": SHEEP_RADIUS,
	"inn": INN_RADIUS, "claypit": PIT_RADIUS, "sandpit": PIT_RADIUS,
}
const AREA_TEXT = {
	"woodcutter": "fells trees in the marked area", "forester": "plants trees in the marked area",
	"quarry": "cuts rocks in the marked area", "farm": "sows fields in the marked area",
	"fisher": "fishes the water in the marked area", "hunter": "hunts the forest in the marked area",
	"coalmine": "digs coal in the marked area", "ironmine": "digs iron ore in the marked area",
	"granitequarry": "cuts granite in the marked area", "goldmine": "digs gold ore in the marked area",
	"sheepfarm": "grazes its sheep on the hills in the marked area",
	"inn": "with bread and beer in, work in the marked area goes a quarter faster",
	"claypit": "digs clay from the banks in the marked area", "sandpit": "digs sand in the marked area",
}
const BLURBS = {
	"woodcutter": "build near trees", "forester": "plants trees around it",
	"sawmill": "logs into planks", "quarry": "cuts stone, eats bread or rations",
	"fisher": "build by water", "hunter": "build by a forest", "smokehouse": "fish or meat and a log into rations",
	"pigfarm": "raises pigs on wheat and water", "butcher": "a pig into two meat",
	"brewery": "wheat and water into beer", "inn": "bread and beer: nearby work goes faster",
	"well": "draws water", "farm": "sows and harvests wheat",
	"mill": "wheat into flour", "bakery": "flour and water into bread",
	"coalmine": "on rock by coal, eats bread", "ironmine": "on rock by iron, eats bread",
	"smelter": "coal and iron ore into iron", "toolmaker": "iron and a plank into tools",
	"watchtower": "claims the land around it",
	"storehouse": "keeps spare goods near where they are made and needed",
	"marketplace": "a merchant calls to swap spare goods for ones you lack",
	"granitequarry": "on the hills by granite, eats bread", "goldmine": "on the hills by gold, eats bread",
	"mint": "gold ore and coal into coins", "sheepfarm": "on open hills: sheep give wool",
	"weaver": "two wool into cloth",
	"claypit": "on the clay banks by the river", "kiln": "clay and coal into bricks",
	"bridge": "tap the river, or draw a road over it", "sandpit": "on the sand over the river",
	"glassworks": "two sand and coal into glass",
	"guildhall": "the guild's crowning work: raise it to found the guild",
}
# Workshops: goods used for each one made, and seconds to make it.
const RECIPES = {
	"sawmill": {"in": {"log": 1}, "out": "plank", "time": 5.0},
	"mill": {"in": {"wheat": 1}, "out": "flour", "time": 6.0},
	"bakery": {"in": {"flour": 1, "water": 1}, "out": "bread", "time": 8.0},
	"pigfarm": {"in": {"wheat": 1, "water": 1}, "out": "pig", "time": 12.0},
	# "n": how many it makes at a time (a pig gives two meat).
	"butcher": {"in": {"pig": 1}, "out": "meat", "n": 2, "time": 9.0},
	# "any": one of these as well (fish or meat).
	"smokehouse": {"in": {"log": 1}, "any": ["fish", "meat"], "out": "rations", "time": 8.0},
	"brewery": {"in": {"wheat": 1, "water": 1}, "out": "beer", "time": 10.0},
	"smelter": {"in": {"coal": 1, "ironore": 1}, "out": "iron", "time": 8.0},
	"toolmaker": {"in": {"iron": 1, "plank": 1}, "out": "tools", "time": 9.0},
	"weaver": {"in": {"wool": 2}, "out": "cloth", "time": 9.0},
	"mint": {"in": {"goldore": 1, "coal": 1}, "out": "coins", "n": 2, "time": 10.0},
	"kiln": {"in": {"clay": 1, "coal": 1}, "out": "brick", "n": 2, "time": 10.0},
	"glassworks": {"in": {"sand": 2, "coal": 1}, "out": "glass", "time": 11.0},
}
# Mines: the seam they dig and the good it gives. They dig seams nearby: the coal and iron
# mines on the rocky wastes, the granite quarry and gold mine (HILL_ONLY) on the highlands.
const MINES = {"coalmine": ["coal", "coal"], "ironmine": ["iron", "ironore"],
		"granitequarry": ["granite", "granite"], "goldmine": ["gold", "goldore"]}
# Workers who eat as they go, and what they eat.
const EATERS = ["quarry", "coalmine", "ironmine", "granitequarry", "goldmine"]
const FOODS = ["bread", "rations"]
# Distribution: for each good that more than one kind of building wants, who is served
# first. "build" is any building site waiting for materials. Goods not listed here (added
# later to RECIPES or COSTS) start with the building sites, then in build menu order.
const DIST_DEFAULT = {
	"log": ["build", "sawmill", "smokehouse"],
	"plank": ["build", "toolmaker"],
	"bread": ["quarry", "coalmine", "ironmine", "granitequarry", "goldmine"],
	"rations": ["coalmine", "ironmine", "quarry", "granitequarry", "goldmine"],
	"coal": ["smelter", "mint", "kiln", "glassworks"],
}
# Large buildings also take the tiles either side and the one behind (their yard), so
# nothing else can be built, planted or routed there.
const LARGE = ["hq", "sawmill", "farm", "mill", "bakery", "pigfarm", "smokehouse", "smelter", "toolmaker", "storehouse", "brewery", "inn",
		"sheepfarm", "mint", "guildhall"]
const YARD = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]
const NO_ROOM = "Not enough room for a large building"
const MINE_RADIUS = 2
const MINE_TIME = 8.0
const ORE_PER_SEAM = 40   # loads in each ore boulder
var SEAMS = 10           # clumps of ore boulders in the wastes, coal and iron in turn
var WASTE_SIZE = 35.0    # how far the corner wastes reach along each edge of the map
const ORE_PER_MEAL = 4     # miners eat one loaf (or ration) per four loads
const MINE_STOCK = 8       # a mine rests while the HQ holds this many of what it digs
# A building's worker needs a tool before starting. The HQ has a few to begin with; the
# workers who make tools (miners, smelter and toolmaker) bring their own, so making more
# tools can never be held up for want of one.
# 12 (was 10): the goals need 9 workers before the toolmaker, so this leaves room for a few
# extras (a fisher, a second farm) without the bakery or quarry going without.
const START_TOOLS = 12
const OWN_TOOLS = ["coalmine", "ironmine", "smelter", "toolmaker", "watchtower", "storehouse", "marketplace", "inn", "guildhall", "bridge"]
# When tools are short, these workers get them first, in this order: without planks, stone and
# bread nobody can reach the wastes to make more, so a fisher or pig farm built early can't
# take the quarry's tool and leave the guild stuck. Everyone else follows in the order built.
const TOOLS_FIRST = ["woodcutter", "sawmill", "quarry", "farm", "well", "mill", "bakery"]
# Workshops that rest while the stores hold this many of what they make (unless a goal asks
# for more): the toolmaker doesn't burn every seam's ore into tools nobody needs yet, and once
# there is bread to spare the mill leaves the wheat for the pig farm. The brewery stops at a few
# barrels, enough to keep the inns going, and leaves the rest of the wheat and water for bread.
const MAKE_STOCK = {"mill": 8, "bakery": 20, "smelter": 8, "toolmaker": 8, "brewery": 6, "weaver": 8, "mint": 20,
		"kiln": 12, "glassworks": 8}
# The highlands: a wedge of green hills in a corner of the map away from the wastes, with
# impassable mountains, granite and gold seams, and pasture for sheep.
var HILL_SIZE = 27.0      # how far the hills reach along each edge of their corner
var MOUNTAINS_WANT = [7, 9]   # how many mountains, at least and at most
var HILL_SEAMS = [["gold", 3], ["granite", 5]]   # clumps of each kind of boulder (the gold, pickier, first)
const HILL_ONLY = ["granitequarry", "goldmine", "sheepfarm"]
# Mountains: [sprite, width, depth] of the footprint in tiles (the sprite is as wide).
const MOUNTAINS = [["mountain0", 4, 2], ["mountain1", 3, 2], ["mountain2", 4, 2], ["mountain3", 2, 2]]
const SHEEP_RADIUS = 3
const SHEEP_PASTURE = 8     # free hill tiles in reach a sheep farm needs
const SHEEP_MAX = 4         # sheep grazing round each farm
const WOOL_TIME = 14.0
const WOOL_STOCK = 12       # the sheep farm rests while the stores hold this much wool
# The river: it curls round one corner of the map, away from the wastes and the highlands,
# with clay banks on the castle's side and sand on the far side. Only a bridge crosses it.
var RIVER_GAP = 21.0     # tiles from the castle to the middle of the river, towards its corner
const RIVER_HALF = 1.25    # half its width, in tiles (so it is always at least two tiles across)
const CLAY_BAND = 2.4      # how far the clay reaches back from the near bank
const SAND_BAND = 3.6      # and the sand from the far bank
const BRIDGE_MAX = 5       # water tiles a bridge can span
const PIT_RADIUS = 2       # the clay and sand pits dig the clay or sand this near
const PIT_TIME = 9.0
const PIT_STOCK = 12       # a pit rests while the stores hold this much clay or sand
# Your land: tiles within this many of the HQ or a finished watchtower. Only there can you
# build and work; past it the map is dark, fading out over FOG_FADE tiles in a dither.
const LAND_HQ = 8.0
const LAND_TOWER = 6.0
const LAND_BRIDGE = 3.0   # a finished bridge claims a little land round its far end
const FOG_FADE = 1.8
const FOG_LAND_MAX = 128   # castle, towers and bridges the darkness can light (enough to cover the map; phones cap shader arrays)
const POST_SPACING = 3.5   # tiles between the fence posts along the border
const WELL_TIME = 8.0
const QUARRY_RADIUS = 6
const CUT_TIME = 7.0
const FISH_RADIUS = 4
const FISH_TIME = 10.0
const HUNT_RADIUS = 5
const HUNT_TIME = 12.0
const HUNT_MIN_TREES = 6   # game needs a real forest, not a few trees
const STONE_PER_ROCK = 12
const STONE_PER_BREAD = 2   # quarry workers eat one loaf per two stones
const STONE_STOCK = 10     # the quarry rests while the HQ holds this much stone
const FARM_RADIUS = 2
const FARM_FIELDS = 6
const SOW_TIME = 5.0
const FIELD_TIME = 40.0
const HARVEST_TIME = 4.0
# The inn: it keeps bread and beer in, and every INN_ROUND seconds serves a round (one of each).
# While a round lasts, buildings within INN_RADIUS work CHEER_RATE times as fast. Inns don't add
# up: a building near two is cheered the same as near one.
const INN_RADIUS = 4
const INN_ROUND = 30.0
const INN_SERVES = ["bread", "beer"]
const INN_KEEP = 2
const CHEER_RATE = 1.25
const NOT_CHEERED = ["watchtower", "storehouse", "marketplace", "inn", "guildhall", "bridge"]   # nothing there to speed up
const CHEER_EVERY = 5.0    # seconds between the notes over a cheered building
const CHEER_RISE = 1.6     # how long each note takes to drift up and fade
# Shown on cards and build buttons in place of the plain sprite: the mill with its sails, the
# inn with its drinkers.
const PICS = {"mill": "mill_icon", "inn": "inn_icon"}
# The merchant: once a market is built he calls every few minutes of game time, walking in
# from the map's edge, stays a while with two or three deals, then goes.
const MERCHANT_FIRST = 40.0    # game seconds from the first market to his first visit
const MERCHANT_EVERY = 180.0   # and between visits
const MERCHANT_STAY = 100.0    # how long he waits at the market
const MERCHANT_SPEED = 1.6     # tiles a second
# What each good is worth to him. He sells a lot worth about TRADE_LOT and asks a quarter
# more than it is worth in return, so trading is fair but a little dear.
const TRADE_VALUE = {"log": 1, "plank": 2, "stone": 2, "wheat": 1, "water": 1, "flour": 2, "fish": 2,
		"meat": 2, "pig": 3, "bread": 3, "rations": 4, "coal": 2, "ironore": 2, "iron": 6, "tools": 10, "beer": 3,
		"granite": 4, "wool": 2, "cloth": 5, "goldore": 4, "coins": 12, "clay": 1, "sand": 1, "brick": 3, "glass": 5}
const TRADE_LOT = 10.0
const TRADE_MARKUP = 1.25
const TRADE_KEEP = 3   # he never takes the last few of anything
const TRADE_LOW = 4    # a good counts as short below this many in store
const STATUS_SHOWN = ["store full", "no trees", "no room", "no rocks", "needs food", "no water", "no forest", "no ore", "needs tools",
		"needs beer", "needs bread", "no pasture", "no clay", "no sand"]
# The build menu's tabs: id, name, icon, and the buildings in each.
const BUILD_TABS = [   # All, then four groups; every building is in exactly one
	["all", "All", "", []],
	["industry", "Industry", "plank", ["woodcutter", "forester", "sawmill", "smelter", "toolmaker", "mint", "weaver", "kiln", "glassworks"]],
	["food", "Food & Farm", "wheat", ["farm", "well", "mill", "bakery", "fisher", "hunter", "pigfarm", "butcher", "smokehouse", "brewery", "inn", "sheepfarm"]],
	["mining", "Mining", "tools", ["quarry", "granitequarry", "coalmine", "ironmine", "goldmine", "claypit", "sandpit"]],
	["land", "Land & Trade", "flag0", ["watchtower", "bridge", "storehouse", "marketplace", "guildhall"]],
]
const UI_DARK = Color("2a1d1a")
const UI_WOOD = Color("5b3a22")
const UI_WOOD_LIGHT = Color("7a5233")
const UI_TEXT = Color("f3e2b8")
const UI_GOLD = Color("f2c94c")
# Where goods wait around a flag (top-left of each 16x8 sprite, relative to the flag).
# Goods waiting at a flag pile up at the foot of its pole: the first in front of it, then
# either side, then a second layer on those, leaving the flag's cloth (to the right) in view.
const GOOD_SLOTS = [Vector2(1, 7), Vector2(-10, 6), Vector2(12, 6), Vector2(-8, 1), Vector2(10, 1), Vector2(-9, -4)]
const HINTS = {
	"road": "Road: tap a flag or road, then another",
	"flag": "Flag: tap an empty spot, or a road to split it",
	"remove": "Remove: tap a building, flag or road, then again",
}

var occ = {}        # Vector2i -> "tree" | "sapling" | "building" | "yard" | "flag" | "road"
var trees = []      # Array of Vector2i (fully grown)
var rocks = {}      # Vector2i -> stone left
var water = {}      # Vector2i -> true (pond tiles)
var wastes = {}     # Vector2i -> true (dry rocky ground: only mines, flags and roads go here)
var hills = {}      # Vector2i -> true (the highlands' grassy hills)
var river = {}      # Vector2i -> true (the river's water tiles; they are in `water` too)
var clay = {}       # Vector2i -> true (the clay banks on the near side of the river)
var sand = {}       # Vector2i -> true (the sand on its far side)
var mountains = []  # {sprite, pos (top-left tile of the footprint), size, tiles (all it blocks)}
var hill_ores = {}  # the granite and gold boulders as the map was made (for old saves)
var pastures = {}   # sheep farm id -> the free hill tiles its sheep can graze
var sheep = {}      # sheep farm id -> [{at, to, wait, left}] for each of its sheep
var sheep_rng = RandomNumberGenerator.new()   # their own, so the game's random numbers don't change
var seen = {}       # good -> true once the stores have held it: the stock bar shows only these
var ores = {}       # Vector2i -> {type: "coal" | "iron" | "granite" | "gold", left: loads still in the seam}
var fields = {}     # Vector2i -> {age, farm}
var owned = {}      # Vector2i -> true: your land
var land_src = []   # [centre tile, radius] for the HQ and each finished watchtower
var posts = []      # world positions of the fence posts along the border
var fog_mat: ShaderMaterial
var produced = {}   # good -> how many have been made
var merchant = _merchant_new()   # the travelling merchant: where he is and what he offers
var trades = 0      # deals taken with merchants
var saplings = {}   # Vector2i -> age in seconds
var flags = {}      # Vector2i -> {pos, goods:[], roads:[road ids]}
var roads = []      # Array of road dictionaries (index == road id)
var buildings = {}  # int -> building dictionary
var next_id = 1
var hq_id = 0
var mode = "road"
var sel_flag = null
var sel_building = -1   # id of the building whose details are shown
var cheer_inns = []     # inns serving a round just now (their neighbours work faster)
var msg = ""
var msg_time = 0.0
var buttons = {}
var speed_btn = null
var speed_idx = 0
var dispatch_timer = 0.0
var remove_pending = null   # what the first Remove tap picked: {kind, key, label, time}
var no_room = []            # yard tiles in the way of the last large building tried
var no_room_t = 0.0         # how long they stay marked red
var fixed_seed = -1   # set before adding to the tree for a repeatable map (tests)
# The demo town: a separate map with every building up and working, never saved. Set
# before reloading the scene; your own game comes back on the next reload.
static var demo_next = false
const DEMO_SEED = 1
var demo = false
var demo_pending = 0.0
var demo_btn: Button

var cam: Camera2D
var art
var ground_tex: ImageTexture
var ground_mat: ShaderMaterial
var ground_vp: SubViewport   # the ground's shader runs here, once per art pixel, not per screen pixel
var fog_vp: SubViewport      # the fog is drawn here only when the land changes
var ground_tick = 0
var ground_src: TextureRect  # the ground image in ground_vp, moved so the part in view is drawn
var ground_shown = Rect2i()  # the part of the ground image (in art pixels) last drawn in ground_vp
var ground_items = []   # RenderingServer canvas items for the map border and ground
var road_img: Image
var road_tex: ImageTexture
var anim_t = 0.0
var wind_t = 0.0      # real seconds, drives the wind on the grass, trees and leaves
var leaves = []       # falling leaves: {pos, vel, life, phase, col}
var leaf_rng = RandomNumberGenerator.new()
var streaks = []      # wind wisps: {pos, age, life, len, phase}
var dust = []         # dust blown off the wastes: {pos, vel, life, max, phase, col}
var waste_tiles = []  # the wastes' tiles, for picking where dust lifts
var font_regular: FontFile
var font_bold: FontFile
var top_panel: ColorRect
var bottom_bar: HBoxContainer
var stock_labels = {}
var stock_cells = {}   # good -> its icon with the number below
var stores_panel: PanelContainer   # every good: how many in store and how many made (tap the stock bar)
var stores_scroll: ScrollContainer
var stores_catcher: Button
var demo_given = {}   # the demo town's ready-filled stores, counted as made in the stores list
var stores_labels = {}             # good -> [name label, count label, icon]
var stock_rows = []    # the stock bar's rows of boards (the second used only when one won't fit)
var stock_boards = []  # each board: [panel, its goods]
var top_bar_h = 106.0
var edge: ColorRect
var build_scroll: ScrollContainer
var build_panel: PanelContainer
var zoom_box: VBoxContainer
var zoom_label: Label

# Sound: one-shot effects from a small pool of players, plus looping music, birds and wind.
const SFX = ["click", "place", "flag", "road", "remove", "hammer", "built", "chop", "fall",
		"saw", "stone", "splash", "dig", "mine", "furnace", "anvil"]
# What a working building sounds like: [status, sound, seconds between].
const WORK_SOUNDS = {   # [status it plays in, sound, seconds between] - sparse, so a busy town doesn't clatter
	"woodcutter": ["chopping", "chop", 1.6],
	"quarry": ["working", "stone", 2.6],
	"sawmill": ["working", "saw", 5.0],
	"fisher": ["working", "splash", 6.0],
	"forester": ["planting", "dig", 4.0],
	"farm": ["working", "dig", 5.0],
	"coalmine": ["working", "mine", 3.0],
	"ironmine": ["working", "mine", 3.0],
	"smelter": ["working", "furnace", 5.0],
	"toolmaker": ["working", "anvil", 3.5],
	"butcher": ["working", "chop", 4.0],
	"granitequarry": ["working", "stone", 2.6],
	"goldmine": ["working", "mine", 3.0],
	"mint": ["working", "anvil", 4.0],
	"brewery": ["working", "splash", 6.0],
}
const WORK_SFX_GAP = 0.7     # real seconds between any two work sounds, town-wide
const WORK_SFX_DB = -10.0
# Goals, in order: [kind, what, how many, text, reward, hint]. "build" counts finished buildings of
# a type, "make" counts goods made since the start, "butcher" counts the meat butchers have
# made, "count" counts every finished building. Tools come as rewards early, while they are
# scarce: building the quarry brings two, so a player who built extras early still gets its
# worker going (and the stone goal after it). Once the toolmaker is up, rewards are iron for it.
const GOALS = [
	["build", "woodcutter", 1, "Build a woodcutter", {"log": 4}, "Put it near trees, then build a\nroad from its flag to the castle"],
	["build", "sawmill", 1, "Build a sawmill", {"plank": 4}, "Anywhere on your roads:\nit turns logs into planks"],
	["make", "plank", 15, "Make 15 planks", {"stone": 4}, "Keep the woodcutter and sawmill\nbusy; a second woodcutter helps"],
	["build", "forester", 1, "Build a forester", {"plank": 4}, "Next to the woodcutter, so it\nreplants the trees it fells"],
	["build", "farm", 1, "Build a farm", {"plank": 4}, "It needs open grass around it\nfor its fields"],
	["make", "bread", 5, "Bake 5 bread", {"stone": 6}, "A mill grinds the wheat; a well\nand a bakery make the bread"],
	["build", "quarry", 1, "Build a quarry", {"tools": 2, "bread": 2}, "Near grey boulders. Its workers\neat bread or rations"],
	["make", "stone", 10, "Cut 10 stone", {"plank": 6, "tools": 2}, "Keep bread coming to the quarry"],
	["build", "watchtower", 1, "Build a watchtower", {"plank": 4}, "Build it near your border: your\nland grows around it"],
	["wastes", "ore_coal", 1, "Reach the rocky wastes", {"stone": 4, "bread": 4}, "Keep building watchtowers out\ntowards the dry, rocky corner"],
	["build", "storehouse", 1, "Build a storehouse", {"plank": 6}, "Out near the far buildings:\ngoods walk less far"],
	["make", "coal", 10, "Mine 10 coal", {"bread": 6}, "A coal mine beside dark-veined\nboulders in the rocky wastes"],
	["make", "iron", 5, "Smelt 5 iron", {"plank": 8}, "An iron mine by rust-veined\nboulders, then a smelter"],
	["make", "tools", 5, "Make 5 tools", {"stone": 8}, "A toolmaker turns iron and\nplanks into tools"],
	["make", "rations", 5, "Smoke 5 rations", {"iron": 2}, "A fisher by a pond or a hunter\nin a forest, then a smokehouse"],
	["count", "", 20, "Have 20 buildings", {"tools": 2}, "Grow every chain: more of each\nbuilding makes more goods"],
	["make", "plank", 100, "Make 100 planks", {"stone": 10}, "Add more woodcutters, foresters\nand sawmills"],
	["make", "bread", 50, "Bake 50 bread", {"stone": 8, "iron": 2}, "More farms, and a second mill\nand bakery"],
	["make", "pig", 5, "Raise 5 pigs", {"plank": 6, "stone": 4}, "A pig farm feeds its pigs\nwheat and water"],
	["butcher", "meat", 10, "Butcher 10 meat", {"rations": 4}, "A butcher makes two meat\nfrom every pig"],
	["trade", "marketplace", 1, "Trade with a merchant", {"iron": 3}, "Build a market. When a merchant\ncalls, tap him and take a deal"],
	["make", "beer", 10, "Brew 10 beer", {"stone": 6}, "A brewery turns wheat and water\ninto beer"],
	["build", "inn", 1, "Open an inn", {"plank": 6, "bread": 4}, "Among busy buildings: fed bread\nand beer, it speeds up work nearby"],
	["highlands", "ore_gold0", 1, "Reach the highlands", {"plank": 6, "bread": 4}, "Build watchtowers out towards\nthe green hills and mountains"],
	["make", "granite", 10, "Cut 10 granite", {"bread": 6}, "A granite pit on the hills,\nbeside the speckled boulders"],
	["make", "cloth", 5, "Weave 5 cloth", {"plank": 6, "stone": 4}, "A sheep farm on open hills,\nthen a weaver for its wool"],
	["make", "goldore", 10, "Mine 10 gold ore", {"bread": 6, "rations": 2}, "A gold mine by the gold-veined\nboulders on the hills"],
	["make", "coins", 20, "Strike 20 coins", {"granite": 4, "tools": 2}, "A mint turns gold ore and\ncoal into coins"],
	["river", "clay", 1, "Reach the river", {"plank": 6, "stone": 4}, "Build watchtowers out towards\nthe river and its clay banks"],
	["make", "brick", 10, "Fire 10 bricks", {"bread": 6}, "A clay pit on the clay banks,\nthen a brick kiln with coal"],
	["build", "bridge", 1, "Build a bridge", {"stone": 6}, "Tap the river where it is\nnarrow: a road crosses on it"],
	["make", "glass", 5, "Make 5 glass", {"coins": 2, "rations": 2}, "A sand pit over the river,\nthen a glassworks with coal"],
	["build", "guildhall", 1, "Found the Guild Hall", {}, "Granite, coins, cloth, bricks\nand glass: found the guild"],
]
var goal_idx = 0
var play_time = 0.0   # real seconds played on this map (kept with the save)
var won = false       # the Guild Hall is up
var win_panel: PanelContainer
var win_text: Label
# What the King says as each goal starts, in the same order as GOALS.
const KING_GOALS = [
	"Welcome, my lord! Our people need wood. Build a woodcutter near the trees, then join its flag to the castle with a road.",
	"Logs are a fine start, but we build with planks. Put a sawmill anywhere on your roads.",
	"Now keep those saws busy: fifteen planks! A second woodcutter would help.",
	"Every tree we fell is gone for good unless we plant more. A forester beside the woodcutter, if you please.",
	"Our people grow hungry. Build a farm, with open grass all around it for its fields.",
	"Wheat is not bread! A mill grinds it to flour, and a well and a bakery make the loaves.",
	"We need stone. Build a quarry by the grey boulders, and mind: its workers eat bread.",
	"Keep bread flowing to the quarry, my lord, and the stone will come.",
	"Our land is small. A watchtower near the border will push it outwards.",
	"There is coal and iron in the rocky wastes. Build towers out towards the dry corner.",
	"The castle is a long walk from out here. A storehouse keeps goods close to where they are made and needed.",
	"Dig for coal, my lord! A coal mine beside the dark-veined boulders.",
	"Iron next: an iron mine by the rusty boulders, then a smelter to work the ore.",
	"New workers need tools. A toolmaker turns iron and planks into tools.",
	"Smoked rations keep the miners going. A fisher or a hunter, then a smokehouse.",
	"A fine realm is growing. Twenty buildings, my lord!",
	"We will need far more planks. More woodcutters, foresters and sawmills.",
	"And more bread for a growing people: more farms, mills and bakeries.",
	"The hunters can only take what the forests give. A pig farm raises pigs on wheat and water, year in, year out.",
	"Now a butcher, my lord, to turn those pigs into meat: two from every pig, and the smokehouse makes rations of it.",
	"Merchants travel the borderland. Build a market, my lord, and swap our spare goods for what we lack.",
	"The workers grumble, my lord: all bread and no beer! A brewery turns wheat and water into ale.",
	"Now give them somewhere to drink it. Build an inn among your busiest buildings: well fed and cheered, they work a quarter faster.",
	"Far off lie the highlands: green hills under snowy peaks. Build watchtowers out towards them, my lord.",
	"The hills hold granite, harder than any stone. A granite pit by the speckled boulders, and keep it fed.",
	"Sheep thrive on the hills. A sheep farm with open slopes around it, then a weaver to make cloth of the wool.",
	"There is gold in those hills! A gold mine beside the gold-veined boulders, my lord.",
	"Gold ore is no use to anyone as it is. A mint strikes it into coins, with coal for its furnace.",
	"A river curls round the far corner of our land, my lord, with clay along its banks. Build watchtowers out to it.",
	"That clay will make fine bricks. A clay pit on the banks, then a kiln to fire them, with coal from the wastes.",
	"There is sand on the far side of the river, and no way over. Build a bridge where the water is narrow, my lord.",
	"Sand and coal make glass! A sand pit on the far bank, then a glassworks to melt it down.",
	"One task remains, my lord: the Guild Hall! Granite, coins, cloth, bricks and glass, and the guild is founded for all time.",
]
# What the King says as he hands over a goal's reward, in turn.
const KING_PRAISE = [
	"Splendid work, my lord! Take this from the royal stores.",
	"Well done! The guild grows stronger. A gift for your trouble:",
	"Marvellous! The people will sing of this. Here, a reward:",
	"Excellent! I knew I chose well. Take these, with my thanks:",
	"Bravo, my lord! The treasury sends its regards:",
]
# Things the King explains the first time they happen (while the tutorial is on).
const KING_TIPS = {
	"road": "The builders can't reach it yet. Tap Road, then draw a road from its flag to the castle.",
	"carry": "See the carrier? Each road has one, taking goods from flag to flag. Long roads are slow: split them with flags.",
	"needs food": "Those workers are hungry! Bread or rations must reach them along the roads.",
	"store full": "The castle has plenty of that, so the workers rest until some is used.",
	"needs tools": "We have run out of tools, my lord! New workers wait until a toolmaker makes more. Removing a building gives its tool back.",
	"no trees": "The woodcutter has felled every tree nearby. A forester will plant more.",
	"no room": "There's no room left around that building. Give it some open ground.",
	"no pasture": "The sheep need open hillside to graze. Keep roads and buildings off the slopes round the sheep farm.",
	"share": "Two kinds of building want the same goods. Tap the castle, then Distribution, to choose who is served first.",
	"needs beer": "The inn has run dry, my lord! A brewery makes beer from wheat and water, and the inn needs bread as well.",
	"merchant": "A merchant has come to the market! Tap him or the market to see his deals: our spare goods for what we lack.",
}
var tutorial_on = true    # the King's hints and glowing buttons (kept with the settings)
var king_told = {}        # tips he has already given
var king_goal = -1        # the last goal he announced
var king_queue = []       # what he has still to say
var king_up = false
var king_wait = 1.0       # seconds before he next speaks
var king_tip_t = 0.0
var king_holder: Control
var king_pic: TextureRect
var king_board: PanelContainer
var king_say: Label
var king_skip: Button
var king_glow: Panel
var king_who: Label
var king_gifts: HBoxContainer   # a reward's goods, shown when he celebrates a goal
var king_spark: Control         # draws the burst of sparkles round his portrait
var sparks = []                 # [position, velocity, age, life] for each sparkle
var info_panel: PanelContainer   # the selected building's card
var info_pic: TextureRect
var info_title: Label
var info_state: Label
var info_bar: Panel             # building progress
var info_fill: ColorRect
var info_goods: HBoxContainer
var info_text: Label
var info_trader = false   # whether the card shows the merchant (at the market with his deals)
var info_deals: VBoxContainer   # the merchant's deals, on the market's card
var info_for = -2                # which building the card was last filled for
var info_sig = ""                # what its goods row last showed
var info_dist: Button            # opens the distribution screen (on a store's card)
# Distribution: good -> [[consumer, on], ...], first served first. Saved with the game.
var dist_order = {}
var dist_panel: PanelContainer
var dist_scroll: ScrollContainer
var dist_rows: VBoxContainer
var dist_cells = {}              # good -> [[building button, on/off button], ...] in order
var goal_panel: PanelContainer
var goal_icon: TextureRect
var goal_text: Label
var goal_count: Label
var goal_bar: ColorRect
var goal_fill: ColorRect
var goal_reward: HBoxContainer
var goal_hint: Label
var goal_folded = false   # tapping the board folds it to one line (kept with the settings)
const SETTINGS_PATH = "user://settings.cfg"
const SAVE_PATH = "user://save.dat"
const SAVE_VERSION = 1
const AUTOSAVE_EVERY = 15.0   # real seconds
var map_seed = 0
var save_timer = AUTOSAVE_EVERY
var new_map_pending = 0.0     # seconds left to tap New map again to confirm
var new_map_btn: Button
var sounds = {}
var sfx_players = []
var work_sfx_wait = 0.0   # until the next work sound may play (see WORK_SFX_GAP)
var music_player: AudioStreamPlayer
var birds_player: AudioStreamPlayer
var wind_player: AudioStreamPlayer
var sound_on = true
var music_on = true
var sound_btn: Button
var music_btn: Button
# Browsers keep a page silent until it is touched, so on the web the loops start on the first tap.
var audio_unlocked = not OS.has_feature("web")
var build_grid: GridContainer
var build_btn: Button
var build_buttons = {}
var build_tab = "all"
var tab_buttons = {}
var msg_label: Label
var style_selected: StyleBoxFlat

# Touch and mouse state for tap / pan / pinch.
var touches = {}        # touch index -> screen position
var press_pos = Vector2.ZERO
var drag_moved = false
var multi_touch = false
var pinch_dist = 0.0
var pinch_mid = Vector2.ZERO
var mouse_down = false


func _ready() -> void:
	Engine.time_scale = SPEEDS[0][0]
	if demo_next:
		demo_next = false
		demo = true
		fixed_seed = DEMO_SEED   # a fixed map, never loaded or saved
	# A saved game rebuilds the same map from its seed, then puts everything back as it was.
	# Tests (a fixed seed) never load or save.
	var saved = _read_save() if fixed_seed < 0 else null
	if fixed_seed >= 0:
		map_seed = fixed_seed
	elif saved != null:
		map_seed = saved.seed
		_set_map_size(saved.get("size", OLD_MAP_SIZE))
	else:
		randomize()
		map_seed = randi()
	seed(map_seed)
	RenderingServer.set_default_clear_color(Color("16261a"))
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art = Art.new()
	art.build()
	road_img = Image.create(GW * Art.TILE, GH * Art.TILE, false, Image.FORMAT_RGBA8)
	road_tex = ImageTexture.create_from_image(road_img)
	_load_fonts()
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	_load_settings()
	_dist_setup({})
	_build_ui()
	_setup_audio()
	_make_ponds()
	_make_wastes()
	_make_trees()
	_make_rocks()
	_make_highlands()
	_make_river()
	waste_tiles = wastes.keys()
	if saved != null:
		_apply_save(saved)
	var ground_img = art.ground(GW, GH)
	art.paint_water(ground_img, water)
	art.paint_banks(ground_img, clay, sand)
	art.paint_wastes(ground_img, wastes)
	var peaks = {}   # scree gathers round the mountains' feet
	for m in mountains:
		for dy in m.size.y:
			for dx in m.size.x:
				peaks[m.pos + Vector2i(dx, dy)] = true
	art.paint_hills(ground_img, hills, peaks)
	ground_tex = ImageTexture.create_from_image(ground_img)
	_make_ground_layer()
	if saved == null:
		var hq = _add_building("hq", HQ_POS, true)
		hq.stock = {"log": 4, "plank": 16, "stone": 7, "bread": 4, "tools": START_TOOLS}
		hq_id = hq.id
		for g in ["log", "plank", "stone"] + hq.stock.keys():   # the basics, and what the HQ starts with
			seen[g] = true
	else:
		_after_network_change()   # paints the saved roads and footpaths
	_make_fog()
	_update_territory()
	if demo:
		_build_demo()
	get_tree().root.size_changed.connect(_layout)
	_layout()
	cam.zoom = Vector2(ZOOM_START, ZOOM_START)
	cam.position = _node_pos(HQ_POS + Vector2i(0, 3))
	if saved != null:
		cam.zoom = saved.get("zoom", cam.zoom)
		cam.position = saved.get("cam", cam.position)
	_update_zoom_label()
	_clamp_cam()
	_set_mode("road")
	_toast("Welcome back!" if saved != null else "Drag to look around. Build a woodcutter!")


# ---------------------------------------------------------------- setup

# The map's size and what is tuned to it. A save from before the map grew (it has no size)
# rebuilds its 40 x 40 map exactly as it was, so everything in it is where it was left.
func _set_map_size(n: int) -> void:
	GW = n
	GH = n
	if n == OLD_MAP_SIZE:
		HQ_POS = Vector2i(20, 17)
		SEAMS = 6
		WASTE_SIZE = 22.0
		HILL_SIZE = 17.0
		MOUNTAINS_WANT = [4, 6]
		HILL_SEAMS = [["gold", 2], ["granite", 3]]
		RIVER_GAP = 13.0

func _load_fonts() -> void:
	font_regular = load("res://fonts/Silkscreen-Regular.ttf")
	font_bold = load("res://fonts/Silkscreen-Bold.ttf")
	for f in [font_regular, font_bold]:
		f.antialiasing = TextServer.FONT_ANTIALIASING_NONE
		f.hinting = TextServer.HINTING_NONE
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED


func _box(bg: Color, border: Color, width: int) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.anti_aliasing = false
	sb.content_margin_top = 6
	sb.content_margin_bottom = 4
	return sb


func _make_theme() -> Theme:
	var th = Theme.new()
	th.default_font = font_regular
	th.default_font_size = 16
	th.set_stylebox("normal", "Button", _box(UI_WOOD, UI_DARK, 2))
	th.set_stylebox("hover", "Button", _box(UI_WOOD_LIGHT, UI_DARK, 2))
	th.set_stylebox("pressed", "Button", _box(Color("4a2e1b"), UI_DARK, 2))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		th.set_color(c, "Button", UI_TEXT)
	th.set_font_size("font_size", "Button", 16)
	th.set_color("font_color", "Label", UI_TEXT)
	var tip = _box(Color(UI_DARK, 0.97), UI_WOOD_LIGHT, 2)
	tip.set_content_margin_all(8)
	th.set_stylebox("panel", "TooltipPanel", tip)
	th.set_color("font_color", "TooltipLabel", UI_TEXT)
	th.set_font_size("font_size", "TooltipLabel", 16)
	style_selected = _box(UI_WOOD_LIGHT, UI_GOLD, 3)
	return th


func _stock(parent: Control, icon: Texture2D) -> Label:
	var tr = TextureRect.new()
	tr.texture = icon
	tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tr.custom_minimum_size = Vector2(30, 31)
	parent.add_child(tr)
	var lb = Label.new()
	lb.add_theme_font_size_override("font_size", 16)
	lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(lb)
	return lb


func _build_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	var ui = Control.new()
	ui.anchor_right = 1.0
	ui.anchor_bottom = 1.0
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.theme = _make_theme()
	layer.add_child(ui)

	top_panel = ColorRect.new()
	top_panel.color = Color(0, 0, 0, 0)
	top_panel.anchor_right = 1.0
	ui.add_child(top_panel)
	var top_bg = Panel.new()   # dark planks with a wooden ledge along the foot
	top_bg.add_theme_stylebox_override("panel", _tex_box("ui_topbar", 15, 0))
	top_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_panel.add_child(top_bg)
	edge = ColorRect.new()
	edge.color = Color(0, 0, 0, 0)
	edge.anchor_right = 1.0
	top_panel.add_child(edge)
	for i in 2:   # two rows, centred across the bar; the second only when one won't fit
		var row = HBoxContainer.new()
		row.anchor_right = 1.0
		row.offset_left = 8
		row.offset_right = -8
		row.offset_top = 4
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 4)
		top_panel.add_child(row)
		stock_rows.append(row)
	# The goods in boards (building materials, food, the metal chain, the highlands), each
	# shown once the stores have held it (see _arrange_stock).
	var group: HBoxContainer = null
	for g in GOODS:
		if g in BAR_GROUPS or group == null:
			var board = PanelContainer.new()
			var look = _tex_box("ui_tab", 10, 0)
			look.content_margin_left = 6
			look.content_margin_right = 6
			look.content_margin_top = 6
			look.content_margin_bottom = 4
			board.add_theme_stylebox_override("panel", look)
			board.mouse_filter = Control.MOUSE_FILTER_IGNORE
			stock_rows[0].add_child(board)
			group = HBoxContainer.new()
			group.add_theme_constant_override("separation", 0)
			board.add_child(group)
			stock_boards.append([board, []])
		var cell = VBoxContainer.new()
		cell.add_theme_constant_override("separation", 0)
		group.add_child(cell)
		stock_cells[g] = cell
		stock_boards[-1][1].append(g)
		stock_labels[g] = _stock(cell, art.scaled(g, 3))
		_shadowed(stock_labels[g])
	var catcher = Button.new()   # tapping the stock bar opens the stores list
	catcher.flat = true
	catcher.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]:
		catcher.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catcher.pressed.connect(_toggle_stores)
	top_panel.add_child(catcher)
	stores_catcher = catcher
	_build_goal_panel(ui)
	msg_label = Label.new()
	msg_label.position = Vector2(14, top_bar_h - 39)
	msg_label.add_theme_font_size_override("font_size", 16)
	msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	msg_label.clip_text = true
	msg_label.add_theme_color_override("font_color", UI_GOLD)
	top_panel.add_child(msg_label)
	_build_zoom_controls(ui)
	_build_king(ui)
	_build_info(ui)

	var bar_bg = Panel.new()   # the same wooden frame as the build menu
	bar_bg.add_theme_stylebox_override("panel", _tex_box("ui_panel", 15, 0))
	bar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_bg.anchor_right = 1.0
	bar_bg.anchor_top = 1.0
	bar_bg.anchor_bottom = 1.0
	bar_bg.offset_top = -BOTTOM_BAR
	ui.add_child(bar_bg)

	bottom_bar = HBoxContainer.new()
	ui.add_child(bottom_bar)
	# Pin the bar to the bottom edge (a preset here would use a zero height and push it off-screen).
	bottom_bar.anchor_left = 0.0
	bottom_bar.anchor_right = 1.0
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_top = -BOTTOM_BAR + 16
	bottom_bar.offset_bottom = -14.0
	bottom_bar.offset_left = 2.0
	bottom_bar.offset_right = -2.0
	bottom_bar.add_theme_constant_override("separation", 6)
	var defs = [
		["road", "Road", art.scaled("road_icon", 2)],
		["flag", "Flag", art.scaled("flag_icon", 2)],
		["build", "Build", art.scaled("build_icon", 2)],
		["remove", "Remove", art.scaled("remove_icon", 2)],
		["speed", "x1", art.scaled("speed1", 2)],
	]
	for d in defs:
		var btn = _bar_button(d[1], d[2])
		btn.pressed.connect(_on_btn.bind(d[0]))
		bottom_bar.add_child(btn)
		match d[0]:
			"speed":
				speed_btn = btn
			"build":
				build_btn = btn
			_:
				buttons[d[0]] = btn

	# The build menu: a framed panel of building cards above the bar, under a name plate,
	# with tabs to show one kind of building at a time.
	build_panel = PanelContainer.new()
	build_panel.add_theme_stylebox_override("panel", _tex_box("ui_panel", 15, 16))
	build_panel.anchor_right = 1.0
	build_panel.anchor_top = 1.0
	build_panel.anchor_bottom = 1.0
	build_panel.offset_top = -BOTTOM_BAR - 440
	build_panel.offset_bottom = -BOTTOM_BAR
	build_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN   # extra height goes up, not over the bar
	build_panel.visible = false
	ui.add_child(build_panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	build_panel.add_child(col)
	var head = Control.new()   # room for the name plate, which sits over the top of the frame
	head.custom_minimum_size = Vector2(0, 8)
	col.add_child(head)
	var plate = PanelContainer.new()
	var plate_box = _tex_box("ui_plaque", 8, 0)
	plate_box.content_margin_left = 28
	plate_box.content_margin_right = 28
	plate_box.content_margin_top = 10
	plate_box.content_margin_bottom = 6
	plate.add_theme_stylebox_override("panel", plate_box)
	plate.anchor_left = 0.5
	plate.anchor_right = 0.5
	plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plate.offset_top = -40
	var title = _small_label("Construction", 16, UI_GOLD)
	title.add_theme_font_override("font", font_bold)
	_shadowed(title)
	plate.add_child(title)
	head.add_child(plate)
	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	col.add_child(tabs)
	for d in BUILD_TABS:
		var tb = _icon_button("", null)
		tb.custom_minimum_size = Vector2(0, 40)
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var inner = HBoxContainer.new()   # the icon beside the name, centred together
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 8)
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tb.add_child(inner)
		if d[2] != "":
			var ic = TextureRect.new()
			ic.texture = art.scaled(d[2], 2)
			ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			ic.custom_minimum_size = Vector2(18, 0)
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner.add_child(ic)
			tb.set_meta("icon", ic)
			tb.set_meta("icon_small", ic.texture)
			tb.set_meta("icon_big", art.scaled(d[2], 3))
		var tl = _small_label(d[1], 16, UI_TEXT)
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shadowed(tl)
		inner.add_child(tl)
		tb.set_meta("label", tl)
		tb.size_flags_stretch_ratio = 0.6 if d[0] == "all" else 1.0
		tb.tooltip_text = d[1]
		tb.set_meta("name", d[1])
		tb.pressed.connect(_choose_tab.bind(d[0]))
		tabs.add_child(tb)
		tab_buttons[d[0]] = tb
	# It scrolls when there are more rows than fit (a phone held sideways).
	build_scroll = ScrollContainer.new()
	build_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	build_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # drag or wheel; no bar
	col.add_child(build_scroll)
	var grid = GridContainer.new()
	build_grid = grid
	grid.columns = 4
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	build_scroll.add_child(grid)
	var pic_h = 0
	for t in BUILDING_TYPES:
		pic_h = mini(maxi(pic_h, art.imgs[t].get_height() * 2), 66)   # the tall mill is shrunk to fit
	for t in BUILDING_TYPES:
		var btn = _build_button(t, pic_h)
		btn.pressed.connect(_choose_building.bind(t))
		grid.add_child(btn)
		build_buttons[t] = btn
	_choose_tab(build_tab)
	_build_dist(ui)
	_build_stores(ui)
	_build_win(ui)


# A button for the bar along the bottom: a wooden board with its picture and its name
# underneath; gold-rimmed while it is the chosen tool.
func _bar_button(text: String, icon: Texture2D) -> Button:
	var btn = _icon_button("", null)
	var looks = {"normal": _tex_box("ui_tab", 10, 0), "hover": _tex_box("ui_btn_hover", 10, 0),
			"pressed": _tex_box("ui_card_down", 10, 0), "chosen": _tex_box("ui_tab_on", 10, 0)}
	btn.set_meta("looks", looks)
	for st in ["normal", "hover", "pressed"]:
		btn.add_theme_stylebox_override(st, looks[st])
	var box = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 6
	box.offset_bottom = -6
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(box)
	var pic = TextureRect.new()
	pic.texture = icon
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.custom_minimum_size = Vector2(40, 40)
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(pic)
	var name_l = _small_label(text, 16, UI_TEXT)
	_shadowed(name_l)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(name_l)
	btn.set_meta("pic", pic)
	btn.set_meta("label", name_l)
	return btn


# Changes a bar button's picture and name.
func _bar_look(btn: Button, icon: Texture2D, text: String) -> void:
	btn.get_meta("pic").texture = icon
	btn.get_meta("label").text = text


# The King in his round frame, with what he says on a nailed board beside him. He pops up
# over the map at the bottom left; a tap finishes his sentence, a second sends him away.
func _build_king(ui: Control) -> void:
	king_holder = Control.new()
	king_holder.anchor_top = 1.0
	king_holder.anchor_bottom = 1.0
	king_holder.offset_left = 6
	king_holder.offset_right = 466
	king_holder.offset_bottom = -BOTTOM_BAR - 6
	king_holder.offset_top = -BOTTOM_BAR - 6 - 140
	king_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	king_holder.visible = false
	ui.add_child(king_holder)
	king_board = PanelContainer.new()
	var look = _tex_box("ui_card", 10, 0)
	look.content_margin_left = 66     # room for the portrait over its left end
	look.content_margin_right = 18
	look.content_margin_top = 12
	look.content_margin_bottom = 12
	king_board.add_theme_stylebox_override("panel", look)
	king_board.anchor_top = 1.0      # grows upwards from the foot of the holder
	king_board.anchor_bottom = 1.0
	king_board.grow_vertical = Control.GROW_DIRECTION_BEGIN
	king_board.offset_left = 96
	king_board.offset_bottom = 0
	king_board.gui_input.connect(_king_input)
	king_holder.add_child(king_board)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	king_board.add_child(col)
	king_who = _small_label("The King", 16, UI_GOLD)
	king_who.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	king_who.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadowed(king_who)
	col.add_child(king_who)
	king_say = _small_label("", 16, UI_TEXT)
	king_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	king_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	king_say.custom_minimum_size = Vector2(270, 0)
	king_say.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING   # full size while typing
	king_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadowed(king_say)
	col.add_child(king_say)
	king_gifts = HBoxContainer.new()
	king_gifts.add_theme_constant_override("separation", 10)
	king_gifts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(king_gifts)
	var foot = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 24)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(foot)
	king_skip = Button.new()
	king_skip.text = "Skip tutorial"
	king_skip.flat = true
	king_skip.focus_mode = Control.FOCUS_NONE
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		king_skip.add_theme_color_override(c, UI_GOLD if c == "font_hover_color" else Color("cdb994"))
	for st in ["normal", "hover", "pressed"]:
		king_skip.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	king_skip.pressed.connect(_skip_tutorial)
	foot.add_child(king_skip)
	var ok = _small_label("Tap to carry on", 16, Color("cdb994"))
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ok.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot.add_child(ok)
	king_pic = TextureRect.new()   # over the board's left end
	king_pic.texture = art.scaled("king", 3)
	king_pic.anchor_top = 1.0
	king_pic.anchor_bottom = 1.0
	king_pic.offset_top = -156 - 6
	king_pic.offset_bottom = -6
	king_pic.offset_right = 156
	king_pic.pivot_offset = Vector2(78, 78)
	king_pic.gui_input.connect(_king_input)
	king_holder.add_child(king_pic)
	king_spark = Control.new()   # over everything in the holder, so sparkles fly across the frame
	king_spark.anchor_right = 1.0
	king_spark.anchor_bottom = 1.0
	king_spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	king_spark.draw.connect(_draw_sparks)
	king_holder.add_child(king_spark)
	# A pulsing gold ring round whatever the player should tap next.
	king_glow = Panel.new()
	var ring = StyleBoxFlat.new()
	ring.bg_color = Color(UI_GOLD, 0.12)
	ring.border_color = UI_GOLD
	ring.set_border_width_all(4)
	ring.set_corner_radius_all(4)
	ring.anti_aliasing = false
	king_glow.add_theme_stylebox_override("panel", ring)
	king_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	king_glow.visible = false
	ui.add_child(king_glow)


# The card for a tapped building: its picture, name and state, the goods it uses and makes
# (or, while it is being built, the materials still to come), and a line on what it does.
func _build_info(ui: Control) -> void:
	info_panel = PanelContainer.new()
	var look = _tex_box("ui_card", 10, 0)
	look.content_margin_left = 16
	look.content_margin_right = 14
	look.content_margin_top = 12
	look.content_margin_bottom = 12
	info_panel.add_theme_stylebox_override("panel", look)
	info_panel.anchor_top = 1.0
	info_panel.anchor_bottom = 1.0
	info_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info_panel.offset_left = 8
	info_panel.offset_bottom = -BOTTOM_BAR - 6
	info_panel.visible = false
	ui.add_child(info_panel)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	info_panel.add_child(row)
	info_pic = TextureRect.new()
	info_pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	info_pic.custom_minimum_size = Vector2(84, 84)
	info_pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(info_pic)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var top = HBoxContainer.new()
	col.add_child(top)
	info_title = _small_label("", 20, UI_GOLD)
	info_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shadowed(info_title)
	top.add_child(info_title)
	var shut = Button.new()
	shut.icon = art.scaled("remove_icon", 1)
	shut.flat = true
	shut.focus_mode = Control.FOCUS_NONE
	shut.custom_minimum_size = Vector2(32, 32)
	shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in ["normal", "hover", "pressed"]:
		shut.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	shut.pressed.connect(func(): sel_building = -1)
	top.add_child(shut)
	info_state = _small_label("", 16, UI_TEXT)
	info_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_shadowed(info_state)
	col.add_child(info_state)
	info_bar = Panel.new()   # a groove like the goal bar's, filling as it is built
	var groove = StyleBoxFlat.new()
	groove.bg_color = Color("2a1a10")
	groove.border_color = Color("8a6040")
	groove.border_width_bottom = 1
	info_bar.add_theme_stylebox_override("panel", groove)
	info_bar.custom_minimum_size = Vector2(0, 8)
	col.add_child(info_bar)
	info_fill = ColorRect.new()
	info_fill.color = UI_GOLD
	info_fill.position = Vector2(1, 1)
	info_bar.add_child(info_fill)
	info_goods = HBoxContainer.new()
	info_goods.add_theme_constant_override("separation", 6)
	col.add_child(info_goods)
	info_deals = VBoxContainer.new()
	info_deals.add_theme_constant_override("separation", 4)
	col.add_child(info_deals)
	info_text = _small_label("", 16, Color("cdb994"))
	info_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shadowed(info_text)
	col.add_child(info_text)
	# On a store's card: the way to the distribution screen.
	info_dist = _wood_button("Distribution", "dist_icon")
	info_dist.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info_dist.custom_minimum_size.y = 44
	info_dist.pressed.connect(_open_dist)
	col.add_child(info_dist)


# The distribution screen: a framed panel like the build menu, one board per good that
# several kinds of building want, with those buildings in the order they are served.
func _build_dist(ui: Control) -> void:
	dist_panel = PanelContainer.new()
	dist_panel.add_theme_stylebox_override("panel", _tex_box("ui_panel", 15, 16))
	dist_panel.anchor_left = 0.5
	dist_panel.anchor_right = 0.5
	dist_panel.anchor_top = 1.0
	dist_panel.anchor_bottom = 1.0
	dist_panel.offset_bottom = -BOTTOM_BAR
	dist_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dist_panel.visible = false
	ui.add_child(dist_panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	dist_panel.add_child(col)
	var head = Control.new()   # room for the name plate, which sits over the top of the frame
	head.custom_minimum_size = Vector2(0, 8)
	col.add_child(head)
	var plate = PanelContainer.new()
	var plate_box = _tex_box("ui_plaque", 8, 0)
	plate_box.content_margin_left = 28
	plate_box.content_margin_right = 28
	plate_box.content_margin_top = 10
	plate_box.content_margin_bottom = 6
	plate.add_theme_stylebox_override("panel", plate_box)
	plate.anchor_left = 0.5
	plate.anchor_right = 0.5
	plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plate.offset_top = -40
	var title = _small_label("Distribution", 16, UI_GOLD)
	title.add_theme_font_override("font", font_bold)
	_shadowed(title)
	plate.add_child(title)
	head.add_child(plate)
	var shut = Button.new()
	shut.icon = art.scaled("remove_icon", 1)
	shut.flat = true
	shut.focus_mode = Control.FOCUS_NONE
	shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in ["normal", "hover", "pressed"]:
		shut.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	shut.anchor_left = 1.0
	shut.anchor_right = 1.0
	shut.offset_left = -36
	shut.offset_top = -12
	shut.offset_bottom = 24
	shut.pressed.connect(func(): _sfx("click"); dist_panel.visible = false)
	head.add_child(shut)
	var hint = _small_label("Number 1 gets the goods first.\nTap a building to move it up.", 16, Color("cdb994"))
	_shadowed(hint)
	col.add_child(hint)
	dist_scroll = ScrollContainer.new()
	dist_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dist_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER   # drag or wheel; no bar
	dist_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(dist_scroll)
	dist_rows = VBoxContainer.new()
	dist_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dist_rows.add_theme_constant_override("separation", 6)
	dist_scroll.add_child(dist_rows)


# The stores list: every good in its board, with how many the stores hold and how many have
# been made since the start; goods not found yet are shown as dark shapes. It opens and shuts
# with a tap on the stock bar, and sits just under it.
func _build_stores(ui: Control) -> void:
	stores_panel = PanelContainer.new()
	stores_panel.add_theme_stylebox_override("panel", _tex_box("ui_panel", 15, 16))
	stores_panel.anchor_left = 0.5
	stores_panel.anchor_right = 0.5
	stores_panel.visible = false
	ui.add_child(stores_panel)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	stores_panel.add_child(col)
	var top = HBoxContainer.new()
	col.add_child(top)
	var title = _small_label("Stores", 20, UI_GOLD)
	title.add_theme_font_override("font", font_bold)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shadowed(title)
	top.add_child(title)
	var shut = Button.new()
	shut.icon = art.scaled("remove_icon", 1)
	shut.flat = true
	shut.focus_mode = Control.FOCUS_NONE
	shut.custom_minimum_size = Vector2(32, 32)
	shut.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for st in ["normal", "hover", "pressed"]:
		shut.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	shut.pressed.connect(func(): _sfx("click"); stores_panel.visible = false)
	top.add_child(shut)
	stores_scroll = ScrollContainer.new()
	stores_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stores_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	stores_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(stores_scroll)
	var rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	stores_scroll.add_child(rows)
	var grid: GridContainer = null
	for g in GOODS:
		if g in BAR_GROUPS:
			var board = PanelContainer.new()
			var look = _tex_box("ui_tab", 10, 0)
			look.content_margin_left = 10
			look.content_margin_right = 10
			look.content_margin_top = 8
			look.content_margin_bottom = 8
			board.add_theme_stylebox_override("panel", look)
			rows.add_child(board)
			var inner = VBoxContainer.new()
			inner.add_theme_constant_override("separation", 6)
			board.add_child(inner)
			var head = _small_label(BAR_GROUP_NAMES[BAR_GROUPS.find(g)], 16, UI_GOLD)
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			_shadowed(head)
			inner.add_child(head)
			grid = GridContainer.new()
			grid.columns = 2
			grid.add_theme_constant_override("h_separation", 10)
			grid.add_theme_constant_override("v_separation", 6)
			inner.add_child(grid)
		var cell = HBoxContainer.new()
		cell.add_theme_constant_override("separation", 8)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)
		var ic = TextureRect.new()
		ic.texture = art.scaled(g, 3)   # as big as on the stock bar
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.custom_minimum_size = Vector2(40, 36)
		cell.add_child(ic)
		var words = VBoxContainer.new()
		words.add_theme_constant_override("separation", 0)
		cell.add_child(words)
		var name_l = _small_label(GOOD_NAMES[g], 16, UI_TEXT)
		name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_shadowed(name_l)
		words.add_child(name_l)
		var count = _small_label("", 14, Color("cdb994"))
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_shadowed(count)
		words.add_child(count)
		stores_labels[g] = [name_l, count, ic]


func _toggle_stores() -> void:
	_sfx("click")
	if stores_panel.visible:
		stores_panel.visible = false
		return
	sel_building = -1
	build_panel.visible = false
	dist_panel.visible = false
	_king_hide()
	stores_panel.visible = true
	_stores_fit()
	stores_scroll.scroll_vertical = 0
	_update_hud()


# Just under the stock bar, as wide as fits, and no taller than the room above the bottom bar.
func _stores_fit() -> void:
	var vs = _view_size()
	var w = minf(vs.x - 16.0, 520.0)
	stores_panel.offset_left = -w / 2.0
	stores_panel.offset_right = w / 2.0
	stores_panel.offset_top = top_bar_h + 4.0
	var rows_h = stores_scroll.get_child(0).get_combined_minimum_size().y
	stores_panel.offset_bottom = stores_panel.offset_top + minf(rows_h + 32.0 + 8.0 + 34.0, vs.y - top_bar_h - BOTTOM_BAR - 12.0)


func _open_dist() -> void:
	sel_building = -1
	build_panel.visible = false
	_king_hide()
	dist_panel.visible = true
	stores_panel.visible = false
	_dist_refresh()
	dist_scroll.scroll_vertical = 0


# Fills the distribution screen from the current settings.
func _dist_refresh() -> void:
	if dist_rows == null:
		return
	for c in dist_rows.get_children():
		dist_rows.remove_child(c)
		c.queue_free()
	dist_cells = {}
	var panel_w = minf(_view_size().x, 620.0)
	var most = 3
	for g in dist_order:
		most = maxi(most, dist_order[g].size())
	# Every building one width, so the boards line up whether they hold two or three.
	var cell_w = floorf((panel_w - 32.0 - 20.0 - 84.0 - 8.0 - 6.0 * (most - 1)) / most)
	for g in dist_order:
		var row = PanelContainer.new()
		var look = _tex_box("ui_card", 10, 0)
		look.content_margin_left = 10
		look.content_margin_right = 10
		look.content_margin_top = 8
		look.content_margin_bottom = 8
		row.add_theme_stylebox_override("panel", look)
		dist_rows.add_child(row)
		var hb = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		row.add_child(hb)
		var good = VBoxContainer.new()   # the good: its icon over its name
		good.custom_minimum_size = Vector2(84, 0)
		good.alignment = BoxContainer.ALIGNMENT_CENTER
		good.add_theme_constant_override("separation", 6)
		hb.add_child(good)
		var ic = TextureRect.new()
		ic.texture = art.scaled(g, 4 if art.tex[g].get_width() <= 10 else 3)
		ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		ic.custom_minimum_size = Vector2(0, 40)
		good.add_child(ic)
		var gl = _small_label(g.capitalize(), 16, UI_GOLD)
		gl.clip_text = true
		gl.custom_minimum_size = Vector2(84, 0)
		_shadowed(gl)
		good.add_child(gl)
		var cells = HBoxContainer.new()
		cells.add_theme_constant_override("separation", 6)
		hb.add_child(cells)
		dist_cells[g] = []
		var order: Array = dist_order[g]
		for i in order.size():
			var key: String = order[i][0]
			var on: bool = order[i][1]
			var cell = VBoxContainer.new()
			cell.add_theme_constant_override("separation", 4)
			cell.custom_minimum_size = Vector2(cell_w, 0)
			cells.add_child(cell)
			var main = _dist_board(92)
			main.tooltip_text = "%s: tap to serve sooner" % _dist_name(key)
			main.pressed.connect(_dist_raise.bind(g, key))
			cell.add_child(main)
			var box = VBoxContainer.new()
			box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			box.offset_top = 6
			box.offset_bottom = -6
			box.add_theme_constant_override("separation", 0)
			box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			main.add_child(box)
			var pic = TextureRect.new()
			var pic_name = "scaffold" if key == "build" else PICS.get(key, key)
			pic.texture = art.scaled(pic_name, 2 if art.imgs[pic_name].get_height() <= 34 else 1)
			pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			pic.custom_minimum_size = Vector2(0, 62)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			box.add_child(pic)
			var nl = _small_label(_dist_name(key), 16, UI_TEXT if on else Color("9a8a70"))
			nl.clip_text = true
			nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_shadowed(nl)
			box.add_child(nl)
			# Its place in the queue in the top left corner, or a red cross when it is off.
			if on:
				var rank = _small_label(str(i + 1), 16, UI_GOLD)
				rank.add_theme_font_override("font", font_bold)
				_shadowed(rank)
				rank.position = Vector2(9, 6)
				rank.mouse_filter = Control.MOUSE_FILTER_IGNORE
				main.add_child(rank)
			else:
				pic.modulate = Color(0.55, 0.55, 0.55, 0.75)
				var cross = TextureRect.new()
				cross.texture = art.scaled("remove_icon", 1)
				cross.position = Vector2(8, 8)
				cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
				main.add_child(cross)
			var tog = _dist_board(34)
			tog.tooltip_text = "Send %s here or not" % g
			tog.pressed.connect(_dist_toggle.bind(g, key))
			cell.add_child(tog)
			var tl = _small_label("On" if on else "Off", 16, Color("b8e08a") if on else Color("ff9a7a"))
			tl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			tl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_shadowed(tl)
			tog.add_child(tl)
			dist_cells[g].append([main, tog])
	_dist_fit()


# A wooden board to press, `h` tall, for the distribution screen.
func _dist_board(h: int) -> Button:
	var btn = _icon_button("", null)
	btn.add_theme_stylebox_override("normal", _tex_box("ui_tab", 10, 0))
	btn.add_theme_stylebox_override("hover", _tex_box("ui_btn_hover", 10, 0))
	btn.add_theme_stylebox_override("pressed", _tex_box("ui_card_down", 10, 0))
	btn.custom_minimum_size = Vector2(0, h)
	btn.size_flags_vertical = Control.SIZE_FILL
	return btn


# Sizes the distribution screen to its boards, no taller than the room between the bars.
func _dist_fit() -> void:
	var vs = _view_size()
	var panel_w = minf(vs.x, 620.0)
	dist_panel.offset_left = -panel_w / 2.0
	dist_panel.offset_right = panel_w / 2.0
	var rows_h = dist_rows.get_combined_minimum_size().y
	var want = 32.0 + 8.0 + 8.0 + 40.0 + 8.0 + rows_h
	dist_panel.offset_top = -BOTTOM_BAR - minf(want, vs.y - top_bar_h - BOTTOM_BAR - 16.0)


# A small wooden board button with an icon beside its name.
func _wood_button(text: String, icon: String) -> Button:
	var btn = _icon_button("", null)
	var looks = {"normal": _tex_box("ui_tab", 10, 0), "hover": _tex_box("ui_btn_hover", 10, 0),
			"pressed": _tex_box("ui_card_down", 10, 0)}
	for st in looks:
		btn.add_theme_stylebox_override(st, looks[st])
	var inner = HBoxContainer.new()
	inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 12
	inner.offset_right = -14
	inner.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_theme_constant_override("separation", 8)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(inner)
	var ic = TextureRect.new()
	ic.texture = art.scaled(icon, 2)
	ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(ic)
	var tl = _small_label(text, 16, UI_TEXT)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shadowed(tl)
	inner.add_child(tl)
	# Wide enough for the icon and name: a Button doesn't size itself to its children.
	btn.custom_minimum_size.x = 12 + ic.texture.get_width() + 8 + font_regular.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 14
	return btn


# One good on the card: its icon, with "have/want" under it when there's a count to show.
func _info_good(g: String, count: String) -> void:
	var cell = VBoxContainer.new()
	cell.add_theme_constant_override("separation", 0)
	info_goods.add_child(cell)
	var tr = TextureRect.new()
	tr.texture = art.scaled(g, 3 if art.tex[g].get_width() <= 12 else 2)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tr.custom_minimum_size = Vector2(44, 32)
	cell.add_child(tr)
	if count != "":
		var lb = _small_label(count, 16, UI_TEXT)
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_shadowed(lb)
		cell.add_child(lb)


func _info_arrow() -> void:
	var a = _small_label(">", 20, Color("cdb994"))
	a.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	a.custom_minimum_size = Vector2(0, 32)
	a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info_goods.add_child(a)


func _update_info() -> void:
	if info_panel == null:
		return
	var b = buildings.get(sel_building)
	info_panel.visible = b != null and not build_panel.visible and not dist_panel.visible and not stores_panel.visible
	if b == null:
		info_for = -2
		info_sig = ""
		return
	var vs = _view_size()
	info_panel.offset_right = minf(vs.x - 8.0, 460.0)
	var with_merchant = b.type == "marketplace" and merchant.state == "here" and merchant.market == b.id \
			and not merchant.offers.is_empty()   # his card, with his deals, instead of the market's
	info_title.text = "Headquarters" if b.hq else ("Merchant" if with_merchant else TITLES[b.type])
	# The state line, in gold while all is well and a warm red when something is wrong.
	var state = "Working"
	var bad = false
	if not b.built:
		state = "Being built" if b.constructing else "Waiting for materials"
	elif _is_store(b):
		var n = 0
		for g in b.stock:
			n += b.stock[g]
		state = "Storing %d goods" % n
	elif b.type == "marketplace":
		state = _market_state(b)
	elif b.status in STATUS_SHOWN:
		state = b.status.capitalize()
		bad = true
	elif b.type == "inn":
		state = "Cheering %d buildings" % _inn_reach(b).size()
	elif b.type == "guildhall":
		state = "The guild is founded"
	if state == "Working" and _cheered(b):
		state = "Working %d%% faster" % roundi((CHEER_RATE - 1.0) * 100.0)
	info_state.text = state
	info_state.add_theme_color_override("font_color", Color("ff9a7a") if bad else Color("b8e08a"))
	info_bar.visible = not b.built
	info_dist.visible = _is_store(b)
	if not b.built:
		var need = 0
		var got = 0
		for g in COSTS[b.type]:
			need += COSTS[b.type][g]
			got += mini(b.have.get(g, 0), COSTS[b.type][g])
		var done = (float(got) + (b.timer / BUILD_TIME if b.constructing else 0.0)) / float(need + 1)
		info_fill.size = Vector2(maxf(0.0, (info_bar.size.x - 2.0) * clampf(done, 0.0, 1.0)), info_bar.size.y - 2.0)
	# The merchant's deals on the market's card, with whether the stores can pay for each.
	var deals = []
	if b.type == "marketplace" and merchant.state == "here" and merchant.market == b.id:
		deals = merchant.offers
	var can_pay = deals.map(func(d): return _store_total(d.pay) >= d.n)
	# Rebuild the goods row only when what it shows has changed.
	var sig = "%d %s %s %s %s %s" % [b.id, b.built, b.have, b.stock, deals, can_pay]
	if sig == info_sig:
		return
	info_sig = sig
	for c in info_goods.get_children():
		info_goods.remove_child(c)
		c.queue_free()
	for c in info_deals.get_children():
		info_deals.remove_child(c)
		c.queue_free()
	for i in deals.size():
		_deal_row(i, deals[i], can_pay[i])
	info_deals.visible = not deals.is_empty()
	if not b.built:
		for g in COSTS[b.type]:
			_info_good(g, "%d/%d" % [mini(b.have.get(g, 0), COSTS[b.type][g]), COSTS[b.type][g]])
	elif b.type in RECIPES:
		var r = RECIPES[b.type]
		for g in r.get("any", []):
			_info_good(g, str(b.stock.get(g, 0)))
		for g in r["in"]:
			_info_good(g, "%d/%d" % [b.stock.get(g, 0), INPUT_KEEP])
		_info_arrow()
		_info_good(r.out, "x%d" % r.n if r.has("n") else "")
	elif b.type == "inn":   # what it has in, and the cheer it gives
		for g in INN_SERVES:
			_info_good(g, "%d/%d" % [b.stock.get(g, 0), INN_KEEP])
		_info_arrow()
		_info_good("cheer_note", "+%d%%" % roundi((CHEER_RATE - 1.0) * 100.0))
	elif b.type == "marketplace" or b.type == "guildhall":
		pass   # the deals, when a merchant is here; the hall just stands
	elif _is_store(b):   # the goods it holds most of
		var held = b.stock.keys().filter(func(g): return b.stock[g] > 0)
		held.sort_custom(func(x, y): return b.stock[x] > b.stock[y])
		for g in held.slice(0, 5):
			_info_good(g, str(b.stock[g]))
	else:
		for g in CHAINS[b.type][0]:
			_info_good(g, "")
		if not CHAINS[b.type][0].is_empty():
			_info_arrow()
		for g in CHAINS[b.type][1]:
			_info_good(g, "")
	info_goods.visible = info_goods.get_child_count() > 0
	var trader = b.type == "marketplace" and not deals.is_empty()   # he is here with his deals
	if info_for != sel_building or trader != info_trader:
		info_for = sel_building
		info_trader = trader
		var pic = "trader" if trader else PICS.get(b.type, b.type)
		var big = maxf(art.tex[pic].get_width(), art.tex[pic].get_height())
		info_pic.texture = art.scaled(pic, 2 if trader else maxi(1, int(84.0 / big)))   # as large as fits its square
		var what: String = "holds the guild's goods and sends them out along the roads" if b.hq \
				else AREA_TEXT.get(b.type, BLURBS[b.type])
		if b.type == "guildhall" and b.has("founded"):
			what = "the seat of the Borderland Guild, founded after %s of play" % _play_text(b.get("founded", play_time))
		info_text.text = what.left(1).to_upper() + what.substr(1) + "."
	if b.type == "marketplace":
		info_text.text = "\"Goods from far and wide! Pick one deal: you pay from your stores, then I'm on my way.\"" if trader \
				else BLURBS[b.type].left(1).to_upper() + BLURBS[b.type].substr(1) + "."



# Queues something for the King to say.
func _king_tell(text: String, skippable := false, gifts := {}) -> void:
	if demo or fixed_seed >= 0:   # not in the demo town or the tests
		return
	king_queue.append([text, skippable, gifts])


func _king_show(text: String, skippable: bool, gifts := {}) -> void:
	king_up = true
	king_holder.visible = true
	var party = not gifts.is_empty()   # a goal done: he celebrates and hands over the reward
	king_who.text = "Goal complete!" if party else "The King"
	for c in king_gifts.get_children():
		king_gifts.remove_child(c)
		c.queue_free()
	king_gifts.visible = party
	for g in gifts:
		var cell = HBoxContainer.new()
		cell.add_theme_constant_override("separation", 2)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon = TextureRect.new()
		icon.texture = art.scaled(g, 4 if art.tex[g].get_width() <= 8 else 3)   # logs and planks are slim
		icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		icon.custom_minimum_size = Vector2(32, 32)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cell.add_child(icon)
		var n = _small_label("+%d" % gifts[g], 16, UI_GOLD)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shadowed(n)
		cell.add_child(n)
		cell.modulate.a = 0.0
		king_gifts.add_child(cell)
	king_say.text = text
	king_say.visible_ratio = 0.0
	king_skip.visible = skippable and tutorial_on
	# The portrait pops up, the board slides out from behind it, then he speaks.
	king_pic.scale = Vector2.ZERO
	king_board.modulate.a = 0.0
	king_board.offset_left = 40
	var tw = _king_tween()
	tw.tween_property(king_pic, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(king_board, "modulate:a", 1.0, 0.25).set_delay(0.15)
	tw.parallel().tween_property(king_board, "offset_left", 96.0, 0.3).set_delay(0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(king_say, "visible_ratio", 1.0, text.length() * 0.025)
	for cell in king_gifts.get_children():   # then the gifts appear one by one
		tw.tween_property(cell, "modulate:a", 1.0, 0.18)
	if party:
		_king_burst()
	_sfx("click")


# Gold and white sparkles bursting out from behind his portrait.
func _king_burst() -> void:
	sparks.clear()
	var c = Vector2(78, king_holder.size.y - 6 - 78)
	for i in 28:
		var a = TAU * i / 28.0 + randf_range(-0.1, 0.1)
		var v = Vector2(cos(a), sin(a)) * randf_range(110.0, 230.0)
		sparks.append([c + v.normalized() * 50.0, v, -randf_range(0.0, 0.25), randf_range(0.7, 1.1)])


func _update_sparks(dt: float) -> void:
	if sparks.is_empty():
		return
	for sp in sparks:
		sp[2] += dt
		if sp[2] > 0.0:
			sp[0] += sp[1] * dt
			sp[1] *= 0.93          # slowing as they spread
			sp[1].y += 60.0 * dt   # and sinking a little
	sparks = sparks.filter(func(sp): return sp[2] < sp[3])
	king_spark.queue_redraw()


func _draw_sparks() -> void:
	for sp in sparks:
		if sp[2] < 0.0:
			continue
		var t = sp[2] / sp[3]
		var big = 3.0 if t < 0.5 else 2.0 if t < 0.8 else 1.0   # each star shrinks as it fades
		var p = (sp[0] / 3.0).round() * 3.0
		var col = Color.WHITE if int(sp[3] * 100.0) % 3 == 0 else UI_GOLD
		col.a = 1.0 - t * t
		king_spark.draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), col)   # a little four-point star
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			for k in int(big):
				king_spark.draw_rect(Rect2(p + d * 3.0 * (k + 1) - Vector2(1.5, 1.5) + d * 1.5, Vector2(3, 3)), col)


# A tween that runs in real time, whatever speed the game is set to.
func _king_tween() -> Tween:
	return create_tween().set_speed_scale(1.0 / maxf(Engine.time_scale, 0.01))


func _king_hide() -> void:
	if not king_up:
		return
	king_up = false
	king_wait = 0.6
	var tw = _king_tween()
	tw.tween_property(king_board, "modulate:a", 0.0, 0.15)
	tw.parallel().tween_property(king_board, "offset_left", 40.0, 0.15).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(king_pic, "scale", Vector2.ZERO, 0.25).set_delay(0.05).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): king_holder.visible = king_up and not build_panel.visible and not info_panel.visible and not dist_panel.visible)


func _king_input(e: InputEvent) -> void:
	var tap = (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed) \
			or (e is InputEventScreenTouch and not e.pressed)
	if not tap:
		return
	if king_say.visible_ratio < 1.0:   # the first tap finishes his sentence
		king_say.visible_ratio = 1.0
	else:
		_king_hide()
	get_viewport().set_input_as_handled()


func _skip_tutorial() -> void:
	tutorial_on = false
	king_queue.clear()
	_king_hide()
	_save_settings()


# Each frame: speak when there is something to say, give first-time tips, and light up the
# button the player needs next while the first two goals are being learnt.
func _update_king(dt: float) -> void:
	if king_holder == null:
		return
	var busy = build_panel.visible or info_panel.visible or dist_panel.visible   # out of the way of the menu and card
	if busy:
		king_holder.visible = false
	elif king_up:
		king_holder.visible = true
	_update_sparks(dt)
	if not king_up and not busy:
		king_wait -= dt
		if king_wait <= 0.0 and not king_queue.is_empty():
			var next = king_queue.pop_front()
			_king_show(next[0], next[1], next[2])
	king_tip_t -= dt
	if king_tip_t <= 0.0 and tutorial_on and not demo:
		king_tip_t = 1.0
		_king_tips()
	_king_glow_update()


func _king_tip(key: String) -> void:
	if king_told.has(key):
		return
	king_told[key] = true
	_king_tell(KING_TIPS[key])
	_save_settings()


func _king_tips() -> void:
	var hq_flag = buildings[hq_id].flag
	for id in buildings:
		var b = buildings[id]
		if id == hq_id:
			continue
		if not b.built and not _reachable(b.flag, hq_flag) and goal_idx > 1:
			_king_tip("road")   # the first two goals have the glowing buttons instead
		# Every new worker waits a moment for a tool on its way; the tip is for when there are none.
		if KING_TIPS.has(b.get("status", "")) and (b.status != "needs tools" or _store_total("tools") == 0):
			_king_tip(b.status)
	for r in roads:
		if r.state == "carry":
			_king_tip("carry")
			break
	if not king_told.has("share"):   # two kinds of building waiting for the same good
		for g in dist_order:
			var kinds = {}
			for id in buildings:
				var b = buildings[id]
				if not _is_store(b) and b.req.get(g, 0) > 0:
					kinds[b.type if b.built else "build"] = true
			if kinds.size() >= 2:
				_king_tip("share")
				break


# Where the gold ring should go: the button, card or map flag the player needs next.
func _king_glow_target() -> Rect2:
	var none = Rect2()
	if not tutorial_on or demo or goal_idx > 1 or fixed_seed >= 0:
		return none
	var want = GOALS[goal_idx][1]
	var hq_flag = buildings[hq_id].flag
	for id in buildings:
		var b = buildings[id]
		if b.type == want:
			if b.built or _reachable(b.flag, hq_flag) or build_panel.visible:
				return none
			if mode != "road":
				return _glow_rect(buttons["road"])
			var half = Vector2(14, 14) * cam.zoom   # its flag, where the road starts
			return Rect2(_world_to_screen(_node_pos(b.flag)) - half, half * 2.0)
	if mode == want:
		return none   # choosing where to put it
	if not build_panel.visible:
		return _glow_rect(build_btn)
	var card: Control = build_buttons[want]
	return _glow_rect(card if card.is_visible_in_tree() else tab_buttons["all"])


func _glow_rect(c: Control) -> Rect2:
	return c.get_global_rect() if c.is_visible_in_tree() else Rect2()


func _king_glow_update() -> void:
	var r = _king_glow_target()
	king_glow.visible = r.size != Vector2.ZERO
	if king_glow.visible:
		if king_glow.get_index() != king_glow.get_parent().get_child_count() - 1:
			king_glow.move_to_front()   # above the build menu
		r = r.grow(3)
		king_glow.position = r.position
		king_glow.size = r.size
		king_glow.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 180.0)


# A 9-slice style from one of the interface textures, drawn at 2x: `cut` art pixels from
# each edge stay as they are, `pad` keeps the content clear of the border.
func _tex_box(name: String, cut: int, pad: int) -> StyleBoxTexture:
	var sb = StyleBoxTexture.new()
	sb.texture = art.scaled(name, 2)
	sb.set_texture_margin_all(cut * 2)
	sb.set_content_margin_all(pad)
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	return sb


func _shadowed(l: Control) -> void:
	l.add_theme_color_override("font_shadow_color", Color(UI_DARK, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 2)
	l.add_theme_constant_override("shadow_offset_y", 2)


# Shows only the buildings of one kind, and lights that tab.
func _choose_tab(id: String) -> void:
	build_tab = id
	var shown = []
	for d in BUILD_TABS:
		if d[0] == id:
			shown = d[3]
	for t in build_buttons:
		build_buttons[t].visible = id == "all" or t in shown
	for k in tab_buttons:
		var tb: Button = tab_buttons[k]
		var on = k == id
		for st in ["normal", "hover", "pressed"]:
			tb.add_theme_stylebox_override(st, _tex_box("ui_tab_on" if on or st == "hover" else "ui_tab", 10, 6))
		tb.get_meta("label").add_theme_color_override("font_color", UI_GOLD if on else UI_TEXT)
	if build_scroll != null:
		build_scroll.scroll_vertical = 0
	_layout.call_deferred()


# A build menu button: the building, its name, what goes in and comes out, and its cost.
func _build_button(t: String, pic_h: int) -> Button:
	var btn = _icon_button("", null)
	btn.custom_minimum_size = Vector2(0, 150 if COSTS[t].size() <= 3 else 168)   # room for a second line of costs
	# Its own wooden card styles, which _set_mode puts back after a gold "chosen" spell.
	var looks = {"normal": _tex_box("ui_card", 10, 0), "hover": _tex_box("ui_card_hover", 10, 0),
			"pressed": _tex_box("ui_card_down", 10, 0), "chosen": _tex_box("ui_card_hover", 10, 0)}
	btn.set_meta("looks", looks)
	for st in ["normal", "hover", "pressed"]:
		btn.add_theme_stylebox_override(st, looks[st])
	btn.tooltip_text = "%s\n%s." % [TITLES[t], BLURBS[t].capitalize()]
	var box = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 6
	box.offset_bottom = -5
	box.offset_left = 6
	box.offset_right = -6
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(box)
	var pic = TextureRect.new()
	pic.texture = art.scaled(t, 2)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	if PICS.has(t) or art.imgs[t].get_height() * 2 > pic_h:   # too tall at 2x (the mill's sails, the inn's drinkers, the Guild Hall's spire): shrunk to fit
		pic.texture = art.scaled(PICS.get(t, t), 2)
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.custom_minimum_size = Vector2(0, pic_h)   # same height for all, so the rows line up
	box.add_child(pic)
	var name_l = _small_label(TITLES[t], 16, UI_GOLD)
	_shadowed(name_l)
	box.add_child(name_l)
	var chain = HBoxContainer.new()
	chain.alignment = BoxContainer.ALIGNMENT_CENTER
	chain.add_theme_constant_override("separation", 2)
	chain.custom_minimum_size = Vector2(0, 22)
	for n in CHAINS[t][0]:
		chain.add_child(_chain_icon(n))
	chain.add_child(_chain_icon("arrow"))
	for n in CHAINS[t][1]:
		chain.add_child(_chain_icon(n))
	box.add_child(chain)
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	# The cost on a dark strip along the foot of the card.
	var strip = PanelContainer.new()
	var strip_box = StyleBoxFlat.new()
	strip_box.bg_color = Color(0.1, 0.05, 0.02, 0.4)   # see-through, so the nails show
	strip_box.border_color = Color(0.1, 0.05, 0.02, 0.25)
	strip_box.border_width_top = 2
	strip_box.content_margin_top = 3
	strip_box.content_margin_bottom = 1
	strip.add_theme_stylebox_override("panel", strip_box)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(strip)
	# Three goods only just fit on a line; more (the Guild Hall's five) go on two.
	var rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 0)
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(rows)
	var tight = COSTS[t].size() > 2
	var cost: HBoxContainer = null
	var goods = COSTS[t].keys()
	var per_row = 3 if goods.size() <= 3 else ceili(goods.size() / 2.0)
	for i in goods.size():
		if i % per_row == 0:
			cost = HBoxContainer.new()
			cost.alignment = BoxContainer.ALIGNMENT_CENTER
			cost.add_theme_constant_override("separation", 0 if tight else 2)
			cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rows.add_child(cost)
		cost.add_child(_small_label(("%d" if tight else " %d") % COSTS[t][goods[i]], 16, UI_TEXT))
		cost.add_child(_chain_icon(goods[i]))
	for row in [box, chain] + rows.get_children():
		for c in row.get_children():
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return btn


# Goods icons are drawn at 2x; big scenery (trees, rocks) at 1x so they fit beside them.
func _chain_icon(n: String) -> TextureRect:
	var tr = TextureRect.new()
	tr.texture = art.scaled(n, 1 if n in ["tree_round", "tree_pine", "rock_small", "ore_coal", "ore_iron", "flag_icon"] else 2)
	tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return tr


func _small_label(text: String, size: int, color: Color) -> Label:
	var l = Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


# Zoom buttons down the right edge under the top bar: + on top, the zoom level, - below.
func _build_zoom_controls(ui: Control) -> void:
	zoom_box = VBoxContainer.new()
	zoom_box.anchor_left = 1.0
	zoom_box.anchor_right = 1.0
	zoom_box.offset_left = -56
	zoom_box.offset_right = -8
	zoom_box.offset_top = top_bar_h + 8
	zoom_box.add_theme_constant_override("separation", 0)
	ui.add_child(zoom_box)
	var plus = _icon_button("", art.scaled("zoom_in", 2))
	var minus = _icon_button("", art.scaled("zoom_out", 2))
	zoom_label = Label.new()
	zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	zoom_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	zoom_label.custom_minimum_size = Vector2(48, 26)
	zoom_label.add_theme_font_size_override("font_size", 16)
	zoom_label.add_theme_color_override("font_color", UI_GOLD)
	_shadowed(zoom_label)
	var bg = StyleBoxFlat.new()   # a dark see-through strip, like the cost on a card
	bg.bg_color = Color(0.1, 0.05, 0.02, 0.75)
	bg.content_margin_top = 4
	bg.content_margin_bottom = 2
	zoom_label.add_theme_stylebox_override("normal", bg)
	for b in [plus, minus]:
		b.custom_minimum_size = Vector2(48, 48)
		b.size_flags_vertical = Control.SIZE_FILL   # square, not stretched down the side
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	plus.pressed.connect(func(): _zoom_at(ZOOM_STEP, _view_size() / 2.0))
	minus.pressed.connect(func(): _zoom_at(1.0 / ZOOM_STEP, _view_size() / 2.0))
	zoom_box.add_child(plus)
	zoom_box.add_child(zoom_label)
	zoom_box.add_child(minus)
	var gap = Control.new()
	gap.custom_minimum_size = Vector2(0, 8)
	zoom_box.add_child(gap)
	music_btn = _icon_button("", null)
	sound_btn = _icon_button("", null)
	new_map_btn = _icon_button("", art.scaled("new_map", 2))
	new_map_btn.pressed.connect(_new_map_tapped)
	demo_btn = _icon_button("", art.scaled("demo", 2))
	demo_btn.pressed.connect(_demo_tapped)
	for b in [music_btn, sound_btn, new_map_btn, demo_btn]:
		b.custom_minimum_size = Vector2(48, 44)
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
		zoom_box.add_child(b)
	# Wooden boards like the buttons along the bottom, a little apart.
	zoom_box.add_theme_constant_override("separation", 3)
	for b in [plus, minus, music_btn, sound_btn, new_map_btn, demo_btn]:
		b.add_theme_stylebox_override("normal", _tex_box("ui_tab", 10, 0))
		b.add_theme_stylebox_override("hover", _tex_box("ui_btn_hover", 10, 0))
		b.add_theme_stylebox_override("pressed", _tex_box("ui_card_down", 10, 0))
	music_btn.pressed.connect(func():
		music_on = not music_on
		_apply_audio_settings())
	sound_btn.pressed.connect(func():
		sound_on = not sound_on
		_apply_audio_settings())
	_update_audio_buttons()


func _update_zoom_label() -> void:
	if zoom_label != null:
		zoom_label.text = "%.1fx" % cam.zoom.x


func _icon_button(text: String, icon: Texture2D) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.icon = icon
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	btn.focus_mode = Control.FOCUS_NONE
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	btn.pressed.connect(func(): _sfx("click"))
	return btn


func _cost_long(t: String) -> String:
	var parts = []
	for g in COSTS[t]:
		var n = COSTS[t][g]
		parts.append("%d %s%s" % [n, g, "s" if n > 1 else ""])
	return ", ".join(parts)


func _choose_building(t: String) -> void:
	build_panel.visible = false
	_bar_look(build_btn, art.scaled(PICS.get(t, t), 2), TITLES[t])
	_set_mode(t)


# Forests grow in clumps; one clump is always close to the HQ so the first woodcutter has work.
func _make_trees() -> void:
	var centers = [Vector2(HQ_POS) + Vector2(randf_range(-4, 4), 7)]
	for i in GW * GH / 133:   # about 9 forests per 1200 tiles
		centers.append(Vector2(randf_range(2, GW - 3), randf_range(2, GH - 3)))
	for c in centers:
		var n = randi_range(12, 20)
		for k in n * 3:
			if n <= 0:
				break
			var p = Vector2i(roundi(c.x + randfn(0.0, 2.2)), roundi(c.y + randfn(0.0, 2.2)))
			if not _in_bounds(p) or occ.has(p) or _by_wastes(p):
				continue
			if Vector2(p).distance_to(Vector2(HQ_POS)) < 4.5:
				continue
			occ[p] = "tree"
			trees.append(p)
			n -= 1


# Ponds for fishers: one always a short walk from the HQ, and a few more about the map.
# Each is a wobbly oval; a tile is water when its centre falls inside it.
func _make_ponds() -> void:
	var side = 1.0 if randf() < 0.5 else -1.0
	var centers = [Vector2(HQ_POS) + Vector2(randf_range(5.5, 7.0) * side, randf_range(-2.0, 2.0))]
	while centers.size() < 1 + GW * GH / 400:   # the others keep clear of the HQ, its forest and its rocks
		var c = Vector2(randf_range(4, GW - 5), randf_range(4, GH - 5))
		if c.distance_to(Vector2(HQ_POS)) >= 10.0:
			centers.append(c)
	for c in centers:
		var r = randf_range(1.7, 2.7)
		var stretch = randf_range(0.75, 1.3)   # wider or taller ovals
		var p1 = randf() * TAU
		var p2 = randf() * TAU
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var p = Vector2i(roundi(c.x) + dx, roundi(c.y) + dy)
				if p.x < 1 or p.y < 1 or p.x > GW - 2 or p.y > GH - 2 or occ.has(p):
					continue
				var d = (Vector2(p) - c) * Vector2(1.0 / stretch, stretch)
				var ang = d.angle()
				if d.length() > r * (1.0 + 0.16 * sin(2.0 * ang + p1) + 0.1 * sin(3.0 * ang + p2)):
					continue
				if Vector2(p).distance_to(Vector2(HQ_POS)) < 4.0:
					continue
				water[p] = true
				occ[p] = "water"


# Dry rocky wastes for mines: one big wedge tucked into a corner of the map and running along
# both its edges, with clumps of coal and iron scattered through it, so the metal is a long
# haul from the HQ. The corner is picked at random, passing over any with much water in the way.
func _make_wastes() -> void:
	var corners = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]
	corners.shuffle()
	var best = corners[0]
	var best_wet = 1 << 30
	for cn in corners:   # the first (in a random order) with little water, else the driest
		var wet = 0
		for w in water:
			if _corner_uv(w, cn).x + _corner_uv(w, cn).y < WASTE_SIZE * 0.75:   # ponds at the rim are fine
				wet += 1
		if wet < best_wet:
			best = cn
			best_wet = wet
		if wet <= 10:
			break
	var ph = randf() * TAU
	var ph2 = randf() * TAU
	var k = 0.8   # under 1, so the inner edge bows in a little towards the corner
	for y in GH:   # right out to the edges of the map, so the corner is rock all the way
		for x in GW:
			var p = Vector2i(x, y)
			if occ.has(p) or _water_near(p, 1) or Vector2(p).distance_to(Vector2(HQ_POS)) < 10.0:
				continue
			var uv = _corner_uv(p, best)
			var s = (uv.x - uv.y) / maxf(uv.x + uv.y, 0.001)   # -1 along one edge, 1 along the other
			var size = WASTE_SIZE * (1.0 + 0.1 * sin(3.0 * PI * s + ph) + 0.05 * sin(7.0 * s + ph2))
			if pow(uv.x, k) + pow(uv.y, k) < pow(size, k):
				wastes[p] = true
	# Seams: small clumps of veined boulders, coal and iron mixed, scattered through the wastes
	# and spaced apart so each has room for a mine. They block the ground like rocks.
	var spots = wastes.keys().filter(func(p): return p.x > 1 and p.y > 1 and p.x < GW - 2 and p.y < GH - 3)
	spots.shuffle()
	var seeds = []
	for p in spots:
		var clear = true
		for o in seeds:
			if _dist(p, o) < 5:
				clear = false
		if clear:
			seeds.append(p)
		if seeds.size() >= SEAMS:
			break
	for i in seeds.size():
		var kind = "coal" if i % 2 == 0 else "iron"
		var near = wastes.keys().filter(func(p): return _dist(p, seeds[i]) == 1 and not occ.has(p))
		near.shuffle()
		for p in [seeds[i]] + near.slice(0, randi_range(1, 2)):
			if not occ.has(p):
				ores[p] = {"type": kind, "left": ORE_PER_SEAM}
				occ[p] = "ore"


# The highlands: grassy hills in a corner away from the wastes (the one with least water,
# the far corner if it ties), with mountains towards the map's edges and clumps of granite
# and gold boulders. Grey boulders and most trees keep off the hills. It draws on its own
# random numbers, so the rest of the map comes out as it always did for a seed.
func _make_highlands() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(map_seed * 7 + 3)
	var dry = Vector2.ZERO   # the wastes' corner: where most of their tiles are
	for w in wastes:
		dry += Vector2(w)
	dry /= maxf(wastes.size(), 1.0)
	var wc = Vector2i(1 if dry.x > GW / 2.0 else 0, 1 if dry.y > GH / 2.0 else 0)
	var best = Vector2i(1, 1) - wc
	var best_score = 1 << 30
	for cn in [Vector2i(1, 1) - wc, Vector2i(wc.x, 1 - wc.y), Vector2i(1 - wc.x, wc.y)]:
		var score = 0
		for w in water:
			var uv = _corner_uv(w, cn)
			if uv.x + uv.y < HILL_SIZE:
				score += 1
		for w in wastes:
			if _corner_uv(w, cn).x + _corner_uv(w, cn).y < HILL_SIZE + 4.0:
				score += 2
		if score < best_score:
			best = cn
			best_score = score
	var ph = rng.randf() * TAU
	var k = 1.6   # over 1: a rounded wedge, reaching well in along the diagonal
	for y in GH:
		for x in GW:
			var p = Vector2i(x, y)
			if water.has(p) or _by_wastes(p) or Vector2(p).distance_to(Vector2(HQ_POS)) < 10.0:
				continue
			var uv = _corner_uv(p, best)
			var s = (uv.x - uv.y) / maxf(uv.x + uv.y, 0.001)
			var size = HILL_SIZE * (1.0 + 0.1 * sin(3.0 * PI * s + ph))
			if pow(uv.x, k) + pow(uv.y, k) < pow(size, k):
				hills[p] = true
	# Clear the hills of grey boulders and most trees: open grazing.
	for p in hills:
		if occ.get(p, "") == "rock":
			rocks.erase(p)
			occ.erase(p)
		elif occ.get(p, "") == "tree" and art._hash(p.x * 3 + 1, p.y * 5 + 2) % 6 != 0:
			trees.erase(p)
			occ.erase(p)
	# Mountains along the map's edges first, kept apart, and never cutting off any of the hills.
	var spots = []
	var keys = hills.keys()
	keys.sort()   # the same order every time, whatever order the tiles went in
	for p in keys:
		var uv = _corner_uv(p, best)
		if uv.x + uv.y < HILL_SIZE * 0.85:
			spots.append([minf(uv.x, uv.y) + rng.randf() * 5.0, p])
	spots.sort_custom(func(a, b): return a[0] < b[0])
	var want = rng.randi_range(MOUNTAINS_WANT[0], MOUNTAINS_WANT[1])
	var small = 0
	for sp in spots:
		var p: Vector2i = sp[1]
		if mountains.size() >= want:
			break
		# The big ones first, in a random order; the small peak at most twice.
		var order = [0, 1, 2]
		for i in range(2, 0, -1):
			var j = rng.randi_range(0, i)
			var o = order[i]
			order[i] = order[j]
			order[j] = o
		if small < 2:
			order.append(3)
		for mi in order:
			if _try_mountain(MOUNTAINS[mi], p):
				small += 1 if mi == 3 else 0
				break
	# Seams: clumps of granite and of gold boulders, spaced apart, each with room for a mine;
	# the gold in among the mountains.
	var free = hills.keys().filter(func(p): return p.x > 1 and p.y > 1 and p.x < GW - 2 and p.y < GH - 3 and not occ.has(p))
	free.sort()
	var seeds = []
	for kind in HILL_SEAMS if not free.is_empty() else []:
		var placed = 0
		for tries in 200:
			if placed >= kind[1]:
				break
			var p: Vector2i = free[rng.randi_range(0, free.size() - 1)]
			if occ.has(p) or seeds.any(func(o): return _dist(p, o) < 4):
				continue
			if kind[0] == "gold" and tries < 150 and not mountains.any(func(m): return m.tiles.any(func(t): return _dist(t, p) <= 3)):
				continue
			var room = 0
			for dy in range(-2, 3):
				for dx in range(-2, 3):
					var q = p + Vector2i(dx, dy)
					if hills.has(q) and not occ.has(q):
						room += 1
			if room < 12:
				continue
			seeds.append(p)
			placed += 1
			var near = [p]
			var dirs = DIRS.duplicate()
			var first = rng.randi_range(0, 3)
			for i in 4:
				var q = p + dirs[(first + i) % 4]
				if hills.has(q) and not occ.has(q) and near.size() < rng.randi_range(2, 3):
					near.append(q)
			for q in near:
				ores[q] = {"type": kind[0], "left": ORE_PER_SEAM}
				occ[q] = "ore"
				hill_ores[q] = ores[q].duplicate()


# Puts mountain m ([sprite, width, depth]) with its footprint's top-left at p, if it fits on
# the hills clear of the others and leaves every hill tile reachable. Returns whether it did.
func _try_mountain(m: Array, p: Vector2i) -> bool:
	var tiles = _mountain_tiles(m[0], p, Vector2i(m[1], m[2]))
	if tiles.is_empty():
		return false
	var ok = true
	for t in tiles:
		if not _in_bounds(t) or water.has(t) or (t.y >= p.y and not hills.has(t)):
			ok = false
			break
		for d in [Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, 0), Vector2i(-1, 0)]:
			if occ.get(t + d, "") == "mountain" or occ.get(t - d, "") == "mountain":
				ok = false   # a pass between every two
	if not ok:
		return false
	var kept = {}
	for t in tiles:
		kept[t] = occ.get(t, "")
		occ[t] = "mountain"
	if _hills_open():
		for t in tiles:
			if kept[t] == "tree":
				trees.erase(t)
			elif kept[t] == "rock":
				rocks.erase(t)
		mountains.append({"sprite": m[0], "pos": p, "size": Vector2i(m[1], m[2]), "tiles": tiles})
		return true
	for t in tiles:   # it would shut some of the hills off: put the ground back
		if kept[t] == "":
			occ.erase(t)
		else:
			occ[t] = kept[t]
	return false


# The tiles a mountain blocks: its footprint (top-left tile p), and the ones behind it that
# its rock covers. Empty if it would reach off the map.
func _mountain_tiles(sprite: String, p: Vector2i, size: Vector2i) -> Array:
	var tiles = []
	for dy in size.y:
		for dx in size.x:
			tiles.append(p + Vector2i(dx, dy))
	var img: Image = art.imgs[sprite]
	var foot = _mountain_foot(p, size)
	var top_left = foot - Vector2(img.get_width(), img.get_height()) * PIX * Vector2(0.5, 1.0)
	for dx in size.x:
		for dy in range(1, 4):
			var t = p + Vector2i(dx, -dy)
			var c = _node_pos(t)
			var a = (c - top_left) / PIX
			var b = (c + Vector2(0, 8) - top_left) / PIX
			if a.y < 0 or img.get_pixelv(Vector2i(a)).a < 0.5 or img.get_pixelv(Vector2i(b)).a < 0.5:
				break
			tiles.append(t)
	for t in tiles:
		if not _in_bounds(t):
			return []
	return tiles


# Where a mountain's sprite stands: the middle of its footprint's front edge.
func _mountain_foot(p: Vector2i, size: Vector2i) -> Vector2:
	return _node_pos(p + Vector2i(0, size.y - 1)) + Vector2(size.x * CELL / 2.0 - CELL / 2.0, CELL / 2.0)


# Whether every hill tile can still be walked to from the HQ, round water and mountains.
func _hills_open() -> bool:
	var seen_t = {HQ_POS: true}
	var queue = [HQ_POS]
	var qi = 0
	while qi < queue.size():
		var cur: Vector2i = queue[qi]
		qi += 1
		for d in DIRS:
			var n: Vector2i = cur + d
			if _in_bounds(n) and not seen_t.has(n) and not water.has(n) and occ.get(n, "") != "mountain":
				seen_t[n] = true
				queue.append(n)
	for h in hills:
		if not seen_t.has(h) and occ.get(h, "") != "mountain":
			return false
	return true


# A save from before the highlands: keep the hills (they are only ground), and the mountains
# and boulders whose tiles are still free there.
func _graft_highlands() -> void:
	var fresh = mountains
	mountains = []
	for m in fresh:
		if m.tiles.all(func(t): return not occ.has(t)):
			for t in m.tiles:
				occ[t] = "mountain"
			mountains.append(m)
	for q in hill_ores:
		if not occ.has(q):
			ores[q] = hill_ores[q]
			occ[q] = "ore"


# The river: it curls round the corner left over by the wastes and the highlands (the one
# further from the castle), a band of water from one map edge to the other, so the land in
# the corner can only be reached over a bridge. Clay lines the near bank, sand the far one.
# It is made last, on its own random numbers, so the rest of the map is as it always was for
# a seed. Where it meets the wastes or the hills it runs on into them, round their boulders
# and mountains (curling in tighter if it must).
func _make_river() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = hash(map_seed * 11 + 7)
	var taken = []
	for tiles in [wastes, hills]:
		var mid = Vector2.ZERO
		for t in tiles:
			mid += Vector2(t) / tiles.size()
		if not tiles.is_empty():
			taken.append(Vector2i(1 if mid.x > GW / 2.0 else 0, 1 if mid.y > GH / 2.0 else 0))
	var best = Vector2i(-1, -1)
	for cn in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		if cn in taken:
			continue
		if best.x < 0 or _corner_uv(HQ_POS, cn).length() > _corner_uv(HQ_POS, best).length() + rng.randf() - 0.5:
			best = cn
	var ph = [rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU]
	var r0 = _corner_uv(HQ_POS, best).length() - RIVER_GAP
	var r = r0
	var wet = {}
	while r >= 8.0:
		wet = _river_tiles(best, r, ph)
		if wet.keys().all(func(p): return absf(wet[p]) >= RIVER_HALF or not occ.get(p, "") in ["mountain", "ore"]):
			break
		r -= 1.0
	# Ponds in its way or on its banks dry up (but never the castle's own), so its banks are clear.
	var gone = {}
	var looked = {}
	for p in wet:
		if water.has(p) and not looked.has(p):
			var pond = _pond_at(p)
			var keep = pond.any(func(q): return Vector2(q).distance_to(Vector2(HQ_POS)) < 7.0)
			for q in pond:
				looked[q] = true
				if not keep:
					gone[q] = true
	for q in gone:
		water.erase(q)
		occ.erase(q)
	for p in wet:
		var d: float = wet[p]
		if absf(d) < RIVER_HALF:
			river[p] = true
		elif wastes.has(p) or hills.has(p) or water.has(p) or occ.get(p, "") in ["mountain", "ore"]:
			continue
		elif d > 0.0:
			clay[p] = true
		else:
			sand[p] = true
	for p in river:
		water[p] = true
		wastes.erase(p)   # it runs on into the wastes or the hills at the map's edge
		hills.erase(p)
	for p in river.keys() + clay.keys() + sand.keys():
		var o = occ.get(p, "")
		if o == "rock":
			rocks.erase(p)
			occ.erase(p)
		elif o == "tree" and (river.has(p) or art._hash(p.x * 5 + 3, p.y * 3 + 1) % (3 if clay.has(p) else 5) != 0):
			trees.erase(p)   # the banks are mostly open, with the odd tree
			occ.erase(p)
	for p in river:
		occ[p] = "water"


# The land that can be walked to from p without crossing water.
func _dry_land_from(p: Vector2i) -> Dictionary:
	var seen_t = {p: true}
	var queue = [p]
	var qi = 0
	while qi < queue.size():
		var cur: Vector2i = queue[qi]
		qi += 1
		for d in DIRS:
			var n: Vector2i = cur + d
			if _in_bounds(n) and not water.has(n) and not seen_t.has(n):
				seen_t[n] = true
				queue.append(n)
	return seen_t


# The water tiles joined to p.
func _pond_at(p: Vector2i) -> Array:
	var seen_t = {p: true}
	var queue = [p]
	var qi = 0
	while qi < queue.size():
		var cur: Vector2i = queue[qi]
		qi += 1
		for d in DIRS:
			var n: Vector2i = cur + d
			if water.has(n) and not seen_t.has(n):
				seen_t[n] = true
				queue.append(n)
	return queue


# The tiles of a river round `corner` at about `r` tiles from it: each with how far it is
# from the river's middle (out from the corner is positive). Water within RIVER_HALF, the clay
# banks beyond it in stretches, and the sand inside it.
func _river_tiles(corner: Vector2i, r: float, ph: Array) -> Dictionary:
	var out = {}
	for y in GH:
		for x in GW:
			var p = Vector2i(x, y)
			var uv = _corner_uv(p, corner)
			var a = atan2(uv.y, uv.x)   # 0 along one edge, PI / 2 along the other
			var rc = r * (1.0 + 0.06 * sin(4.0 * a + ph[0]) + 0.035 * sin(9.0 * a + ph[1]))
			var d = uv.length() - rc
			var clay_w = CLAY_BAND * (0.35 + 0.65 * clampf(0.5 + sin(5.0 * a + ph[2]), 0.0, 1.0))
			var sand_w = SAND_BAND * (0.7 + 0.3 * sin(6.0 * a + ph[3]))
			if d > -RIVER_HALF - sand_w and d < RIVER_HALF + clay_w:
				out[p] = d
	return out


# A save from before the river: it flows if nothing has been built in its way (the trees
# and boulders there go), and its clay and sand banks are laid either way.
func _graft_river() -> void:
	if river.keys().all(func(t): return occ.get(t, "") in ["", "tree", "rock", "water"]):
		for t in river:
			if occ.get(t, "") == "tree":
				trees.erase(t)
			rocks.erase(t)
			water[t] = true
			occ[t] = "water"
			wastes.erase(t)
			hills.erase(t)
		waste_tiles = wastes.keys()
	else:
		river = {}
	for t in clay.keys() + sand.keys():
		if water.has(t):
			clay.erase(t)
			sand.erase(t)


# How far a tile is from the two map edges that meet at a corner (0 or 1 on each axis).
func _corner_uv(p: Vector2i, corner: Vector2i) -> Vector2:
	return Vector2(p.x if corner.x == 0 else GW - 1 - p.x, p.y if corner.y == 0 else GH - 1 - p.y)


# On the wastes or right beside them: trees and boulders keep off the dry ground.
func _by_wastes(p: Vector2i) -> bool:
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if wastes.has(p + Vector2i(dx, dy)):
				return true
	return false


func _water_near(pos: Vector2i, radius: int) -> bool:
	for w in water:
		if _dist(w, pos) <= radius:
			return true
	return false


# Boulders in a few clusters; one is always near the HQ for the first quarry.
func _make_rocks() -> void:
	var centers = [Vector2(HQ_POS) + Vector2(randf_range(-5, 5), randf_range(-7, -5))]
	for i in GW * GH / 300:
		centers.append(Vector2(randf_range(2, GW - 3), randf_range(2, GH - 3)))
	for c in centers:
		var n = randi_range(3, 6)
		for k in n * 4:
			if n <= 0:
				break
			var p = Vector2i(roundi(c.x + randfn(0.0, 1.4)), roundi(c.y + randfn(0.0, 1.4)))
			if not _in_bounds(p) or occ.has(p) or _by_wastes(p) or Vector2(p).distance_to(Vector2(HQ_POS)) < 3.5:
				continue
			occ[p] = "rock"
			rocks[p] = STONE_PER_ROCK
			n -= 1


func _on_btn(key: String) -> void:
	_king_hide()   # he has been heard
	if key == "speed":
		speed_idx = (speed_idx + 1) % SPEEDS.size()
		Engine.time_scale = SPEEDS[speed_idx][0]
		_bar_look(speed_btn, art.scaled(SPEEDS[speed_idx][2], 2), SPEEDS[speed_idx][1])
	elif key == "build":
		build_panel.visible = not build_panel.visible
		dist_panel.visible = false
		stores_panel.visible = false
	else:
		build_panel.visible = false
		dist_panel.visible = false
		stores_panel.visible = false
		_set_mode(key)


func _set_mode(key: String) -> void:
	mode = key
	sel_flag = null
	sel_building = -1
	remove_pending = null
	var selected = {}
	for k in buttons:
		selected[buttons[k]] = k == key
	selected[build_btn] = key in BUILDING_TYPES
	for t in build_buttons:
		selected[build_buttons[t]] = t == key
	for btn in selected:
		for state in ["normal", "hover", "pressed"]:
			var looks = btn.get_meta("looks", {})
			if btn.has_meta("label") and btn != speed_btn:
				btn.get_meta("label").add_theme_color_override("font_color", UI_GOLD if selected[btn] else UI_TEXT)
			if selected[btn]:
				btn.add_theme_stylebox_override(state, looks.get("chosen", style_selected))
			elif looks.has(state):
				btn.add_theme_stylebox_override(state, looks[state])
			else:
				btn.remove_theme_stylebox_override(state)
	if key in BUILDING_TYPES:
		_toast("%s (%s): %s" % [TITLES[key], _cost_long(key), BLURBS[key]])
	else:
		_bar_look(build_btn, art.scaled("build_icon", 2), "Build")
		_toast(HINTS[key])


func _toast(m: String) -> void:
	msg = m
	msg_time = 3.0


# ---------------------------------------------------------------- helpers

func _in_bounds(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < GW and p.y < GH


func _node_pos(p: Vector2i) -> Vector2:
	return ORIGIN + Vector2(p) * CELL


func _to_node(pos: Vector2) -> Vector2i:
	return Vector2i(roundi((pos.x - ORIGIN.x) / CELL), roundi((pos.y - ORIGIN.y) / CELL))


func _dist(a: Vector2i, b: Vector2i) -> int:
	return maxi(absi(a.x - b.x), absi(a.y - b.y))


func _add_flag(p: Vector2i) -> void:
	flags[p] = {"pos": p, "goods": [], "roads": []}
	occ[p] = "flag"


func _add_building(type: String, pos: Vector2i, built: bool, door := Vector2i(-1, -1)) -> Dictionary:
	var fpos = pos + Vector2i(0, 1) if door.x < 0 else door
	var b = {
		"id": next_id, "type": type, "pos": pos, "flag": fpos,
		"hq": type == "hq", "built": built, "constructing": false, "timer": 0.0,
		"have": {}, "req": {}, "incoming": {}, "stock": {}, "out": [], "status": "",
		"timer2": 0.0, "food": 0,
	}
	next_id += 1
	if not built:
		for t in COSTS[type]:
			b.req[t] = COSTS[type][t]
	occ[pos] = "building"
	_take_yard(b)
	if not flags.has(fpos):
		_add_flag(fpos)
	buildings[b.id] = b
	if type != "bridge":
		art.paint_footpath(road_img, pos)
		road_tex.update(road_img)
	return b


# Claims a large building's yard: the free tiles beside and behind it.
func _take_yard(b: Dictionary) -> void:
	b.yard = []
	if b.type not in LARGE:
		return
	for d in YARD:
		var t = b.pos + d
		if _in_bounds(t) and not occ.has(t):
			occ[t] = "yard"
			b.yard.append(t)


func _find_path(a: Vector2i, b: Vector2i) -> Array:
	var prev = {}
	prev[a] = a
	var queue = [a]
	var qi = 0
	while qi < queue.size():
		var cur: Vector2i = queue[qi]
		qi += 1
		if cur == b:
			break
		for d in DIRS:
			var n: Vector2i = cur + d
			if not _in_bounds(n) or prev.has(n) or not owned.has(n):
				continue
			if n != b and occ.has(n) and occ[n] != "bridge":   # a bridge with no road on it yet
				continue
			prev[n] = cur
			queue.append(n)
	if not prev.has(b):
		return []
	var path = [b]
	var c: Vector2i = b
	while c != a:
		c = prev[c]
		path.push_front(c)
	return path


func _new_road(id: int, path: Array) -> Dictionary:
	return {
		"id": id, "a": path[0], "b": path[path.size() - 1], "path": path,
		"t": (path.size() - 1) / 2.0, "state": "idle", "target": 0.0, "hand": null,
	}


func _add_road(path: Array) -> void:
	var r = _new_road(roads.size(), path)
	for i in range(1, path.size() - 1):
		occ[path[i]] = "road"
	art.paint_road(road_img, path)
	road_tex.update(road_img)
	roads.append(r)
	flags[r.a].roads.append(r.id)
	flags[r.b].roads.append(r.id)
	_reroute_waiting_goods()   # goods stuck without a route may have one now


# Id of the road whose middle (not its end flags) runs through p, or -1.
func _road_at(p: Vector2i) -> int:
	for r in roads:
		var i = r.path.find(p)
		if i > 0 and i < r.path.size() - 1:
			return r.id
	return -1


# Puts a flag on a road tile, splitting the road in two. The carrier keeps working on the
# half it is standing on, and a new carrier steps out of the new flag for the other half.
func _split_road(p: Vector2i) -> void:
	var rid = _road_at(p)
	if rid == -1:
		return
	var r = roads[rid]
	var i = r.path.find(p)
	var r1 = _new_road(rid, r.path.slice(0, i + 1))
	var r2 = _new_road(roads.size(), r.path.slice(i))
	var keep = r1
	var other = r2
	var offset = 0.0
	if r.t > float(i):
		keep = r2
		other = r1
		offset = float(i)
	var keep_last = float(keep.path.size() - 1)
	keep.t = clampf(r.t - offset, 0.0, keep_last)
	keep.state = r.state
	keep.hand = r.hand
	keep.target = 0.0 if r.target == 0.0 else keep_last
	other.t = float(other.path.size() - 1) if other == r1 else 0.0
	other.state = "return"

	roads[rid] = r1
	roads.append(r2)
	_add_flag(p)
	flags[p].roads = [r1.id, r2.id]
	var end_roads: Array = flags[r.b].roads
	end_roads[end_roads.find(rid)] = r2.id
	_reroute_waiting_goods()


# Recomputes the next road for every good waiting at a flag (after the network changes).
func _reroute_waiting_goods() -> void:
	for fpos in flags:
		var arrived = []
		for g in flags[fpos].goods:
			if buildings[g.dest].flag == fpos:
				arrived.append(g)
			else:
				g.road = _first_road(fpos, buildings[g.dest].flag)
		for g in arrived:   # redirected to the building this flag belongs to
			flags[fpos].goods.erase(g)
			_deliver(g, buildings[g.dest])


# ---------------------------------------------------------------- removing things

func _building_at_flag(fp: Vector2i) -> Variant:
	for id in buildings:
		if buildings[id].flag == fp:
			return buildings[id]
	return null


# What a Remove tap at p would remove, or {} for nothing.
func _remove_target(p: Vector2i) -> Dictionary:
	var br = _bridge_at(p)
	if br != null:
		return {"kind": "building", "key": br.id, "label": "the Bridge"}
	if occ.get(p) == "building":
		for id in buildings:
			if buildings[id].pos == p:
				if buildings[id].hq:
					return {"kind": "hq"}
				return {"kind": "building", "key": id, "label": "the " + TITLES[buildings[id].type]}
	if flags.has(p):
		if p == buildings[hq_id].flag:
			return {"kind": "hq"}
		var b = _building_at_flag(p)
		var label = "this flag"
		if b != null:
			label = "this flag and the " + TITLES[b.type]
		elif _can_merge_at(p):
			label = "this flag (the road stays)"
		elif not flags[p].roads.is_empty():
			label = "this flag and its roads"
		return {"kind": "flag", "key": p, "label": label}
	if occ.get(p) == "road":
		return {"kind": "road", "key": _road_at(p), "label": "this road"}
	return {}


# First tap picks and highlights a target; a second tap on the same target removes it.
func _try_remove(p: Vector2i) -> void:
	var target = _remove_target(p)
	if target.is_empty():
		remove_pending = null
		_toast("Nothing to remove there")
		return
	if target.kind == "hq":
		remove_pending = null
		_toast("The HQ can't be removed")
		return
	if remove_pending != null and remove_pending.kind == target.kind and remove_pending.key == target.key:
		remove_pending = null
		match target.kind:
			"building":
				_remove_building(buildings[target.key], true)
			"flag":
				_remove_flag(target.key)
			"road":
				_remove_road(roads[target.key])
		_after_network_change()
		_sfx("remove", _node_pos(p))
		_toast("Removed " + target.label)
		return
	target.time = 4.0
	remove_pending = target
	_toast("Tap again to remove " + target.label)


# A good that will never arrive: its destination orders a replacement.
func _lose_good(g: Dictionary) -> void:
	if not buildings.has(g.dest):
		return
	var b = buildings[g.dest]
	if b.hq or g.get("store", false):
		return
	b.incoming[g.type] = b.incoming.get(g.type, 0) - 1
	if not b.built:
		b.req[g.type] = b.req.get(g.type, 0) + 1


func _remove_building(b: Dictionary, refund: bool) -> void:
	buildings.erase(b.id)
	var home = _nearest_store(b.flag)   # where its goods go now
	# Goods on their way here go into store instead.
	for fp in flags:
		for g in flags[fp].goods:
			if g.dest == b.id:
				g.dest = home.id
				g.store = true
	for r in roads:
		if r.hand != null and r.hand.dest == b.id:
			r.hand.dest = home.id
			r.hand.store = true
	for f in fields.keys():
		if fields[f].farm == b.id:
			fields.erase(f)
			occ.erase(f)
	occ.erase(b.pos)
	if b.type == "bridge":   # its road goes with it, and the river flows free
		for r in roads.duplicate():
			if r.path.any(func(q): return q in b.span):
				_remove_road(r)
		for t in b.span:
			occ[t] = "water"
		_after_network_change()   # renumber the roads before anything is sent along them
	for t in b.get("yard", []):
		if occ.get(t) == "yard":
			occ.erase(t)
	if b.type in ["watchtower", "bridge"] and b.built:
		_update_territory()
	if refund:   # delivered building materials and stock are carried back into store
		for src in [b.have, b.stock]:
			for t in src:
				for i in src[t]:
					_spawn_good(t, home.id, b.flag, false, true)
		if b.get("has_tool", false):   # the worker takes their tool back too
			_spawn_good("tools", home.id, b.flag, false, true)


func _remove_road(r: Dictionary) -> void:
	if r.hand != null:   # the carrier drops what it holds at the nearer flag
		var end: Vector2i = r.a if r.t <= (r.path.size() - 1) / 2.0 else r.b
		flags[end].goods.append(r.hand)
		r.hand = null
	for i in range(1, r.path.size() - 1):
		if water.has(r.path[i]):
			occ[r.path[i]] = "bridge"   # the bridge stays, ready for another road
		else:
			occ.erase(r.path[i])
	roads.erase(r)


# A bare flag in the middle of a road, between two other flags: removing it joins the two
# halves back into one road.
func _can_merge_at(fp: Vector2i) -> bool:
	var rs: Array = flags[fp].roads
	if rs.size() != 2 or _building_at_flag(fp) != null:
		return false
	var e0 = _far_end(roads[rs[0]], fp)
	var e1 = _far_end(roads[rs[1]], fp)
	return e0 != fp and e1 != fp and e0 != e1


func _far_end(r: Dictionary, fp: Vector2i) -> Vector2i:
	return r.b if r.a == fp else r.a


func _merge_at_flag(fp: Vector2i) -> void:
	var r1 = roads[flags[fp].roads[0]]
	var r2 = roads[flags[fp].roads[1]]
	var p1: Array = r1.path.duplicate()
	if p1[0] == fp:
		p1.reverse()   # runs from r1's far end to fp
	var p2: Array = r2.path.duplicate()
	if p2[p2.size() - 1] == fp:
		p2.reverse()   # runs from fp to r2's far end
	var path = p1 + p2.slice(1)
	# Carriers drop what they hold at their far flag; goods waiting here move to the nearer end.
	for r in [r1, r2]:
		if r.hand != null:
			flags[_far_end(r, fp)].goods.append(r.hand)
			r.hand = null
	var near_end = p1[0] if p1.size() <= p2.size() else p2[p2.size() - 1]
	for g in flags[fp].goods:
		flags[near_end].goods.append(g)
	# The first road's carrier walks the joined road from where it stands.
	var t1 = r1.t if r1.path[r1.path.size() - 1] == fp else float(r1.path.size() - 1) - r1.t
	roads.erase(r1)
	roads.erase(r2)
	flags.erase(fp)
	var m = _new_road(0, path)
	m.t = t1
	m.state = "return"
	roads.append(m)
	occ[fp] = "road"


func _remove_flag(fp: Vector2i) -> void:
	if _can_merge_at(fp):
		_merge_at_flag(fp)
		return
	var b = _building_at_flag(fp)
	if b != null:
		_remove_building(b, false)
	for r in roads.duplicate():
		if r.a == fp or r.b == fp:
			_remove_road(r)
	for g in flags[fp].goods:
		_lose_good(g)
	flags.erase(fp)
	occ.erase(fp)


# Renumbers roads, relinks flags, reroutes waiting goods and repaints the roads.
func _after_network_change() -> void:
	for i in roads.size():
		roads[i].id = i
	for fp in flags:
		flags[fp].roads = []
	for r in roads:
		flags[r.a].roads.append(r.id)
		flags[r.b].roads.append(r.id)
	_reroute_waiting_goods()
	road_img.fill(Color(0, 0, 0, 0))
	for r in roads:
		art.paint_road(road_img, r.path)
	for id in buildings:
		if buildings[id].type != "bridge":
			art.paint_footpath(road_img, buildings[id].pos)
	road_tex.update(road_img)
	if sel_flag != null and not flags.has(sel_flag):
		sel_flag = null


# Returns the id of the first road to take from flag a towards flag b, or -1.
func _first_road(a: Vector2i, b: Vector2i) -> int:
	if a == b:
		return -1
	var first = {}
	first[a] = -1
	var queue = [a]
	var qi = 0
	while qi < queue.size():
		var cur: Vector2i = queue[qi]
		qi += 1
		for rid in flags[cur].roads:
			var r = roads[rid]
			var n: Vector2i = r.b if r.a == cur else r.a
			if first.has(n):
				continue
			first[n] = rid if cur == a else first[cur]
			if n == b:
				return first[n]
			queue.append(n)
	return -1


# Walking distance in road tiles from flag a to every flag it connects to.
func _road_dists(a: Vector2i) -> Dictionary:
	var dist = {a: 0}
	var open = [a]
	while not open.is_empty():
		var bi = 0
		for i in open.size():
			if dist[open[i]] < dist[open[bi]]:
				bi = i
		var cur: Vector2i = open[bi]
		open.remove_at(bi)
		for rid in flags[cur].roads:
			var r = roads[rid]
			var n: Vector2i = r.b if r.a == cur else r.a
			var d = dist[cur] + r.path.size() - 1
			if not dist.has(n) or d < dist[n]:
				dist[n] = d
				open.append(n)
	return dist


func _reachable(a: Vector2i, b: Vector2i) -> bool:
	return a == b or _first_road(a, b) != -1


func _nearest_tree(pos: Vector2i, radius: int) -> Variant:
	return _nearest(trees, pos, radius)


func _nearest(list, pos: Vector2i, radius: int) -> Variant:
	var best = null
	var best_d = 999
	for t in list:
		var d = _dist(t, pos)
		if d <= radius and d < best_d and owned.has(t):
			best = t
			best_d = d
	return best


# ---------------------------------------------------------------- layout

# Fits the game to any window, upright or sideways, phone or desktop. The shorter side of the
# window shows 540 to 760 UI pixels (more on big screens, so things aren't huge there), and the
# view stretches along the longer side. The bars and build menu are re-laid out to match.
func _layout() -> void:
	var win = get_window()
	var dpr = maxf(DisplayServer.screen_get_scale(), 1.0)
	# Aim for a layout about 540-760 units across the short side, then round the scale to a
	# half step: with every font size a multiple of 16, each pixel of the pixel font then
	# covers a whole number of screen pixels. Only windows smaller than the layout shrink
	# by an exact fraction.
	var short_side = float(mini(win.size.x, win.size.y))
	var base = clampf(short_side / dpr, 540.0, 760.0)
	var scale = short_side / base
	if scale >= 1.0:
		scale = maxf(1.0, roundf(scale * 2.0) / 2.0)
		if short_side / scale < 480.0:
			scale = maxf(1.0, scale - 0.5)
	if win.content_scale_size != win.size or absf(win.content_scale_factor - scale) > 0.001:
		win.content_scale_size = win.size
		win.content_scale_factor = scale
		_layout.call_deferred()   # lay out again once the view has its new size
		return
	var vs = _view_size()
	_arrange_stock()
	top_panel.offset_bottom = top_bar_h
	edge.offset_top = top_bar_h - 3
	edge.offset_bottom = top_bar_h
	msg_label.position.y = top_bar_h - 39
	zoom_box.offset_top = top_bar_h + 8
	goal_panel.offset_top = top_bar_h + 8
	msg_label.size = Vector2(vs.x - 28.0, 24.0)
	# Bottom bar: full width on phones, no wider than 720 on big screens.
	var bar_w = minf(vs.x - 28.0, 720.0)   # inside the frame
	bottom_bar.anchor_left = 0.5
	bottom_bar.anchor_right = 0.5
	bottom_bar.offset_left = -bar_w / 2.0
	bottom_bar.offset_right = bar_w / 2.0
	# Build menu: as many columns as fit (balanced across rows), centred above the bar.
	var n = 0
	for t in build_buttons:
		n += 1 if build_buttons[t].visible else 0
	# As many columns as fit, balanced so every row of the full set is the same length; a tab
	# keeps those columns (the cards stay one size) and only needs fewer rows.
	var fit = clampi(int((vs.x - 32.0) / 126.0), 4, BUILDING_TYPES.size())
	var cols = ceili(float(BUILDING_TYPES.size()) / ceili(float(BUILDING_TYPES.size()) / fit))
	var rows = maxi(1, ceili(float(n) / cols))
	build_grid.columns = cols
	var panel_w = minf(vs.x, cols * 150.0 + 32.0)
	# Every card one fixed width, so a tab with only a few cards doesn't stretch them.
	var card_w = floorf((panel_w - 32.0 - 4.0 * (cols - 1)) / cols)
	for t in build_buttons:
		build_buttons[t].custom_minimum_size.x = card_w
		build_buttons[t].size_flags_horizontal = Control.SIZE_FILL
	for k in tab_buttons:   # tab names only where there is room for them
		var named = panel_w >= 700.0 or k == "all"
		var tb = tab_buttons[k]
		tb.get_meta("label").visible = named
		if tb.has_meta("icon"):
			tb.get_meta("icon").texture = tb.get_meta("icon_small" if named else "icon_big")
	build_panel.anchor_left = 0.5
	build_panel.anchor_right = 0.5
	build_panel.offset_left = -panel_w / 2.0
	build_panel.offset_right = panel_w / 2.0
	build_panel.offset_top = -BOTTOM_BAR - minf(rows * 154.0 + 32.0 + 16.0 + 48.0, vs.y - top_bar_h - BOTTOM_BAR - 16.0)
	_dist_refresh()
	_clamp_cam()


# The stock bar: only the goods seen so far, in their boards (a board with none hides). One
# row while every good gets a cell as wide as its icon; past that the boards wrap onto a
# second row, split where the wider row is narrowest. top_bar_h follows the bar's height.
func _arrange_stock() -> void:
	var vs = _view_size()
	var counts = []   # goods shown on each board that has any
	var shown = []
	for bd in stock_boards:
		var n = 0
		for g in bd[1]:
			stock_cells[g].visible = seen.has(g)
			n += 1 if seen.has(g) else 0
		bd[0].visible = n > 0
		if n > 0:
			counts.append(n)
			shown.append(bd[0])
	# The widest cell a row of boards allows: the bar less the board frames and gaps.
	var widest = func(from: int, to: int) -> float:
		var n = 0
		for i in range(from, to):
			n += counts[i]
		return floorf((vs.x - 16.0 - (to - from) * 12.0 - (to - from - 1) * 4.0) / maxi(n, 1))
	var split = counts.size()   # boards on the first row
	var cell_w = widest.call(0, counts.size()) if counts.size() > 0 else 46.0
	if cell_w < 30.0 and counts.size() > 1:
		cell_w = 0.0
		for k in range(1, counts.size()):
			var w = minf(widest.call(0, k), widest.call(k, counts.size()))
			if w > cell_w:
				cell_w = w
				split = k
	cell_w = clampf(cell_w, 28.0, 46.0)
	for g in stock_cells:
		stock_cells[g].custom_minimum_size = Vector2(cell_w, 0)
	for i in shown.size():
		var row: HBoxContainer = stock_rows[0 if i < split else 1]
		if shown[i].get_parent() != row:
			shown[i].reparent(row, false)
		row.move_child(shown[i], -1)   # keep the boards in order
	var two = split < shown.size()
	stock_rows[1].visible = two
	var row_h = stock_rows[0].get_combined_minimum_size().y
	stock_rows[1].offset_top = stock_rows[0].offset_top + row_h + 1.0
	top_bar_h = 106.0 + ((row_h + 1.0) if two else 0.0)


# ---------------------------------------------------------------- camera

# Arrow keys or WASD move the map (real time, whatever the game speed).
func _key_pan(delta: float) -> void:
	var d = Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A):
		d.x -= 1
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D):
		d.x += 1
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W):
		d.y -= 1
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S):
		d.y += 1
	if d != Vector2.ZERO:
		_pan(-d.normalized() * 700.0 * _real(delta))

func _view_size() -> Vector2:
	return get_viewport_rect().size


func _screen_to_world(sp: Vector2) -> Vector2:
	return cam.position + (sp - _view_size() / 2.0) / cam.zoom


func _world_to_screen(wp: Vector2) -> Vector2:
	return (wp - cam.position) * cam.zoom + _view_size() / 2.0


func _pan(screen_delta: Vector2) -> void:
	cam.position -= screen_delta / cam.zoom
	_clamp_cam()


# Zooms by factor while keeping the world point under screen position sp in place.
func _zoom_at(factor: float, sp: Vector2) -> void:
	var anchor = _screen_to_world(sp)
	var z = clampf(cam.zoom.x * factor, ZOOM_MIN, ZOOM_MAX)
	cam.zoom = Vector2(z, z)
	_update_zoom_label()
	cam.position = anchor - (sp - _view_size() / 2.0) / cam.zoom
	_clamp_cam()


# Keeps the map on screen, allowing for the bars at the top and bottom.
func _clamp_cam() -> void:
	var vs = _view_size() / cam.zoom
	var world = Rect2(ORIGIN - Vector2(CELL, CELL), Vector2(GW + 1, GH + 1) * CELL)
	var top_pad = top_bar_h / cam.zoom.y
	var bottom_pad = BOTTOM_BAR / cam.zoom.y
	var min_x = world.position.x + vs.x / 2.0
	var max_x = world.end.x - vs.x / 2.0
	var min_y = world.position.y - top_pad + vs.y / 2.0
	var max_y = world.end.y + bottom_pad - vs.y / 2.0
	cam.position.x = (min_x + max_x) / 2.0 if min_x > max_x else clampf(cam.position.x, min_x, max_x)
	cam.position.y = (min_y + max_y) / 2.0 if min_y > max_y else clampf(cam.position.y, min_y, max_y)


# ---------------------------------------------------------------- input

func _over_ui(sp: Vector2) -> bool:
	if build_panel.visible and build_panel.get_global_rect().has_point(sp):
		return true
	if dist_panel.visible and dist_panel.get_global_rect().has_point(sp):
		return true
	if stores_panel.visible and stores_panel.get_global_rect().has_point(sp):
		return true
	if zoom_box.visible and zoom_box.get_global_rect().has_point(sp):
		return true
	if goal_panel.visible and goal_panel.get_global_rect().has_point(sp):
		return true
	if info_panel.visible and info_panel.get_global_rect().has_point(sp):
		return true
	if king_up and king_holder.visible and (king_board.get_global_rect().has_point(sp) or king_pic.get_global_rect().has_point(sp)):
		return true
	return top_panel.get_global_rect().has_point(sp) or bottom_bar.get_global_rect().has_point(sp)


func _two_touches() -> Array:
	var k = touches.keys()
	return [touches[k[0]], touches[k[1]]]


func _start_pinch() -> void:
	var t = _two_touches()
	pinch_dist = t[0].distance_to(t[1])
	pinch_mid = (t[0] + t[1]) / 2.0


func _update_pinch() -> void:
	var t = _two_touches()
	var d: float = t[0].distance_to(t[1])
	var mid: Vector2 = (t[0] + t[1]) / 2.0
	if pinch_dist > 1.0:
		_zoom_at(d / pinch_dist, mid)
	_pan(mid - pinch_mid)
	pinch_dist = d
	pinch_mid = mid


func _unhandled_input(event: InputEvent) -> void:
	# Touch: one finger taps or drags, two fingers pinch.
	if event is InputEventScreenTouch:
		if event.pressed:
			if touches.is_empty() and _over_ui(event.position):
				return
			touches[event.index] = event.position
			if touches.size() == 1:
				press_pos = event.position
				drag_moved = false
				multi_touch = false
			else:
				multi_touch = true
				_start_pinch()
		elif touches.has(event.index):
			touches.erase(event.index)
			if touches.is_empty():
				if not drag_moved and not multi_touch:
					_tap_screen(event.position)
			elif touches.size() >= 2:
				_start_pinch()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if not touches.has(event.index):
			return
		var prev: Vector2 = touches[event.index]
		touches[event.index] = event.position
		if touches.size() >= 2:
			_update_pinch()
		else:
			if not drag_moved and event.position.distance_to(press_pos) > DRAG_START:
				drag_moved = true
			if drag_moved:
				_pan(event.position - prev)
		get_viewport().set_input_as_handled()
	# A real mouse (touches also arrive as emulated mouse events, which are skipped here).
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_zoom_at(ZOOM_STEP, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(1.0 / ZOOM_STEP, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_down = true
				press_pos = event.position
				drag_moved = false
			elif mouse_down:
				mouse_down = false
				if not drag_moved:
					_tap_screen(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
				_zoom_at(1.25, _view_size() / 2.0)
			KEY_MINUS, KEY_KP_SUBTRACT:
				_zoom_at(1.0 / 1.25, _view_size() / 2.0)
			KEY_ESCAPE:
				build_panel.visible = false
				dist_panel.visible = false
				sel_flag = null
				sel_building = -1
				remove_pending = null
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if mouse_down and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if not drag_moved and event.position.distance_to(press_pos) > DRAG_START:
				drag_moved = true
			if drag_moved:
				_pan(event.relative)


func _tap_screen(sp: Vector2) -> void:
	if _over_ui(sp):
		return
	if mode != "remove" and _merchant_hit(_screen_to_world(sp)):
		sel_building = merchant.market   # tapping him opens the market's card with his deals
		_sfx("click")
		return
	var p = _to_node(_screen_to_world(sp))
	if _in_bounds(p):
		_tap(p)


func _tap(p: Vector2i) -> void:
	var br = _bridge_at(p)
	if br != null and mode != "remove" and mode != "bridge":   # a tap on a bridge picks it
		sel_building = -1 if sel_building == br.id else br.id
		return
	if mode != "remove" and occ.get(p) == "yard":
		for id in buildings:
			if p in buildings[id].get("yard", []):
				p = buildings[id].pos   # a tap on the yard picks its building
	if mode != "remove" and occ.get(p) == "building":
		_select_building(p)
		return
	sel_building = -1
	match mode:
		"flag":
			if occ.get(p) == "road":
				_split_road(p)
				_sfx("flag", _node_pos(p))
			elif occ.has(p):
				_toast("That spot is taken")
			elif not owned.has(p):
				_toast("Outside your land: build a watchtower")
			else:
				_add_flag(p)
				_sfx("flag", _node_pos(p))
		"road":
			_try_road(p)
		"remove":
			_try_remove(p)
		_:
			if mode in BUILDING_TYPES:
				_try_building(mode, p)


func _try_road(p: Vector2i) -> void:
	if water.has(p):
		if sel_flag == null:
			_toast("Roads cross water on a bridge: tap a flag, then a flag over the water")
		else:
			_toast("Now tap a flag over the water: a bridge goes across")
		return
	if occ.get(p) == "road":
		_split_road(p)   # tapping a road joins it: a flag goes there first
	if not flags.has(p):
		sel_flag = null
		_toast("Tap a flag to start a road")
		return
	if sel_flag == null:
		sel_flag = p
		return
	if sel_flag == p:
		sel_flag = null
		return
	var path = _find_path(sel_flag, p)
	var direct = absi(p.x - sel_flag.x) + absi(p.y - sel_flag.y)
	var too_far = path.size() - 1 > maxi(direct * 2, direct + 4)
	if (path.is_empty() or too_far) and _road_over_water(sel_flag, p, path.size() if not path.is_empty() else 9999):
		pass   # a bridge goes across, with the road to it on each bank
	elif path.is_empty():
		_toast("No free route between those flags")
	elif too_far:
		# Long detours wall things in by accident; make the player choose a closer join.
		_toast("Too far round. Join a closer flag or road")
	else:
		_add_road(path)
		_sfx("road", _node_pos(p))
	sel_flag = null


# Paths over your free land from a, to every tile it can reach. Busy tiles (flags, roads)
# end a path but are not walked through.
func _road_reach(a: Vector2i) -> Dictionary:
	var prev = {a: a}
	var queue = [a]
	var qi = 0
	while qi < queue.size():
		var cur: Vector2i = queue[qi]
		qi += 1
		if cur != a and occ.has(cur):
			continue
		for d in DIRS:
			var n: Vector2i = cur + d
			if _in_bounds(n) and not prev.has(n) and owned.has(n) and not water.has(n):
				prev[n] = cur
				queue.append(n)
	return prev


func _reach_path(prev: Dictionary, e: Vector2i) -> Array:
	var path = [e]
	while path[0] != prev[path[0]]:
		path.push_front(prev[path[0]])
	return path


# A road from flag a to flag b that has to cross water: places a bridge at the best crossing
# and the roads to it on each bank. False (with a toast) if there is no crossing.
func _road_over_water(a: Vector2i, b: Vector2i, plain_len: int) -> bool:
	var from_a = _road_reach(a)
	var from_b = _road_reach(b)
	var direct = absi(b.x - a.x) + absi(b.y - a.y)
	var best = {}
	var best_len = mini(plain_len, maxi(direct * 2, direct + 6) + 1)
	var why = ""
	var seen = {}
	for w in water:
		if occ.get(w, "") != "water":
			continue
		var plan = _bridge_plan(w)
		if plan.has("problem"):
			if plan.problem.begins_with("Both banks") and absi(w.x - a.x) + absi(w.y - a.y) + absi(w.x - b.x) + absi(w.y - b.y) <= direct + 6:
				why = plan.problem
			continue
		if seen.has(plan.span[0]):
			continue
		seen[plan.span[0]] = true
		for ends in [[plan.near, plan.far], [plan.far, plan.near]]:
			if not from_a.has(ends[0]) or not from_b.has(ends[1]):
				continue
			var pa = _reach_path(from_a, ends[0])
			var pb = _reach_path(from_b, ends[1])
			if pa.any(func(t): return t in pb or t == ends[1]) or pb.has(ends[0]):
				continue
			var n = pa.size() + pb.size() + plan.span.size()
			if n < best_len:
				best_len = n
				best = {"plan": plan, "pa": pa, "pb": pb}
	if best.is_empty():
		if why != "":
			_toast(why)
			return true
		return false
	_try_bridge(best.plan.span[0], best.plan)
	for path in [best.pa, best.pb]:
		if path.size() > 1:
			path.reverse()   # from the bank to the flag
			_add_road(path)
	_after_network_change()
	_toast("A bridge goes across the river")
	return true


# Why a building can't go at p (its door flag goes below it), or "" if it can.
func _build_problem(p: Vector2i, type := "") -> String:
	if type == "bridge":
		return _bridge_plan(p).get("problem", "")
	var f = p + Vector2i(0, 1)
	if not _in_bounds(p) or not _in_bounds(f):
		return "No room for the door flag"
	if occ.get(p, "") == "mountain":
		return "Nothing can be built on a mountain"
	if occ.has(p):
		return "That spot is taken"
	if type == "guildhall" and buildings.values().any(func(o): return o.type == "guildhall"):
		return "The guild has its hall already"
	if not owned.has(p) or not owned.has(f):
		return "Outside your land: build a watchtower"
	var waste_mine = MINES.has(type) and type not in HILL_ONLY
	if type in HILL_ONLY and not hills.has(p):
		return "%s goes on the highland hills" % TITLES[type]
	if waste_mine and not wastes.has(p):
		return "Mines go on the rocky wastes"
	if not waste_mine and type != "watchtower" and wastes.has(p):
		return "Only mines go on the rocky wastes"
	if type == "claypit" and not clay.has(p):
		return "The clay pit goes on the clay banks"
	if type == "sandpit" and not sand.has(p):
		return "The sand pit goes on the sand"
	if (occ.has(f) and not flags.has(f) and occ[f] != "road") or water.has(f):
		return "Door spot is blocked"
	# A new door flag needs a free side so a road can reach it.
	if not occ.has(f):
		var open = false
		for d in DIRS:
			var n = f + d
			if n != p and _in_bounds(n) and (not occ.has(n) or occ[n] == "road" or occ[n] == "flag"):
				open = true
		if not open:
			return "The door would be boxed in"
	if type in LARGE and not _yard_blocked(p).is_empty():
		return NO_ROOM
	return ""


# Yard tiles of a large building at p that are not free, owned, open ground.
func _yard_blocked(p: Vector2i) -> Array:
	var bad = []
	for d in YARD:
		var t = p + d
		if not _in_bounds(t) or occ.has(t) or not owned.has(t) or wastes.has(t):
			bad.append(t)
	return bad


func _try_building(type: String, p: Vector2i) -> void:
	if type == "bridge":
		_try_bridge(p)
		return
	var problem = _build_problem(p, type)
	if problem != "":
		_toast(problem)
		if problem == NO_ROOM:   # show which tiles are in the way
			no_room = _yard_blocked(p)
			no_room_t = 2.0
		return
	var f = p + Vector2i(0, 1)
	if occ.get(f) == "road":
		_split_road(f)   # the door flag goes on the road, connecting the building
	var b = _add_building(type, p, false)
	_sfx("place", _node_pos(p))
	if type in AREAS:
		sel_building = b.id   # show the new building's working area straight away


func _select_building(p: Vector2i) -> void:
	for id in buildings:
		var b = buildings[id]
		if b.pos == p:
			if sel_building == id:
				sel_building = -1
				return
			sel_building = id
			return


# The selected building's working area: a tint on the ground, and (on_top) its border and a frame
# round the building, drawn over trees so they stay visible.
func _draw_area(b: Dictionary, on_top: bool) -> void:
	if b.type in AREAS:
		var r = AREAS[b.type]
		var lo = Vector2i(maxi(b.pos.x - r, 0), maxi(b.pos.y - r, 0))
		var hi = Vector2i(mini(b.pos.x + r, GW - 1), mini(b.pos.y + r, GH - 1))
		var rect = Rect2(_node_pos(lo) - Vector2(CELL, CELL) / 2.0, Vector2(hi - lo + Vector2i.ONE) * CELL)
		if on_top:
			draw_rect(rect.grow(-2.0), UI_GOLD, false, 4.0)
		else:
			draw_rect(rect, Color(1.0, 0.88, 0.35, 0.32))
	if on_top:
		_draw_brackets(b)


# Four white corner brackets, outlined dark, around the selected building's picture,
# breathing out a pixel and back.
func _draw_brackets(b: Dictionary) -> void:
	var t: Texture2D = art.tex[b.type]
	var size = t.get_size() * PIX
	var foot = _node_pos(b.pos) + Vector2(0, 14)
	var pos = ((foot - Vector2(size.x / 2.0, size.y)) / PIX).round() * PIX
	var pad = PIX * (3 if fmod(anim_t, 1.2) < 0.6 else 4)
	var box = Rect2(pos, size).grow(pad)
	if b.type == "bridge":   # round its deck, from bank to bank
		box = Rect2(_node_pos(b.span[0]) - Vector2(16, 16), Vector2(32, 32))
		for q in b.span:
			box = box.merge(Rect2(_node_pos(q) - Vector2(16, 16), Vector2(32, 32)))
		box = box.grow(pad)
	var arm = PIX * 5
	var th = PIX
	for layer in 2:
		var col = Color("1a1410") if layer == 0 else Color.WHITE
		var g = th if layer == 0 else 0.0
		for corner in [box.position, Vector2(box.end.x, box.position.y), Vector2(box.position.x, box.end.y), box.end]:
			var dx = 1.0 if corner.x == box.position.x else -1.0
			var dy = 1.0 if corner.y == box.position.y else -1.0
			var o = corner - Vector2(th if dx < 0 else 0.0, th if dy < 0 else 0.0)
			var h = Rect2(Vector2(o.x if dx > 0 else o.x - arm + th, o.y), Vector2(arm, th))
			var v = Rect2(Vector2(o.x, o.y if dy > 0 else o.y - arm + th), Vector2(th, arm))
			draw_rect(h.grow(g), col)
			draw_rect(v.grow(g), col)


# ---------------------------------------------------------------- simulation

# Turns a frame's game-time delta back into real seconds, whatever the game speed.
func _real(delta: float) -> float:
	return delta / maxf(Engine.time_scale, 0.01)


func _process(delta: float) -> void:
	_key_pan(delta)
	no_room_t = maxf(no_room_t - delta, 0.0)
	_grow_saplings(delta)
	for f in fields:
		fields[f].age = minf(fields[f].age + delta, FIELD_TIME)
	_update_buildings(delta)
	_update_sheep(delta)
	_tick_merchant(delta)
	for r in roads:
		_tick_carrier(r, delta)
	dispatch_timer -= delta
	if dispatch_timer <= 0.0:
		dispatch_timer = 0.4
		_dispatch_from_hq()
		_flush_outputs()
	msg_time -= delta
	anim_t += delta
	new_map_pending -= _real(delta)
	work_sfx_wait -= _real(delta)
	if not demo:
		play_time += _real(delta)
	demo_pending -= _real(delta)
	if fixed_seed == -1:
		save_timer -= _real(delta)
		if save_timer <= 0.0:
			save_game()
	_update_wind(_real(delta))
	_update_ambience()
	if remove_pending != null:
		remove_pending.time -= _real(delta)
		if remove_pending.time <= 0.0:
			remove_pending = null
	_update_hud()
	_update_king(_real(delta))
	_update_info()
	queue_redraw()


func _update_hud() -> void:
	zoom_box.visible = not build_panel.visible and not dist_panel.visible and not stores_panel.visible   # out of the way of the menus
	var total = _store_totals()
	var new_good = false
	for g in GOODS:
		stock_labels[g].text = str(total.get(g, 0))
		if stores_panel.visible:
			var sl = stores_labels[g]
			var known = seen.has(g)
			sl[1].text = "%d Stored / %d Made" % [total.get(g, 0), produced.get(g, 0) + demo_given.get(g, 0)] if known else "not found yet"
			sl[2].modulate = Color.WHITE if known else Color(0.3, 0.25, 0.2, 0.7)
		# A good joins the bar the first time the stores hold it (or anyone makes it).
		if not seen.has(g) and (total.get(g, 0) > 0 or produced.get(g, 0) > 0):
			seen[g] = true
			new_good = true
	if new_good:
		_layout()   # the bar may need a second row, and everything below it moves
	msg_label.text = msg if msg_time > 0.0 else ""
	_update_goal()


func _grow_saplings(dt: float) -> void:
	for s in saplings.keys():
		saplings[s] += dt
		if saplings[s] >= GROW_TIME:
			saplings.erase(s)
			occ[s] = "tree"
			trees.append(s)


func _update_buildings(dt: float) -> void:
	cheer_inns = buildings.values().filter(func(o): return o.type == "inn" and o.built and o.get("cheer", 0.0) > 0.0)
	for id in buildings:
		var b = buildings[id]
		if b.hq:
			continue
		if not b.built:
			if not b.constructing:
				var ok = true
				for t in COSTS[b.type]:
					if b.have.get(t, 0) < COSTS[b.type][t]:
						ok = false
				if ok:
					b.constructing = true
					b.timer = BUILD_TIME
			else:
				b.timer -= dt
				_work_sound(b, "hammer", 1.6, dt)
				if b.timer <= 0.0:
					b.constructing = false
					b.built = true
					b.timer = 0.0
					_sfx("built", _node_pos(b.pos))
					if b.type == "watchtower":
						_update_territory()
						_toast("The watchtower claims the land around it")
					elif b.type == "guildhall":
						_found_guild()
					elif b.type == "bridge":
						_open_bridge(b)
			continue
		if WORK_SOUNDS.has(b.type) and b.status == WORK_SOUNDS[b.type][0]:
			_work_sound(b, WORK_SOUNDS[b.type][1], WORK_SOUNDS[b.type][2], dt)
		if not b.get("worker", false):   # the worker needs a tool before starting
			if b.type in OWN_TOOLS:
				b.worker = true
			elif b.stock.get("tools", 0) > 0:
				b.stock.tools -= 1
				b.worker = true
				b.has_tool = true
			else:
				if b.status != "needs tools" and _store_total("tools") == 0:
					_toast("No tools left: a toolmaker makes more")
				b.status = "needs tools"
				_request(b, "tools", 1)
				continue
		var wdt = dt * _cheer_rate(b)   # an inn nearby speeds the work up
		match b.type:
			"woodcutter":
				_tick_woodcutter(b, wdt)
			"coalmine", "ironmine", "granitequarry", "goldmine":
				_tick_mine(b, wdt)
			"sheepfarm":
				_tick_sheepfarm(b, wdt)
			"forester":
				_tick_forester(b, wdt)
			"quarry":
				_tick_quarry(b, wdt)
			"well":
				_tick_well(b, wdt)
			"farm":
				_tick_farm(b, wdt)
			"watchtower":
				b.status = "guarding"
			"storehouse":
				b.status = "storing"
			"guildhall":
				b.status = "founded"
			"bridge":
				b.status = "open"
			"claypit":
				_tick_pit(b, wdt, clay, "clay")
			"sandpit":
				_tick_pit(b, wdt, sand, "sand")
			"inn":
				_tick_inn(b, dt)
			"fisher":
				var wet = false
				for w in water:
					if owned.has(w) and _dist(w, b.pos) <= FISH_RADIUS:
						wet = true
						break
				_tick_gatherer(b, wdt, "fish", FISH_TIME, wet, "no water")
			"hunter":
				var near = 0
				for t in trees:
					if owned.has(t) and _dist(t, b.pos) <= HUNT_RADIUS:
						near += 1
				_tick_gatherer(b, wdt, "meat", HUNT_TIME, near >= HUNT_MIN_TREES, "no forest")
			_:
				if RECIPES.has(b.type):
					_tick_workshop(b, wdt)


# The inn asks for bread and beer and, while it has one of each, serves a round: it uses them
# up and cheers the buildings around it for INN_ROUND seconds.
func _tick_inn(b: Dictionary, dt: float) -> void:
	for g in INN_SERVES:
		_request(b, g, INN_KEEP)
	b.cheer = b.get("cheer", 0.0) - dt
	if b.cheer > 0.0:
		b.status = "cheering"
		return
	b.cheer = 0.0
	if b.stock.get("beer", 0) < 1 or b.stock.get("bread", 0) < 1:
		b.status = "needs beer" if b.stock.get("beer", 0) < 1 else "needs bread"
		return
	for g in INN_SERVES:
		b.stock[g] -= 1
	b.cheer = INN_ROUND
	b.served = b.get("served", 0) + 1
	b.status = "cheering"


# How fast a building works: CHEER_RATE when a serving inn is near, otherwise 1.
func _cheer_rate(b: Dictionary) -> float:
	return CHEER_RATE if _cheered(b) else 1.0


func _cheered(b: Dictionary) -> bool:
	if b.hq or not b.built or b.type in NOT_CHEERED:
		return false
	for inn in cheer_inns:
		if absi(b.pos.x - inn.pos.x) <= INN_RADIUS and absi(b.pos.y - inn.pos.y) <= INN_RADIUS:
			return true
	return false


# The buildings an inn cheers while it serves (or would, once it has bread and beer).
func _inn_reach(inn: Dictionary) -> Array:
	var near = []
	for o in buildings.values():
		if not o.hq and o.built and not o.type in NOT_CHEERED \
				and absi(o.pos.x - inn.pos.x) <= INN_RADIUS and absi(o.pos.y - inn.pos.y) <= INN_RADIUS:
			near.append(o)
	return near


func _tick_woodcutter(b: Dictionary, dt: float) -> void:
	if b.out.size() >= 2:
		b.status = "blocked"
		return
	var tree = _nearest_tree(b.pos, WOOD_RADIUS)
	if tree == null:
		b.status = "no trees"
		return
	b.status = "chopping"
	b.timer += dt
	if b.timer >= CHOP_TIME:
		b.timer = 0.0
		trees.erase(tree)
		occ.erase(tree)
		_sfx("fall", _node_pos(tree))
		_produce(b, "log")


# Plants a sapling on a free spot in range every PLANT_TIME seconds. It leaves the spots
# right next to flags and buildings clear so roads can still reach them.
func _tick_forester(b: Dictionary, dt: float) -> void:
	var near = 0
	for t in trees:
		if _dist(t, b.pos) <= FOREST_RADIUS:
			near += 1
	for s in saplings:
		if _dist(s, b.pos) <= FOREST_RADIUS:
			near += 1
	if near >= FOREST_MAX:
		b.status = "forest full"
		return
	b.status = "planting"
	b.timer += dt
	if b.timer < PLANT_TIME:
		return
	b.timer = 0.0
	var spots = []
	for dx in range(-FOREST_RADIUS, FOREST_RADIUS + 1):
		for dy in range(-FOREST_RADIUS, FOREST_RADIUS + 1):
			var q = b.pos + Vector2i(dx, dy)
			if _in_bounds(q) and owned.has(q) and not occ.has(q) and not wastes.has(q) \
					and not _next_to_structure(q) and not _water_near(q, 1):   # the painted bank spills into the next tile
				spots.append(q)
	if spots.is_empty():
		b.status = "no room"
		return
	var q: Vector2i = spots[randi() % spots.size()]
	saplings[q] = 0.0
	occ[q] = "sapling"


func _next_to_structure(q: Vector2i) -> bool:
	for d in DIRS:
		var kind = occ.get(q + d, "")
		if kind == "flag" or kind == "building":
			return true
	return false


func _produce(b: Dictionary, good: String) -> void:
	b.out.append(good)
	produced[good] = produced.get(good, 0) + 1
	if b.type == "butcher":   # counted apart too, for the butcher's goal
		produced["butchered"] = produced.get("butchered", 0) + 1


# Asks for deliveries so that `keep` of a good are in stock or on their way.
func _request(b: Dictionary, good: String, keep: int) -> void:
	var want = keep - b.stock.get(good, 0) - b.req.get(good, 0) - b.incoming.get(good, 0)
	if want > 0:
		b.req[good] = b.req.get(good, 0) + want


func _tick_workshop(b: Dictionary, dt: float) -> void:
	var rec = RECIPES[b.type]
	for g in rec.in:
		_request(b, g, INPUT_KEEP)
	var alt = ""   # which of the "any" goods this batch uses: the one in most supply
	for g in rec.get("any", []):
		_request(b, g, INPUT_KEEP / 2)
		if b.stock.get(g, 0) > 0 and (alt == "" or b.stock[g] > b.stock[alt]):
			alt = g
	if MAKE_STOCK.has(b.type) and _store_total(rec.out) >= MAKE_STOCK[b.type] and not _goal_wants(rec.out):
		b.status = "store full"   # plenty in store: rest until some is used
		return
	var ready = b.out.size() < 2 and (alt != "" or not rec.has("any"))
	for g in rec.in:
		if b.stock.get(g, 0) < rec.in[g]:
			ready = false
	if not ready:
		b.status = "waiting"
		return
	b.status = "working"
	b.timer += dt
	if b.timer >= rec.time:
		b.timer = 0.0
		for g in rec.in:
			b.stock[g] -= rec.in[g]
		if alt != "":
			b.stock[alt] -= 1
		for i in rec.get("n", 1):
			_produce(b, rec.out)


# Fisher and hunter: one good every `period` seconds while their surroundings allow it.
func _tick_gatherer(b: Dictionary, dt: float, good: String, period: float, ok: bool, problem: String) -> void:
	if b.out.size() >= 2:
		b.status = "blocked"
		return
	if not ok:
		b.status = problem
		return
	b.status = "working"
	b.timer += dt
	if b.timer >= period:
		b.timer = 0.0
		_produce(b, good)


# The clay and sand pits: one load every PIT_TIME seconds while there is clay or sand on your
# land within reach (it never runs out), resting while the stores hold plenty.
func _tick_pit(b: Dictionary, dt: float, ground: Dictionary, good: String) -> void:
	if _store_total(good) >= PIT_STOCK and not _goal_wants(good):
		b.status = "store full"
		return
	var ok = false
	for dy in range(-PIT_RADIUS, PIT_RADIUS + 1):
		for dx in range(-PIT_RADIUS, PIT_RADIUS + 1):
			var q = b.pos + Vector2i(dx, dy)
			if ground.has(q) and owned.has(q):
				ok = true
	_tick_gatherer(b, dt, good, PIT_TIME, ok, "no " + good)


func _tick_well(b: Dictionary, dt: float) -> void:
	if b.out.size() >= 2:
		b.status = "blocked"
		return
	b.status = "working"
	b.timer += dt
	if b.timer >= WELL_TIME:
		b.timer = 0.0
		_produce(b, "water")


func _tick_quarry(b: Dictionary, dt: float) -> void:
	_request(b, "bread", 2)
	_request(b, "rations", 1)
	if b.out.size() >= 2:
		b.status = "blocked"
		return
	var rock = _nearest(rocks.keys(), b.pos, QUARRY_RADIUS)
	if rock == null:
		b.status = "no rocks"
		return
	# Plenty in store: leave the bread for the miners, unless the goal asks for stone.
	if _store_total("stone") >= STONE_STOCK and not _goal_wants("stone"):
		b.status = "store full"
		return
	if not _fed(b, STONE_PER_BREAD):
		return
	b.status = "working"
	b.timer += dt
	if b.timer >= CUT_TIME:
		b.timer = 0.0
		rocks[rock] -= 1
		if rocks[rock] <= 0:
			rocks.erase(rock)
			occ.erase(rock)
		b.food -= 1
		_produce(b, "stone")


# Whether the current goal is to make this good (or it's the demo town, where all should
# work): its makers then keep going past the stock they would usually rest at.
func _goal_wants(good: String) -> bool:
	return demo or (goal_idx < GOALS.size() and GOALS[goal_idx][0] == "make" and GOALS[goal_idx][1] == good)


# Workers who eat as they go (quarry and mines): true when there's food in them, eating a
# loaf or a ration when they need to. `loads` is how many loads one meal lasts.
func _fed(b: Dictionary, loads: int) -> bool:
	if b.food <= 0:
		var meal = "bread" if b.stock.get("bread", 0) > 0 else "rations"
		if b.stock.get(meal, 0) <= 0:
			b.status = "needs food"
			return false
		b.stock[meal] -= 1
		b.food = loads
	return true


# A mine digs the nearest seam of its ore in reach, a load at a time, while it has food.
func _tick_mine(b: Dictionary, dt: float) -> void:
	_request(b, "bread", 2)
	_request(b, "rations", 1)
	if b.out.size() >= 2:
		b.status = "blocked"
		return
	var kind: String = MINES[b.type][0]
	var seams = []
	for o in ores:
		if ores[o].type == kind:
			seams.append(o)
	var seam = _nearest(seams, b.pos, MINE_RADIUS)
	if seam == null:
		b.status = "no ore"
		return
	# Plenty in store: leave the food for the other mine. Not while the goal asks for this ore,
	# though: with no smelter yet, "Mine 10 coal" could never pass MINE_STOCK.
	if _store_total(MINES[b.type][1]) >= MINE_STOCK and not _goal_wants(MINES[b.type][1]):
		b.status = "resting"
		return
	if not _fed(b, ORE_PER_MEAL):
		return
	b.status = "working"
	b.timer += dt
	if b.timer >= MINE_TIME:
		b.timer = 0.0
		ores[seam].left -= 1
		if ores[seam].left <= 0:
			ores.erase(seam)
			occ.erase(seam)
		b.food -= 1
		_produce(b, MINES[b.type][1])


# The sheep farm: wool every WOOL_TIME seconds while its sheep have pasture enough (free
# hill tiles in reach), resting once the stores hold plenty.
func _tick_sheepfarm(b: Dictionary, dt: float) -> void:
	var grass = _pasture(b)
	pastures[b.id] = grass
	if b.out.size() >= 2:
		b.status = "blocked"
		return
	if grass.size() >= SHEEP_PASTURE and _store_total("wool") >= WOOL_STOCK and not _goal_wants("wool") \
			and not _goal_wants("cloth"):
		b.status = "store full"
		return
	_tick_gatherer(b, dt, "wool", WOOL_TIME, grass.size() >= SHEEP_PASTURE, "no pasture")


# The free hill tiles a sheep farm's sheep can graze.
func _pasture(b: Dictionary) -> Array:
	var grass = []
	for dy in range(-SHEEP_RADIUS, SHEEP_RADIUS + 1):
		for dx in range(-SHEEP_RADIUS, SHEEP_RADIUS + 1):
			var q = b.pos + Vector2i(dx, dy)
			if hills.has(q) and not occ.has(q) and _dist(q, b.pos) <= SHEEP_RADIUS:
				grass.append(q)
	return grass


# The sheep wander their farm's pasture: a few steps to a nearby free hill tile, then a
# while grazing. Only for show, so they are not saved.
func _update_sheep(dt: float) -> void:
	for id in sheep.keys():
		if not buildings.has(id):
			sheep.erase(id)
	for id in buildings:
		var b = buildings[id]
		if b.type != "sheepfarm" or not b.built:
			continue
		if not pastures.has(id):
			pastures[id] = _pasture(b)
		var grass: Array = pastures[id]
		var flock: Array = sheep.get(id, [])
		var n = mini(SHEEP_MAX, maxi(1, grass.size() / 3)) if not grass.is_empty() else 0
		while flock.size() < n:
			var at = _node_pos(grass[flock.size() * 5 % grass.size()]) + Vector2(sheep_rng.randf_range(-8, 8), sheep_rng.randf_range(-6, 8))
			flock.append({"at": at, "to": at, "wait": sheep_rng.randf_range(0.5, 4.0), "left": sheep_rng.randf() < 0.5})
		flock.resize(n)
		sheep[id] = flock
		for sh in flock:
			if sh.at.distance_to(sh.to) > 0.5:
				var step = (sh.to - sh.at).normalized() * 9.0 * dt
				if step.length() >= sh.at.distance_to(sh.to):
					sh.at = sh.to
				else:
					sh.at += step
				if absf(step.x) > 0.01:
					sh.left = step.x < 0.0
				continue
			sh.wait -= dt
			if sh.wait > 0.0:
				continue
			# Off to a nearby patch of pasture (or back to it, if its spot was built on).
			var here = _to_node(sh.at)
			var near = grass.filter(func(q): return _dist(q, here) <= 2)
			if near.is_empty():
				near = grass
			var q: Vector2i = near[sheep_rng.randi() % near.size()]
			sh.to = _node_pos(q) + Vector2(sheep_rng.randf_range(-9, 9), sheep_rng.randf_range(-6, 9))
			sh.wait = sheep_rng.randf_range(2.5, 7.0)


# The farmer harvests ripe fields first, otherwise sows new ones (up to FARM_FIELDS).
func _tick_farm(b: Dictionary, dt: float) -> void:
	var own = []
	for f in fields:
		if fields[f].farm == b.id:
			own.append(f)
	var ripe = null
	for f in own:
		if fields[f].age >= FIELD_TIME:
			ripe = f
			break
	if ripe != null and b.out.size() < 2:
		b.status = "working"
		b.timer2 += dt
		if b.timer2 >= HARVEST_TIME:
			b.timer2 = 0.0
			fields.erase(ripe)
			occ.erase(ripe)
			_produce(b, "wheat")
		return
	if own.size() >= FARM_FIELDS:
		b.status = "growing"
		return
	b.timer += dt
	if b.timer < SOW_TIME:
		return
	b.timer = 0.0
	var spots = []
	for dx in range(-FARM_RADIUS, FARM_RADIUS + 1):
		for dy in range(-FARM_RADIUS, FARM_RADIUS + 1):
			var q = b.pos + Vector2i(dx, dy)
			if _in_bounds(q) and owned.has(q) and not occ.has(q) and not wastes.has(q) \
					and not _next_to_structure(q) and not _water_near(q, 1):   # the painted bank spills into the next tile
				spots.append(q)
	if spots.is_empty():
		b.status = "no room" if own.is_empty() else "growing"
		return
	b.status = "sowing"
	var q: Vector2i = spots[randi() % spots.size()]
	fields[q] = {"age": 0.0, "farm": b.id}
	occ[q] = "field"


func _assign(b: Dictionary, t: String) -> void:
	b.req[t] -= 1
	b.incoming[t] = b.incoming.get(t, 0) + 1


func _dispatch_from_hq() -> void:
	var stores = _stores()
	var held = {}   # store id -> goods kept back for earlier buildings whose road is busy
	for s in stores:
		held[s.id] = {}
	# Every open request: a building with none in hand first (so no kind is starved), then
	# the kinds the player puts first, then the order they were built. One turned off gets none.
	var asks = []
	for id in buildings:
		var b = buildings[id]
		if _is_store(b):
			continue
		for t in b.req:
			if b.req[t] > 0:
				var rank = _dist_rank(t, b)
				if rank >= 0:
					# Building sites go in the order they were placed, so scarce stone finishes
					# one before starting the next rather than being spread over them all.
					var none = not b.built or b.stock.get(t, 0) + b.incoming.get(t, 0) == 0
					asks.append([0 if none else 1, rank, id, t])
	asks.sort_custom(func(x, y): return x[0] < y[0] or (x[0] == y[0] and (x[1] < y[1] or (x[1] == y[1] and x[2] < y[2]))))
	var nears = {}   # building id -> the stores it can reach, nearest by road first
	for a in asks:
		var b = buildings[a[2]]
		var t: String = a[3]
		if not nears.has(b.id):
			var near = []
			if stores.size() == 1:
				if _reachable(stores[0].flag, b.flag):
					near = stores
			else:
				var dist_to = _road_dists(b.flag)
				near = stores.filter(func(s): return dist_to.has(s.flag))
				near.sort_custom(func(x, y): return dist_to[x.flag] < dist_to[y.flag])
			nears[b.id] = near
		# A store keeps goods in until there is room on the road they leave by, so one busy
		# road never holds up the others; scarce goods still go out in the order asked.
		for s in nears[b.id]:
			var f = flags[s.flag]
			var r = _first_road(s.flag, b.flag)
			while b.req[t] > 0 and s.stock.get(t, 0) > held[s.id].get(t, 0) \
					and f.goods.filter(func(g): return g.road == r and g.has("hq")).size() < HQ_QUEUE:
				s.stock[t] -= 1
				_assign(b, t)
				_spawn_good(t, b.id, s.flag, true)
		if b.req[t] > 0:
			for s in nears[b.id]:
				if s.stock.get(t, 0) > held[s.id].get(t, 0):
					held[s.id][t] = held[s.id].get(t, 0) + b.req[t]
					break


# The HQ and every finished storehouse: where spare goods are kept and sent out from.
func _stores() -> Array:
	var out = [buildings[hq_id]]
	for id in buildings:
		var b = buildings[id]
		if b.type == "storehouse" and b.built:
			out.append(b)
	return out


func _is_store(b: Dictionary) -> bool:
	return b.hq or (b.type == "storehouse" and b.built)


func _store_totals() -> Dictionary:
	var total = {}
	for s in _stores():
		for t in s.stock:
			total[t] = total.get(t, 0) + s.stock[t]
	return total


func _store_total(t: String) -> int:
	var n = 0
	for s in _stores():
		n += s.stock.get(t, 0)
	return n


# The store nearest by road to a flag, or the HQ if none can be reached.
func _nearest_store(from_flag: Vector2i) -> Dictionary:
	var dist = _road_dists(from_flag)
	var best = buildings[hq_id]
	for s in _stores():
		if dist.has(s.flag) and (not dist.has(best.flag) or dist[s.flag] < dist[best.flag]):
			best = s
	return best


# Where a good should go: first to a building that asked for it and has none at all, then to
# one that has some; within each, the kinds the player's distribution puts first, then the
# nearest by road (going up to STOCK_DETOUR tiles further for each one fewer it has);
# otherwise the nearest store (the HQ or a storehouse).
func _pick_consumer(type: String, from_flag: Vector2i) -> Variant:
	var dist_to = _road_dists(from_flag)
	var best = null
	var best_d = INF
	for id in buildings:
		var b = buildings[id]
		if b.hq or b.req.get(type, 0) <= 0 or not dist_to.has(b.flag):
			continue
		var rank = _dist_rank(type, b)
		if rank < 0:   # the player turned this kind of building off for this good
			continue
		var have = b.stock.get(type, 0) + b.incoming.get(type, 0)
		# One with none in hand comes first whatever its rank, so no kind is starved; among
		# equals the player's order decides, then the walk.
		var d = (100000000.0 if have > 0 else 0.0) + rank * 1000000.0 + dist_to[b.flag] + have * STOCK_DETOUR
		if d < best_d:
			best = b
			best_d = d
	if best != null:
		return best
	for s in _stores():
		if dist_to.has(s.flag) and (best == null or dist_to[s.flag] < dist_to[best.flag]):
			best = s
	return best


# ---------------------------------------------------------------- distribution

# Who wants each good: "build" for building sites, then each kind of building that uses it
# (workshops' inputs and the workers who eat). Only goods more than one kind wants.
func _dist_consumers() -> Dictionary:
	var who = {}
	for t in COSTS:
		for g in COSTS[t]:
			who[g] = ["build"]
	for t in BUILDING_TYPES:
		var wants = []
		if RECIPES.has(t):
			wants.append_array(RECIPES[t]["in"].keys())
			wants.append_array(RECIPES[t].get("any", []))
		if t in EATERS:
			wants.append_array(FOODS)
		if t == "inn":
			wants.append_array(INN_SERVES)
		for g in wants:
			if not who.has(g):
				who[g] = []
			if not t in who[g]:
				who[g].append(t)
	var out = {}
	for g in GOODS:   # in the stock bar's order
		if who.get(g, []).size() >= 2:
			out[g] = who[g]
	return out


# Sets the distribution from a save (or the defaults), keeping only consumers that still
# exist and adding any new ones at the end, turned on.
func _dist_setup(saved: Dictionary) -> void:
	dist_order = {}
	var who = _dist_consumers()
	for g in who:
		var order = []
		for k in DIST_DEFAULT.get(g, []):
			if k in who[g]:
				order.append([k, true])
		for k in who[g]:
			if not order.any(func(e): return e[0] == k):
				order.append([k, true])
		if saved.has(g):
			var kept = []
			for e in saved[g]:
				if e is Array and e.size() == 2 and e[0] in who[g] and not kept.any(func(x): return x[0] == e[0]):
					kept.append([e[0], bool(e[1])])
			for e in order:
				if not kept.any(func(x): return x[0] == e[0]):
					kept.append(e)
			order = kept
		dist_order[g] = order


# Where a building stands in the queue for a good: 0 is served first, -1 means none is sent.
func _dist_rank(good: String, b: Dictionary) -> int:
	if good == "tools":   # not on the distribution screen: the workers in TOOLS_FIRST first
		var i = TOOLS_FIRST.find(b.type)
		return i if i >= 0 else TOOLS_FIRST.size()
	if not dist_order.has(good):
		return 0
	var key = b.type if b.built else "build"
	var order: Array = dist_order[good]
	for i in order.size():
		if order[i][0] == key:
			return i if order[i][1] else -1
	return order.size()


# Moves a consumer one place up the queue for a good.
func _dist_raise(good: String, key: String) -> void:
	var order: Array = dist_order[good]
	if order[0][0] == key:
		_toast("%s: %s first already" % [good.capitalize(), _dist_name(key).to_lower()])
		return
	for i in range(1, order.size()):
		if order[i][0] == key:
			var e = order[i]
			order[i] = order[i - 1]
			order[i - 1] = e
			_toast("%s: %s before %s" % [good.capitalize(), _dist_name(key).to_lower(), _dist_name(order[i][0]).to_lower()])
			break
	_dist_refresh()


# Turns sending a good to a kind of building on or off.
func _dist_toggle(good: String, key: String) -> void:
	for e in dist_order[good]:
		if e[0] == key:
			e[1] = not e[1]
			_toast(("%s: sending to %s again" if e[1] else "%s: none sent to %s") % [good.capitalize(), _dist_name(key).to_lower()])
	_dist_refresh()


func _dist_name(key: String) -> String:
	return "Builders" if key == "build" else TITLES[key]


func _flush_outputs() -> void:
	for id in buildings:
		var b = buildings[id]
		var f = flags[b.flag]
		while not b.out.is_empty() and f.goods.size() < FLAG_CAP:
			var t: String = b.out[0]
			var dest = _pick_consumer(t, b.flag)
			if dest == null:
				break
			b.out.pop_front()
			if not _is_store(dest):
				_assign(dest, t)
			_spawn_good(t, dest.id, b.flag, false, _is_store(dest))


func _spawn_good(type: String, dest_id: int, fpos: Vector2i, from_hq := false, to_store := false) -> void:
	var g = {"type": type, "dest": dest_id, "road": -1}
	if from_hq:
		g.hq = true   # waiting at a store's flag; counted against HQ_QUEUE until picked up
	if to_store:
		g.store = true   # spare, going into store rather than to a building that asked
	_arrive(g, fpos)


func _arrive(g: Dictionary, fpos: Vector2i) -> void:
	var b = buildings[g.dest]
	if b.flag == fpos:
		_deliver(g, b)
		return
	g.road = _first_road(fpos, b.flag)
	flags[fpos].goods.append(g)


func _deliver(g: Dictionary, b: Dictionary) -> void:
	var t = g.type
	if b.hq or g.get("store", false):
		b.stock[t] = b.stock.get(t, 0) + 1
		return
	b.incoming[t] = b.incoming.get(t, 0) - 1
	if b.built:
		b.stock[t] = b.stock.get(t, 0) + 1
	else:
		b.have[t] = b.have.get(t, 0) + 1


# ---------------------------------------------------------------- carriers

func _move(r: Dictionary, goal: float, dt: float) -> bool:
	var step = CARRIER_SPEED * dt
	var d: float = goal - r.t
	if absf(d) <= step:
		r.t = goal
		return true
	r.t += step * signf(d)
	r.dir = signf(d)   # which way along the road he's walking, for facing
	return false


func _end_flag(r: Dictionary) -> Vector2i:
	return r.a if r.target == 0.0 else r.b


# Picks up a waiting good at the carrier's current end; returns true if one was taken.
func _take(r: Dictionary, end_pos: Vector2i) -> bool:
	var goods = flags[end_pos].goods
	for i in goods.size():
		if goods[i].road == r.id:
			r.hand = goods[i]
			r.hand.erase("hq")
			goods.remove_at(i)
			return true
	return false


func _find_work(r: Dictionary) -> bool:
	var last = float(r.path.size() - 1)
	for end in [0, 1]:
		var fpos: Vector2i = r.a if end == 0 else r.b
		for g in flags[fpos].goods:
			if g.road == r.id:
				r.state = "pick"
				r.target = 0.0 if end == 0 else last
				return true
	return false


func _tick_carrier(r: Dictionary, dt: float) -> void:
	r.idle_t = r.get("idle_t", 0.0) + dt if r.state == "idle" else 0.0
	var last = float(r.path.size() - 1)
	match r.state:
		"pick":
			if _move(r, r.target, dt):
				if _take(r, _end_flag(r)):
					r.state = "carry"
					r.target = last - r.target
				else:
					r.state = "return"
		"carry":
			if _move(r, r.target, dt):
				var here = _end_flag(r)
				var g = r.hand
				r.hand = null
				_arrive(g, here)
				if _take(r, here):
					r.target = last - r.target
				else:
					r.state = "return"
		_:
			if _find_work(r):
				return
			if _move(r, last / 2.0, dt):
				r.state = "idle"
			else:
				r.state = "return"


# ---------------------------------------------------------------- drawing

func _path_point(path: Array, t: float) -> Vector2:
	if path.size() < 2:
		return _node_pos(path[0])
	var i = clampi(floori(t), 0, path.size() - 2)
	var frac = t - float(i)
	return _node_pos(path[i]).lerp(_node_pos(path[i + 1]), frac)


# Draws a sprite with its bottom centre at `foot` (world position), snapped to the art pixel grid.
func _spr(name: String, foot: Vector2, flip := false) -> void:
	var t: Texture2D = art.tex[name]
	var size = t.get_size() * PIX
	var pos = ((foot - Vector2(size.x / 2.0, size.y)) / PIX).round() * PIX
	draw_texture_rect(t, Rect2(pos, Vector2(-size.x, size.y) if flip else size), false)


# Like _spr, but the upper part bends `lean` art pixels downwind: the top shifts most, the
# middle less, and the trunk stays put.
func _spr_sway(name: String, foot: Vector2, lean: int) -> void:
	if lean == 0:
		_spr(name, foot)
		return
	var t: Texture2D = art.tex[name]
	var h = int(t.get_size().y)
	var w = t.get_size().x
	var pos = ((foot - Vector2(w * PIX / 2.0, h * PIX)) / PIX).round() * PIX
	# Rows [0, a) shift `lean`, rows [a, b) shift lean - 1, the rest stay.
	var a = int(h * (0.35 if lean > 1 else 0.6))
	var b = int(h * 0.65) if lean > 1 else a
	var bands = [[0, a, lean], [a, b, lean - 1], [b, h, 0]]
	for band in bands:
		if band[1] <= band[0]:
			continue
		var src = Rect2(0, band[0], w, band[1] - band[0])
		var dst = Rect2(pos + Vector2(band[2] * PIX, band[0] * PIX), src.size * PIX)
		draw_texture_rect_region(t, dst, src)


# Map text centred on world point `at`, drawn at screen scale on whole screen pixels
# whatever the zoom, so the pixel font stays crisp.
func _label(text: String, at: Vector2, col: Color) -> void:
	var sp = _world_to_screen(at).round()
	draw_set_transform(_screen_to_world(sp), 0.0, Vector2.ONE / cam.zoom)
	draw_string_outline(font_bold, Vector2(-100, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, 16, 4, UI_DARK)
	draw_string(font_bold, Vector2(-100, 0), text, HORIZONTAL_ALIGNMENT_CENTER, 200, 16, col)
	draw_set_transform(Vector2.ZERO)


func _bar(center: Vector2, frac: float) -> void:
	var r = Rect2((center - Vector2(15, 3)).round(), Vector2(30, 6))
	draw_rect(r, UI_DARK)
	draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(26.0 * clampf(frac, 0.0, 1.0), 2)).abs(), UI_GOLD)


# The ground lives on its own canvas items under everything else, so its animating shader
# touches only the grass and water.
func _make_ground_layer() -> void:
	var rs = RenderingServer
	var map_rect = Rect2(ORIGIN - Vector2(CELL, CELL) / 2.0, Vector2(GW, GH) * CELL)
	var border = rs.canvas_item_create()
	rs.canvas_item_set_parent(border, get_canvas_item())
	rs.canvas_item_set_draw_behind_parent(border, true)
	rs.canvas_item_add_rect(border, map_rect.grow(4.0), Color("0f1c12"))
	var ground = rs.canvas_item_create()
	rs.canvas_item_set_parent(ground, get_canvas_item())
	rs.canvas_item_set_draw_behind_parent(ground, true)
	rs.canvas_item_set_default_texture_filter(ground, RenderingServer.CANVAS_ITEM_TEXTURE_FILTER_NEAREST)
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = Shader.new()
	ground_mat.shader.code = art.ground_shader_code()
	# The shader's work depends only on the art pixel, so it is done at the art's own size
	# off screen and the result is scaled up: far less work on high-resolution phones. Only
	# the part of the map in view is done (see _update_ground_view), so a big map costs no more.
	ground_vp = SubViewport.new()
	ground_vp.size = Vector2i(64, 64)   # grows to fit the view
	ground_vp.transparent_bg = true
	ground_vp.disable_3d = true
	ground_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	ground_src = TextureRect.new()
	ground_src.texture = ground_tex
	ground_src.size = ground_tex.get_size()
	ground_src.material = ground_mat
	ground_vp.add_child(ground_src)
	add_child(ground_vp)
	ground_items = [border, ground]
	ground_shown = Rect2i()


# Lays the ground's off-screen view over the part of the map on screen, with a margin, and
# redraws it: when `wind` asks (every other frame), or at once if the camera has moved past
# what was last drawn. The whole ground image stays in the shader's hands (its UVs are the
# map's), it is just moved so that only the pixels in view land in the off-screen view.
func _update_ground_view(wind: bool) -> void:
	if ground_vp == null:
		return
	var full = Rect2i(Vector2i.ZERO, ground_tex.get_size())
	var map_pos = ORIGIN - Vector2(CELL, CELL) / 2.0
	var v = _view_rect()
	var want = Rect2i(Vector2i(((v.position - map_pos) / PIX).floor()) - Vector2i(2, 2),
			Vector2i((v.size / PIX).ceil()) + Vector2i(4, 4)).intersection(full)
	if not wind and (want.size == Vector2i.ZERO or ground_shown.encloses(want)):
		return
	var need = want.size + Vector2i(48, 48)   # some room to pan before it must be redrawn
	if need.x > ground_vp.size.x or need.y > ground_vp.size.y:   # it only grows, so it isn't remade as you pan
		ground_vp.size = Vector2i(mini(maxi(need.x, ground_vp.size.x) + 63 & ~63, full.size.x),
				mini(maxi(need.y, ground_vp.size.y) + 63 & ~63, full.size.y))
	var size = Vector2i(mini(ground_vp.size.x, full.size.x), mini(ground_vp.size.y, full.size.y))
	var mid = want.get_center()
	var at = Vector2i(clampi(mid.x - size.x / 2, 0, full.size.x - size.x), clampi(mid.y - size.y / 2, 0, full.size.y - size.y))
	ground_shown = Rect2i(at, size)
	ground_src.position = -Vector2(at)
	var ci = ground_items[1]
	RenderingServer.canvas_item_clear(ci)
	RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(map_pos + Vector2(at) * PIX, Vector2(size) * PIX),
			ground_vp.get_texture().get_rid(), Rect2(Vector2.ZERO, Vector2(size)))
	ground_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	var map_rect = Rect2(ORIGIN - Vector2(CELL, CELL) / 2.0, Vector2(GW, GH) * CELL)
	for f in fields:
		var age = fields[f].age
		var stage = 0 if age < FIELD_TIME * 0.25 else (1 if age < FIELD_TIME else 2)
		draw_texture_rect(art.tex["field%d" % stage], Rect2(_node_pos(f) - Vector2(16, 16), Vector2(32, 32)), false)
	draw_texture_rect(road_tex, map_rect, false)
	for id in buildings:   # bridges lie flat on the water, under everything that crosses them
		if buildings[id].type == "bridge":
			_draw_bridge(buildings[id])
	if buildings.has(sel_building):
		_draw_area(buildings[sel_building], false)
	if sel_flag != null:
		var c = _node_pos(sel_flag)
		var pulse = 2.0 * (int(anim_t * 4.0) % 2)
		draw_texture_rect(art.tex["cursor"], Rect2(c - Vector2(16 + pulse, 16 + pulse), Vector2(32 + 2 * pulse, 32 + 2 * pulse)), false)

	# Everything standing on the map that is in view, drawn back to front. Each gets one number
	# to sort by (its depth, then kind, then x, with its index in the low bits), so the sort is
	# a fast built-in one and things that tie never swap places from frame to frame.
	var view = _view_rect().grow(96.0)
	var items = []
	var keys = PackedFloat64Array()
	var add = func(at: Vector2, depth: float, kind: int, what) -> void:
		if view.has_point(at):
			keys.append(((floorf(depth * 4.0 + 400.0) * 8.0 + kind) * 4096.0 + clampf(floorf(at.x + 200.0), 0.0, 4095.0)) * 8192.0 + items.size())
			items.append([depth, kind, what])
	for t in trees:
		var tp = _node_pos(t)
		add.call(tp, tp.y + 12.0, 0, t)
	for sp in saplings:
		var spp = _node_pos(sp)
		add.call(spp, spp.y + 10.0, 1, sp)
	for rk in rocks:
		var rp = _node_pos(rk)
		add.call(rp, rp.y + 10.0, 5, rk)
	for o in ores:
		var op = _node_pos(o)
		add.call(op, op.y + 10.0, 6, o)
	for m in mountains:   # sorted by the front edge of the footprint, placed by its middle
		var mf = _mountain_foot(m.pos, m.size)
		add.call(mf - Vector2(0, art.imgs[m.sprite].get_height()), mf.y, 5, m)
	for id in sheep:
		for sh in sheep[id]:
			add.call(sh.at, sh.at.y, 4, sh)
	for id in buildings:
		if buildings[id].type == "bridge":
			continue
		var bp = _node_pos(buildings[id].pos)
		add.call(bp, bp.y + 14.0, 2, buildings[id])
	for fp in flags:
		var fpp = _node_pos(fp)
		add.call(fpp, fpp.y + 2.0, 3, fp)
	for r in roads:
		var rp2 = _path_point(r.path, r.t)
		add.call(rp2, rp2.y + 3.0, 4, r)
	for pp in posts:
		add.call(pp, pp.y, 7, pp)
	if merchant.state != "away":
		var mf = _merchant_foot()
		add.call(mf, mf.y, 4, merchant)   # drawn like a carrier, in among the buildings
	keys.sort()
	var order = []
	for k in keys:
		order.append(items[int(fmod(k, 8192.0))])
	items = order
	for it in items:
		match it[1]:
			0:
				var p = _node_pos(it[2])
				_spr("shadow_s", p + Vector2(0, 14))
				# Each spot always gets the same one of the five tall or five round designs.
				var v = art._hash(it[2].x * 7 + 3, it[2].y * 11 + 5) % 5
				var kind = "tree_pine" if art._hash(it[2].x, it[2].y) % 3 == 0 else "tree_round"
				_spr_sway(kind + ("" if v == 0 else str(v)), p + Vector2(0, 12), _lean(it[2]))
			1:
				var stage = mini(2, int(saplings[it[2]] / GROW_TIME * 3.0))
				_spr_sway("sapling%d" % stage, _node_pos(it[2]) + Vector2(0, 10), mini(1, _lean(it[2])))
			2:
				_draw_building(it[2])
			3:
				_draw_flag(it[2])
			4:
				if is_same(it[2], merchant):
					_draw_merchant()
				elif it[2].has("wait"):   # a sheep: walking, or grazing with its head down
					var sh = it[2]
					var name = "sheep_walk%d" % (int(anim_t * 5.0) % 2) if sh.at.distance_to(sh.to) > 0.5 else \
							("sheep_graze" if fmod(sh.wait, 3.0) > 0.8 else "sheep_walk0")
					_spr("shadow_xs", sh.at + Vector2(0, 1))
					_spr(name, sh.at, sh.left)
				else:
					_draw_carrier(it[2])
			5:
				if it[2] is Dictionary:   # a mountain
					_spr(it[2].sprite, _mountain_foot(it[2].pos, it[2].size))
					continue
				var p = _node_pos(it[2])
				_spr("shadow_s", p + Vector2(0, 11))
				var rv = art._hash(it[2].x * 5 + 1, it[2].y * 3 + 7) % 4
				_spr(("rock_big" if rocks[it[2]] > STONE_PER_ROCK / 3 else "rock_small") + ("" if rv == 0 else str(rv)), p + Vector2(0, 10))
			6:   # an ore boulder, worn down to a small one as it is mined
				var p = _node_pos(it[2])
				var h = art._hash(it[2].x * 13 + 1, it[2].y * 17 + 3)
				_spr("shadow_s", p + Vector2(0, 10))
				_spr("ore_%s%s%d" % [ores[it[2]].type, "" if ores[it[2]].left > ORE_PER_SEAM / 3 else "_low", h % 2], p + Vector2(0, 10), h / 2 % 2 == 0)
			7:   # a fence post on the border
				_spr("post", it[2])

	_draw_leaves()
	_draw_dust()
	_draw_streaks()
	_draw_cheer()
	if remove_pending != null:
		var tiles = []
		match remove_pending.kind:
			"building":
				tiles = buildings[remove_pending.key].get("span", [buildings[remove_pending.key].pos])
			"flag":
				tiles = [remove_pending.key]
			"road":
				tiles = roads[remove_pending.key].path.slice(1, -1)
		for t in tiles:
			var tall = 24.0 if remove_pending.kind == "building" else 0.0   # cover the building, not just its tile
			draw_rect(Rect2(_node_pos(t) - Vector2(16, 16 + tall), Vector2(32, 32 + tall)), Color(0.85, 0.2, 0.15, 0.4))
			draw_texture_rect(art.tex["cursor_red"], Rect2(_node_pos(t) - Vector2(16, 16), Vector2(32, 32)), false)
	if no_room_t > 0.0:
		for t in no_room:
			draw_rect(Rect2(_node_pos(t) - Vector2(16, 16), Vector2(32, 32)), Color(0.85, 0.2, 0.15, 0.35 * minf(no_room_t, 1.0)))
			draw_texture_rect(art.tex["cursor_red"], Rect2(_node_pos(t) - Vector2(16, 16), Vector2(32, 32)), false)
	if buildings.has(sel_building):
		_draw_area(buildings[sel_building], true)
	for id in buildings:
		var b = buildings[id]
		if b.built and b.status in STATUS_SHOWN:
			_label(b.status, _node_pos(b.pos) + Vector2(0, -38), Color("ffb0a0"))


# A note drifts up over each building an inn is cheering every CHEER_EVERY seconds, each on
# its own beat, swaying a little and fading as it rises.
func _draw_cheer() -> void:
	if cheer_inns.is_empty():
		return
	var view = _view_rect().grow(64.0)
	for id in buildings:
		var b = buildings[id]
		if b.status in STATUS_SHOWN or b.status in ["resting", "blocked", "forest full"] or not _cheered(b):
			continue
		var p = _node_pos(b.pos)
		if not view.has_point(p):
			continue
		var beat = anim_t + float(art._hash(b.pos.x, b.pos.y) % 50) * 0.1
		var t = fmod(beat, CHEER_EVERY)
		if t >= CHEER_RISE:
			continue
		var rise = t / CHEER_RISE
		var name = "cheer_notes" if art._hash(b.pos.x + int(beat / CHEER_EVERY), b.pos.y) % 3 == 0 else "cheer_note"
		var tex: Texture2D = art.tex[name]
		var roof = p.y + 14.0 - art.tex[b.type].get_height() * PIX
		var foot = Vector2(p.x + float(art._hash(b.pos.y, b.pos.x) % 3 - 1) * 8.0 + sin(rise * 6.0) * 3.0, roof + 8.0 - rise * 18.0)
		var size = tex.get_size() * PIX
		var pos = ((foot - Vector2(size.x / 2.0, size.y)) / PIX).round() * PIX
		draw_texture_rect(tex, Rect2(pos, size), false, Color(1, 1, 1, 1.0 - rise * rise))


# The part of the world on screen: where the camera is now, and what was last shown (the
# camera catches up a frame later), so nothing pops in at the edges while panning.
func _view_rect() -> Rect2:
	var now = Rect2(_screen_to_world(Vector2.ZERO), _view_size() / cam.zoom)
	var shown = get_viewport().get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, _view_size())
	return now.merge(shown)


func _draw_building(b: Dictionary) -> void:
	var p = _node_pos(b.pos)
	var foot = p + Vector2(0, 14)
	if b.built:
		if b.type == "sawmill":   # the water wheel turns while it saws
			_spr("sawmill_turn%d" % (int(anim_t * 6.0) % 4 if b.status == "working" else 0), foot)
			return
		_spr(b.type, foot)
		if b.hq or b.type == "watchtower":   # the flag flaps like the road flags, from the keep or the tower's peak
			var t: Texture2D = art.tex[b.type]
			var at: Vector2 = art.HQ_FLAG_AT if b.hq else art.WATCH_FLAG_AT
			var top_left = ((foot - Vector2(t.get_width() * PIX / 2.0, t.get_height() * PIX)) / PIX).round() * PIX
			var pole = top_left + Vector2(floorf(at.x), at.y + 2.0) * PIX
			var frame = int(anim_t * 2.5 + b.pos.x * 0.7) % 2
			draw_texture_rect(art.tex["flag%d" % frame], Rect2(pole - Vector2(0, 9 * PIX), Vector2(14, 20)), false)
		if b.type == "mill":
			var frame = int(anim_t * 6.0) % 4 if b.status == "working" else 0
			_spr("mill_sails%d" % frame, foot)
		if b.type == "pigfarm":
			_draw_pen(b, foot)
		if b.type == "inn" and b.get("cheer", 0.0) > 0.0:   # drinkers on the bench while it serves
			var seq = [0, 0, 1, 0, 0, 2, 2, 0, 3, 0]
			_spr("inn_drinkers%d" % seq[int(anim_t * 1.3 + b.id * 0.7) % seq.size()], foot)
		return
	# Under construction: the building rises out of its scaffold.
	var t: Texture2D = art.tex[b.type]
	var frac = 0.0
	if b.constructing:
		frac = 1.0 - b.timer / BUILD_TIME
	var h = int(round(t.get_height() * frac))
	if h > 0:
		var size = Vector2(t.get_width(), h) * PIX
		var pos = ((foot - Vector2(size.x / 2.0, size.y)) / PIX).round() * PIX
		draw_texture_rect_region(t, Rect2(pos, size), Rect2(0, t.get_height() - h, t.get_width(), h))
	_spr("scaffold", foot)
	var got = 0
	var need = 0
	for k in COSTS[b.type]:
		got += mini(b.have.get(k, 0), COSTS[b.type][k])
		need += COSTS[b.type][k]
	_bar(p + Vector2(0, -40), (0.5 + 0.5 * frac) if b.constructing else 0.5 * float(got) / float(need))


# A bridge: a plank deck on posts across the water, its planks running from bank to bank.
# While it is built its posts stand in the water first, then the deck is laid from the near
# bank across as the work goes on.
func _draw_bridge(b: Dictionary) -> void:
	var across = b.span.size() == 1 or b.span[1].y == b.span[0].y   # runs left to right
	var frac = 1.0
	if not b.built:
		frac = (1.0 - b.timer / BUILD_TIME) if b.constructing else 0.0
	var laid = int(floor(frac * b.span.size() + 0.001))
	for i in b.span.size():
		var c = _node_pos(b.span[i])
		var piece = ("bridge_h" if across else "bridge_v") if i < laid else ("bridge_posts_h" if across else "bridge_posts_v")
		var t: Texture2D = art.tex[piece]
		var size = t.get_size() * PIX
		draw_texture_rect(t, Rect2(c - size / 2.0, size), false)
	if not b.built:   # the stones and planks brought so far, piled on the near bank
		var got = 0
		var need = 0
		for k in COSTS[b.type]:
			got += mini(b.have.get(k, 0), COSTS[b.type][k])
			need += COSTS[b.type][k]
		var mid = (_node_pos(b.span[0]) + _node_pos(b.span[-1])) / 2.0
		_bar(mid + Vector2(0, -26), (0.5 + 0.5 * frac) if b.constructing else 0.5 * float(got) / float(need))


# The bridge whose span covers p, or null.
func _bridge_at(p: Vector2i) -> Variant:
	if not water.has(p) or occ.get(p, "") == "water":
		return null
	for id in buildings:
		if buildings[id].type == "bridge" and p in buildings[id].span:
			return buildings[id]
	return null


# Where a bridge would go if the water at p is tapped: straight across the water, left to right
# or top to bottom (the shorter), at most BRIDGE_MAX tiles, from your land on one bank to your
# land on the other. Returns {span (water tiles, near end first), near, far (the bank tiles)},
# or {problem}.
func _bridge_plan(p: Vector2i) -> Dictionary:
	if not water.has(p):
		return {"problem": "Tap the water where the bridge should cross"}
	if occ.get(p, "") != "water":
		return {"problem": "A bridge crosses here already"}
	var best = {}
	var why = "Too wide to bridge here: try where it is narrower"
	for axis in [Vector2i(1, 0), Vector2i(0, 1)]:
		var span = [p]
		while water.has(span[0] - axis) and occ.get(span[0] - axis, "") == "water":
			span.push_front(span[0] - axis)
		while water.has(span[-1] + axis) and occ.get(span[-1] + axis, "") == "water":
			span.append(span[-1] + axis)
		var ends = [span[0] - axis, span[-1] + axis]
		if span.size() > BRIDGE_MAX:
			continue
		if not ends.all(func(e): return _in_bounds(e)):
			why = "A bridge needs land on both banks"
			continue
		if ends.any(func(e): return water.has(e)):
			why = "A bridge crosses here already"
			continue
		if not ends.all(func(e): return owned.has(e)):
			why = "Both banks must be your land: build a watchtower"
			continue
		if not ends.all(func(e): return not occ.has(e) or flags.has(e) or occ[e] == "road"):
			why = "The banks are blocked at each end"
			continue
		if not best.is_empty() and span.size() >= best.span.size():
			continue
		# The near end is the one closer to the castle, where the builders bring the goods.
		if Vector2(ends[1]).distance_to(Vector2(HQ_POS)) < Vector2(ends[0]).distance_to(Vector2(HQ_POS)):
			span.reverse()
			ends.reverse()
		best = {"span": span, "near": ends[0], "far": ends[1]}
	if best.is_empty():
		return {"problem": why}
	return best


func _try_bridge(p: Vector2i, plan := {}) -> void:
	if plan.is_empty():
		plan = _bridge_plan(p)
	if plan.has("problem"):
		_toast(plan.problem)
		return
	for e in [plan.near, plan.far]:   # a flag on each bank (on a road, it splits it)
		if occ.get(e) == "road":
			_split_road(e)
		elif not flags.has(e):
			_add_flag(e)
	var b = _add_building("bridge", plan.span[0], false, plan.near)
	b.span = plan.span
	b.far = plan.far
	for t in plan.span:
		occ[t] = "building"
	_after_network_change()
	_sfx("place", _node_pos(p))
	sel_building = b.id


# A finished bridge carries a road from bank to bank.
func _open_bridge(b: Dictionary) -> void:
	for t in b.span:
		occ[t] = "bridge"
	if not flags.has(b.far) and not occ.has(b.far):
		_add_flag(b.far)
	if flags.has(b.flag) and flags.has(b.far):
		_add_road([b.flag] + b.span + [b.far])
		_after_network_change()
	_update_territory()   # and claims a foothold on the far bank
	_toast("The bridge is open: a road crosses the river")


# The pigs in the pig farm's pen: a sow, plus one more for each lot of wheat and water in
# stock (the pigs being fattened), up to three. Each keeps to its own part of the mud,
# ambling from spot to spot and stopping a while to root about; one leaves the pen as each
# pig is sent off.
func _draw_pen(b: Dictionary, foot: Vector2) -> void:
	var t: Texture2D = art.tex["pigfarm"]
	var top_left = ((foot - Vector2(t.get_width() * PIX / 2.0, t.get_height() * PIX)) / PIX).round() * PIX
	var pen: Rect2i = art.PEN
	var n = clampi(1 + mini(b.stock.get("wheat", 0), b.stock.get("water", 0)), 1, 3)
	var pigs = []
	for i in n:
		var k = b.id * 31 + i * 7
		# The sow at the back on the left, the next pig at the front on the right, the piglet
		# anywhere in between: [first x, how far it roams, y].
		var strip = [[0, 6, 1], [pen.size.x - 6, 6, 8], [0, pen.size.x, 4]][i]
		var at = anim_t / (4.0 + i * 1.3) + i * 0.37 + b.id * 0.13   # one leg of its amble per unit
		var leg = int(floorf(at))
		var spot = func(j: int) -> Vector2:
			return Vector2(pen.position.x + strip[0] + art._hash(k, j) % (strip[1] + 1), pen.position.y + strip[2] - art._hash(k + 1, j) % 2)
		var a: Vector2 = spot.call(leg)
		var c: Vector2 = spot.call(leg + 1)
		var walk = clampf((at - leg - 0.5) / 0.5, 0.0, 1.0)   # rests for the first half of each leg
		var p = a.lerp(c, walk * walk * (3.0 - 2.0 * walk)).round()
		var moving = walk > 0.0 and walk < 1.0 and a != c
		var name = ("pig_walk%d" if i < 2 else "piglet_walk%d") % (int(anim_t * 5.0) % 2 if moving else 0)
		# Faces the way it is going; standing still, it turns round now and then.
		var left = c.x < a.x if a.x != c.x else art._hash(k + 2, leg) % 2 == 0
		pigs.append([p.y, name, left, top_left + (p + Vector2(0.5, 1.0)) * PIX])
	pigs.sort_custom(func(x, y): return x[0] < y[0])
	for pg in pigs:
		_spr(pg[1], pg[3], pg[2])
	_spr("pigfarm_fence", foot)


func _draw_flag(fp: Vector2i) -> void:
	var p = _node_pos(fp)
	var frame = int(anim_t * 2.5 + fp.x * 0.7 + fp.y * 0.3) % 2
	# The pole stands in the middle of the road, its foot just below the centre line.
	# Goods are drawn back to front: those behind the pole's foot first, then the flag, then
	# those in front of it, so nearer goods overlap further ones and the pole stands among them.
	var goods = flags[fp].goods
	var order = range(mini(goods.size(), GOOD_SLOTS.size()))
	order.sort_custom(func(a, b): return GOOD_SLOTS[a].y < GOOD_SLOTS[b].y)
	for i in order:
		if GOOD_SLOTS[i].y <= 2.0:
			_spr(goods[i].type + "_c", p + GOOD_SLOTS[i])
	draw_texture_rect(art.tex["flag%d" % frame], Rect2(p + Vector2(-2, -18), Vector2(14, 20)), false)
	for i in order:
		if GOOD_SLOTS[i].y > 2.0:
			_spr(goods[i].type + "_c", p + GOOD_SLOTS[i])


func _draw_carrier(r: Dictionary) -> void:
	var p = _path_point(r.path, r.t)
	var moving = r.state != "idle"
	var frame = int(r.t * 4.0) % 2 if moving else 1
	var foot = p + Vector2(0, 3)   # feet just below the road's centre line, like the flags
	if moving:   # he faces the way he walks; going straight up or down he keeps his last facing
		var dir: float = r.get("dir", 1.0)
		var dx = (_path_point(r.path, r.t + 0.05 * dir).x - _path_point(r.path, r.t - 0.05 * dir).x)
		if absf(dx) > 0.5:
			r.left = dx < 0.0
	var left: bool = r.get("left", false)
	_spr("shadow_xs", foot + Vector2(0, 1))
	if r.hand != null:
		_spr("carry%d" % frame, foot, left)
		_spr(r.hand.type + "_c", foot + Vector2(0, -22))
	elif moving:
		_spr("carrier%d" % frame, foot, left)
	else:
		_draw_resting(r, foot)


# A carrier with nothing to do breathes for a moment, stretches, then sits down and
# looks about now and then until the next job.
func _draw_resting(r: Dictionary, foot: Vector2) -> void:
	var t: float = r.get("idle_t", 0.0)
	var phase = r.id * 1.7
	if t < 2.5:
		_spr("rest_breath" if fmod(anim_t + phase, 1.6) < 0.8 else "carrier1", foot, r.get("left", false))
	elif t < 3.3:
		_spr("rest_stretch", foot, r.get("left", false))
	else:
		var look = fmod(t + phase, 7.0)
		if look > 5.0 and look < 6.4:   # glances one way, then the other
			_spr("rest_look", foot, look > 5.7)
		else:
			_spr("rest_sit", foot)


# ---------------------------------------------------------------- wind

# The same gust field the ground shader uses, at a tile's centre.
func _gust(p: Vector2i) -> float:
	var t = Vector2(p) * Art.TILE + Vector2(8, 8)
	var n = 0.62 * _vnoise(t * 0.018 - Vector2(0.27, 0.07) * wind_t) + 0.38 * _vnoise(t * 0.043 - Vector2(0.9, -0.2) * wind_t + Vector2(17.0, 5.0))
	return (n - 0.5) * 4.0


func _lattice(p: Vector2) -> float:
	var a = Vector3(fposmod(p.x * 0.1031, 1.0), fposmod(p.y * 0.1031, 1.0), fposmod(p.x * 0.1031, 1.0))
	a += Vector3.ONE * a.dot(Vector3(a.y, a.z, a.x) + Vector3.ONE * 33.33)
	return fposmod((a.x + a.y) * a.z, 1.0)


func _vnoise(q: Vector2) -> float:
	var i = q.floor()
	var f = q - i
	var u = f * f * (Vector2(3, 3) - 2.0 * f)
	return lerpf(lerpf(_lattice(i), _lattice(i + Vector2(1, 0)), u.x), lerpf(_lattice(i + Vector2(0, 1)), _lattice(i + Vector2(1, 1)), u.x), u.y)


func _lean(p: Vector2i) -> int:
	var g = _gust(p)
	return 2 if g > 0.85 else (1 if g > 0.35 else 0)


func _update_wind(dt: float) -> void:
	ground_tick += 1
	_update_ground_view(ground_tick % 2 == 0)   # the wind moves slowly: half the frames is plenty
	wind_t += dt
	if ground_mat != null:
		ground_mat.set_shader_parameter("wind_t", wind_t)
	for l in leaves:
		l.life -= dt
		l.pos += l.vel * dt + Vector2(sin(wind_t * 3.0 + l.phase) * 10.0 * dt, 0)
	leaves = leaves.filter(func(l): return l.life > 0.0)
	# Strong gusts shake a leaf now and then from broadleaf trees in view.
	var vs = _view_size() / cam.zoom
	var view = Rect2(cam.position - vs / 2.0, vs).grow(32.0)
	_update_streaks(dt, view)
	_update_dust(dt, view)
	if trees.is_empty() or leaves.size() >= 50 or leaf_rng.randf() > dt * 20.0:
		return
	for attempt in 6:
		var tp: Vector2i = trees[leaf_rng.randi() % trees.size()]
		if art._hash(tp.x, tp.y) % 3 == 0 or _gust(tp) < 0.7 or not view.has_point(_node_pos(tp)):
			continue
		var cols = [Color("3f8a3c"), Color("6db85a"), Color("2f6b34")]
		leaves.append({
			"pos": _node_pos(tp) + Vector2(leaf_rng.randf_range(-10, 10), leaf_rng.randf_range(-26, -10)),
			"vel": Vector2(leaf_rng.randf_range(14, 24), leaf_rng.randf_range(8, 14)),
			"life": leaf_rng.randf_range(2.0, 3.2), "phase": leaf_rng.randf() * TAU,
			"col": cols[leaf_rng.randi() % cols.size()],
		})
		return


# Dust: strong gusts lift little puffs of grit off the wastes, which skim along low and fast
# with the wind and thin out.
func _update_dust(dt: float, view: Rect2) -> void:
	for d in dust:
		d.life -= dt
		d.pos += d.vel * dt + Vector2(0, sin(wind_t * 6.0 + d.phase) * 6.0 * dt)
		d.vel.x = maxf(d.vel.x - 6.0 * dt, 20.0)
	dust = dust.filter(func(d): return d.life > 0.0)
	if waste_tiles.is_empty() or dust.size() >= 60 or leaf_rng.randf() > dt * 6.0:
		return
	var cols = [Color("f4ead2"), Color("e6d8b6"), Color("d4c39e")]
	for attempt in 8:
		var tp: Vector2i = waste_tiles[leaf_rng.randi() % waste_tiles.size()]
		var at = _node_pos(tp) + Vector2(leaf_rng.randf_range(-14, 14), leaf_rng.randf_range(-10, 12))
		if _gust(tp) < 0.75 or not view.has_point(at):
			continue
		# A puff: a faint cloud that spreads as it goes, and a few specks lifting with it.
		dust.append({"pos": at, "vel": Vector2(leaf_rng.randf_range(40, 55), -3.0), "life": 1.6, "max": 1.6,
			"phase": 0.0, "col": cols[1], "cloud": true})
		for i in leaf_rng.randi_range(4, 8):
			var life = leaf_rng.randf_range(0.9, 1.8)
			dust.append({
				"pos": at + Vector2(leaf_rng.randf_range(-6, 6), leaf_rng.randf_range(-3, 3)),
				"vel": Vector2(leaf_rng.randf_range(45, 75), leaf_rng.randf_range(-7, 2)),
				"life": life, "max": life, "phase": leaf_rng.randf() * TAU,
				"col": cols[leaf_rng.randi() % cols.size()], "cloud": false,
			})
		return


func _draw_dust() -> void:
	for d in dust:
		var c: Color = d.col
		var f = d.life / d.max
		c.a = 0.85 * minf(1.0, minf(f * 3.0, (1.0 - f) * 8.0))
		var p = (d.pos / PIX).round() * PIX
		if d.cloud:   # a soft blob, growing and thinning as it blows away
			var s = roundf(lerpf(3.0, 7.0, 1.0 - f))
			c.a *= 0.3
			draw_rect(Rect2(p - Vector2(s, s * 0.5).round() * PIX * 0.5, Vector2(s, maxf(2.0, roundf(s * 0.5))) * PIX), c)
			draw_rect(Rect2(p - Vector2(s - 2.0, s * 0.5 + 1.0).round() * PIX * 0.5, Vector2(s - 2.0, maxf(2.0, roundf(s * 0.5)) + 1.0) * PIX), c)
			continue
		draw_rect(Rect2(p, Vector2(PIX, PIX)), c)
		if d.vel.x > 55.0:   # the fastest specks leave a short trail
			draw_rect(Rect2(p - Vector2(PIX, 0), Vector2(PIX, PIX)), Color(c, c.a * 0.5))


# Wind streaks: short pale wisps that blow across the view inside gusts.
func _update_streaks(dt: float, view: Rect2) -> void:
	for st in streaks:
		st.age += dt
		st.pos.x += 45.0 * dt
	streaks = streaks.filter(func(st): return st.age < st.life)
	if streaks.size() >= 3 or leaf_rng.randf() > dt * 0.8:
		return
	for attempt in 6:
		var p = view.position + Vector2(leaf_rng.randf() * view.size.x * 0.8, leaf_rng.randf() * view.size.y)
		if _gust(_to_node(p)) > 0.9:
			streaks.append({"pos": p, "age": 0.0, "life": leaf_rng.randf_range(2.2, 3.2),
				"len": leaf_rng.randi_range(14, 24), "phase": leaf_rng.randf() * TAU})
			return


func _draw_streaks() -> void:
	for st in streaks:
		var f = st.age / st.life
		var alpha = 0.75 * minf(1.0, minf(f * 4.0, (1.0 - f) * 4.0))
		# The wisp grows from its tail and curls up at the head.
		var n = int(st.len * minf(1.0, f * 3.0))
		for i in n:
			var x = st.pos.x + i * PIX
			var y = st.pos.y + roundf(sin(i * 0.35 + st.phase + st.age * 1.5) * 1.5) * PIX
			if i > n - 4:
				y -= (i - (n - 4)) * PIX * 0.5
			draw_rect(Rect2((Vector2(x, y) / PIX).round() * PIX, Vector2(PIX, PIX)), Color(1, 1, 1, alpha))


func _draw_leaves() -> void:
	for l in leaves:
		var c: Color = l.col
		c.a = clampf(l.life / 0.5, 0.0, 1.0)
		var p = (l.pos / PIX).round() * PIX
		draw_rect(Rect2(p, Vector2(PIX, PIX)), c)
		if sin(wind_t * 5.0 + l.phase) > 0.0:   # flutters between a dot and a short sliver
			draw_rect(Rect2(p + Vector2(PIX, 0), Vector2(PIX, PIX)), c.darkened(0.2))


# ---------------------------------------------------------------- sound

func _setup_audio() -> void:
	for n in SFX:
		sounds[n] = load("res://sounds/%s.ogg" % n)
	for i in 10:
		var p = AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	music_player = _loop_player("music", -8.0)
	birds_player = _loop_player("birds", -15.0)
	wind_player = _loop_player("wind", -30.0)
	_apply_audio_settings()


func _loop_player(n: String, db: float) -> AudioStreamPlayer:
	var s: AudioStreamOggVorbis = load("res://sounds/%s.ogg" % n)
	s.loop = true
	var p = AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p


# Plays an effect. One made somewhere on the map is heard only while that spot is on screen,
# quieter towards the edges and when zoomed out.
func _sfx(n: String, world_pos = null, db := 0.0) -> void:
	if not sound_on or sfx_players.is_empty():
		return
	if world_pos != null:
		var vs = _view_size()
		var sp = _world_to_screen(world_pos)
		if not Rect2(Vector2.ZERO, vs).grow(40.0).has_point(sp):
			return
		db -= 10.0 * (sp - vs / 2.0).length() / vs.length()
		db += 8.0 * log(minf(cam.zoom.x / 1.5, 1.0)) / log(2.0)
	for p in sfx_players:
		if not p.playing:
			p.stream = sounds[n]
			p.volume_db = db
			p.pitch_scale = randf_range(0.93, 1.07) if n != "click" else 1.0
			p.play()
			return


# A building at work repeats its sound every `every` real seconds or so while it's on screen,
# quietly, and never hard on the heels of another building's: when one has just played, the
# others wait their turn, so a town full of sawmills and builders stays a gentle background.
func _work_sound(b: Dictionary, n: String, every: float, dt: float) -> void:
	b.sfx_t = b.get("sfx_t", randf() * every) - _real(dt)
	if b.sfx_t > 0.0:
		return
	if work_sfx_wait > 0.0:
		b.sfx_t = randf_range(0.3, 1.0)   # someone else just played: try again shortly
		return
	b.sfx_t = every * randf_range(0.8, 1.3)
	var sp = _world_to_screen(_node_pos(b.pos))
	var vs = _view_size()
	if not Rect2(Vector2.ZERO, vs).has_point(sp):
		return   # off screen: silent, and it doesn't hold up the ones in view
	work_sfx_wait = WORK_SFX_GAP
	_sfx(n, _node_pos(b.pos), WORK_SFX_DB - 8.0 * (sp - vs / 2.0).length() / vs.length())


# The wind rises and falls with the gusts in the middle of the view.
func _update_ambience() -> void:
	if wind_player == null or not wind_player.playing:
		return
	var c = _to_node(_screen_to_world(_view_size() / 2.0))
	var g = clampf((_gust(c) + 0.5) / 2.0, 0.0, 1.0)
	var target = lerpf(-32.0, -14.0, g)
	wind_player.volume_db = lerpf(wind_player.volume_db, target, 0.05)


func _input(event: InputEvent) -> void:
	if not audio_unlocked and (event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey) and event.is_pressed():
		audio_unlocked = true
		_apply_audio_settings()


func _apply_audio_settings() -> void:
	if music_player != null and audio_unlocked:
		if music_on and not music_player.playing:
			music_player.play()
		elif not music_on:
			music_player.stop()
		for p in [birds_player, wind_player]:
			if sound_on and not p.playing:
				p.play()
			elif not sound_on:
				p.stop()
		if not sound_on:
			for p in sfx_players:
				p.stop()
	_update_audio_buttons()
	_save_settings()


func _update_audio_buttons() -> void:
	if music_btn != null:
		music_btn.icon = art.scaled("music_on" if music_on else "music_off", 2)
		sound_btn.icon = art.scaled("sound_on" if sound_on else "sound_off", 2)


func _load_settings() -> void:
	var cfg = ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		sound_on = cfg.get_value("audio", "sound", true)
		music_on = cfg.get_value("audio", "music", true)
		goal_folded = cfg.get_value("ui", "goal_folded", false)
		tutorial_on = cfg.get_value("tutorial", "on", true)
		king_goal = cfg.get_value("tutorial", "goal", -1)
		for k in cfg.get_value("tutorial", "told", []):
			king_told[k] = true


func _save_settings() -> void:
	var cfg = ConfigFile.new()
	cfg.set_value("audio", "sound", sound_on)
	cfg.set_value("audio", "music", music_on)
	cfg.set_value("ui", "goal_folded", goal_folded)
	cfg.set_value("tutorial", "on", tutorial_on)
	cfg.set_value("tutorial", "goal", king_goal)
	cfg.set_value("tutorial", "told", king_told.keys())
	cfg.save(SETTINGS_PATH)


# ---------------------------------------------------------------- land

# Works out your land from the HQ and the finished watchtowers, the fence posts along its
# edge, and tells the darkness where the light is.
func _update_territory() -> void:
	land_src = [[buildings[hq_id].pos, LAND_HQ]]
	for id in buildings:
		var b = buildings[id]
		if b.type == "watchtower" and b.built:
			land_src.append([b.pos, LAND_TOWER])
		elif b.type == "bridge" and b.built:
			land_src.append([b.far, LAND_BRIDGE])
	owned = {}
	for src in land_src:
		var c: Vector2i = src[0]
		var r: float = src[1]
		var ri = int(r)
		for dy in range(-ri, ri + 1):
			for dx in range(-ri, ri + 1):
				var t = c + Vector2i(dx, dy)
				if _in_bounds(t) and Vector2(dx, dy).length() <= r:
					owned[t] = true
	# Posts every few tiles round each circle, leaving out stretches inside another circle,
	# off the map or in water.
	posts = []
	for src in land_src:
		var c = Vector2(src[0])
		var r: float = src[1] + 0.5
		var n = maxi(6, int(round(TAU * r / POST_SPACING)))
		for k in n:
			var a = TAU * k / n
			var t = c + Vector2(cos(a), sin(a)) * r
			var inside = false
			for o in land_src:
				if o != src and t.distance_to(Vector2(o[0])) < o[1] + 0.4:
					inside = true
			var ti = Vector2i(t.round())
			if inside or not _in_bounds(ti) or water.has(ti):
				continue
			posts.append(ORIGIN + t * CELL + Vector2(0, 6))
	if fog_mat != null:
		var arr = []
		for src in land_src.slice(0, FOG_LAND_MAX):
			arr.append(Vector4(src[0].x, src[0].y, src[1], 0.0))
		fog_mat.set_shader_parameter("count", arr.size())
		fog_mat.set_shader_parameter("land", arr)
		fog_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


# A dark cover over the whole map, lit where you own the land and dithered at its edge, in
# whole art pixels so it matches the sprites.
func _make_fog() -> void:
	var map_rect = Rect2(ORIGIN - Vector2(CELL, CELL) / 2.0, Vector2(GW, GH) * CELL)
	fog_vp = SubViewport.new()   # drawn at one pixel per art pixel, only when the land changes
	fog_vp.size = Vector2i(GW * Art.TILE, GH * Art.TILE)
	fog_vp.transparent_bg = true
	fog_vp.disable_3d = true
	fog_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var src = ColorRect.new()
	src.size = Vector2(fog_vp.size)
	fog_vp.add_child(src)
	add_child(fog_vp)
	var fog = TextureRect.new()
	fog.texture = fog_vp.get_texture()
	fog.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fog.position = map_rect.position
	fog.size = map_rect.size
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_mat = ShaderMaterial.new()
	fog_mat.shader = Shader.new()
	fog_mat.shader.code = """
shader_type canvas_item;
uniform vec4 land[%d];
uniform int count = 0;
uniform vec2 art_px = vec2(%d.0, %d.0);
uniform float fade = %f;
void fragment() {
	vec2 px = floor(UV * art_px);
	vec2 t = (px + 0.5) / 16.0 - 0.5;   // in tiles, tile centres on whole numbers
	float s = 1e9;
	for (int i = 0; i < count; i++) {
		s = min(s, length(t - land[i].xy) - land[i].z);
	}
	float m[16] = {0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0};
	int bx = int(mod(px.x, 4.0));
	int by = int(mod(px.y, 4.0));
	float b = m[by * 4 + bx] / 16.0;
	float f = clamp((s - 0.5) / fade, 0.0, 1.0);
	vec3 dark = vec3(15.0, 22.0, 18.0) / 255.0;
	if (f > b || s > 0.5 + fade) {
		COLOR = vec4(dark, 1.0);
	} else {
		COLOR = vec4(0.0, 0.0, 0.0, 0.35 * f);
	}
}
""" % [FOG_LAND_MAX, GW * Art.TILE, GH * Art.TILE, FOG_FADE]
	src.material = fog_mat
	add_child(fog)


# ---------------------------------------------------------------- the merchant

# The merchant as he starts: away, due a little while after the first market is built.
# state: "away", "coming" (walking in along `path`), "here" (at the market with `offers`)
# or "leaving" (walking back out). `t` is how far along the path he is, in tiles.
static func _merchant_new() -> Dictionary:
	return {"state": "away", "timer": MERCHANT_FIRST, "market": -1, "path": [], "t": 0.0,
		"stay": 0.0, "offers": []}


# The market he calls at: the first one built, or {} if there is none.
func _market() -> Dictionary:
	var best = {}
	for id in buildings:
		var b = buildings[id]
		if b.type == "marketplace" and b.built and (best.is_empty() or id < best.id):
			best = b
	return best


func _tick_merchant(dt: float) -> void:
	var m = merchant
	var market = buildings.get(m.market, {})
	var gone = market.is_empty() or market.type != "marketplace"
	match m.state:
		"away":   # the clock only runs while there is a market for him to come to
			if not _market().is_empty():
				m.timer -= dt
				if m.timer <= 0.0:
					_merchant_arrive()
		"coming":
			if gone:
				_merchant_leave()
				return
			m.t += MERCHANT_SPEED * dt
			if m.t >= m.path.size() - 1:
				_merchant_here()
		"here":
			m.stay -= dt
			if gone or m.stay <= 0.0:
				_merchant_leave()
		"leaving":
			m.t += MERCHANT_SPEED * dt
			if m.t >= m.path.size() - 1:
				m.state = "away"
				m.timer = MERCHANT_EVERY
				m.path = []


# Sends the merchant to the market, walking in from the nearest edge of the map. With
# `now` (a test hook) he is there at once.
func _merchant_arrive(now := false) -> void:
	var market = _market()
	if market.is_empty():
		return
	merchant.market = market.id
	merchant.path = _merchant_path(market)
	merchant.t = 0.0
	merchant.state = "coming"
	if now or merchant.path.size() < 2:
		_merchant_here()


func _merchant_here() -> void:
	var m = merchant
	m.state = "here"
	m.t = maxf(0.0, m.path.size() - 1.0)
	m.stay = MERCHANT_STAY
	m.offers = _make_offers()
	if m.offers.is_empty():
		_toast("A merchant called, but there was nothing spare to trade")
		_merchant_leave()
		return
	_toast("A merchant is at the market: tap him to trade")
	_sfx("built", _merchant_foot())
	if tutorial_on:
		_king_tip("merchant")


# He turns round and walks back out the way he came.
func _merchant_leave() -> void:
	var m = merchant
	m.offers = []
	if m.path.size() < 2:
		m.state = "away"
		m.timer = MERCHANT_EVERY
		m.path = []
		return
	var back = m.path.duplicate()
	back.reverse()
	m.path = back
	m.t = maxf(0.0, back.size() - 1.0 - m.t)   # from where he stands now
	m.state = "leaving"


# Where he stands at the market: beside the stall if there's room, else by its door flag.
func _merchant_stand(market: Dictionary) -> Vector2i:
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(1, 1), Vector2i(-1, 1)]:
		var q = market.pos + d
		if _merchant_walkable(q):
			return q
	return market.flag


func _merchant_walkable(q: Vector2i) -> bool:
	return _in_bounds(q) and occ.get(q, "") in ["", "road", "flag", "sapling", "field", "bridge"]   # water is never ""


# A walk from the nearest edge of the map to his place at the market, round trees, rocks,
# water and buildings. Empty if there is no way in (he then just appears).
func _merchant_path(market: Dictionary) -> Array:
	var start = _merchant_stand(market)
	var prev = {start: start}
	var queue = [start]
	var qi = 0
	while qi < queue.size():
		var cur: Vector2i = queue[qi]
		qi += 1
		if cur.x == 0 or cur.y == 0 or cur.x == GW - 1 or cur.y == GH - 1:
			var path = [cur]
			while cur != start:
				cur = prev[cur]
				path.append(cur)
			return path   # from the edge to the market
		for d in DIRS:
			var n: Vector2i = cur + d
			if not prev.has(n) and _merchant_walkable(n):
				prev[n] = cur
				queue.append(n)
	return [start]


# His feet on the map. Over the last tile in he steps up in front of the stall's corner.
func _merchant_foot() -> Vector2:
	var market = buildings.get(merchant.market, {})
	if merchant.path.is_empty():
		return _node_pos(market.pos) if not market.is_empty() else Vector2.ZERO
	var foot = _path_point(merchant.path, merchant.t) + Vector2(0, 10)
	var at_stall = merchant.path[0] if merchant.state == "leaving" else merchant.path[-1]
	var near = 1.0 - absf((0.0 if merchant.state == "leaving" else merchant.path.size() - 1.0) - merchant.t)
	if near > 0.0 and not market.is_empty():
		var side = -1.0 if at_stall.x < market.pos.x else 1.0
		foot += Vector2(12.0 * side, 6.0) * near
	return foot


func _draw_merchant() -> void:
	var m = merchant
	var foot = _merchant_foot()
	var walking = m.state != "here"
	if walking and m.path.size() >= 2:   # he faces the way he walks
		var dx = _path_point(m.path, m.t + 0.1).x - _path_point(m.path, m.t - 0.1).x
		if absf(dx) > 0.5:
			m.left = dx < 0.0
	elif not walking:   # at the market he faces the stall
		var market = buildings.get(m.market, {})
		if not market.is_empty():
			m.left = _node_pos(market.pos).x < foot.x - 1.0
	var left: bool = m.get("left", false)
	_spr("shadow_l", foot + Vector2(0, 2))
	_spr("merchant%d" % (int(m.t * 4.0) % 2 if walking else 2), foot, left)
	if not walking:   # a speech bubble with a coin bobs over his head
		var bob = 2.0 * (int(anim_t * 2.0) % 2)
		_spr("trade_bubble", foot + Vector2(-14.0 if left else 14.0, -28.0 - bob))


# Whether a tap at world point `wp` lands on the merchant while he waits at the market
# (not while he walks, so he never gets in the way of building roads).
func _merchant_hit(wp: Vector2) -> bool:
	if merchant.state != "here" or not buildings.has(merchant.market):
		return false
	var foot = _merchant_foot()
	return Rect2(foot - Vector2(32, 44), Vector2(64, 48)).has_point(wp)


# Two or three deals: goods the stores have plenty of for goods they are short of. Short
# means buildings are asking for more than the stores hold, or fewer than TRADE_LOW are left;
# if too few are short, he makes up two deals with whatever the stores hold least of.
func _make_offers() -> Array:
	var total = _store_totals()
	var want = {}
	for id in buildings:
		var b = buildings[id]
		if not _is_store(b):
			for g in b.req:
				if b.req[g] > 0:
					want[g] = want.get(g, 0) + b.req[g]
	var short = []   # [how badly, good]
	for g in GOODS:
		if not seen.has(g) and want.get(g, 0) == 0:
			continue   # he deals in goods you know, or that a building is waiting for
		var have = total.get(g, 0)
		if want.get(g, 0) > have:
			short.append([100 + (want[g] - have) * TRADE_VALUE[g], g])
		elif have < TRADE_LOW:
			short.append([(TRADE_LOW - have) * TRADE_VALUE[g], g])
		else:
			short.append([-have * TRADE_VALUE[g], g])
	short.sort_custom(func(a, b): return a[0] > b[0])
	var spare = []   # [how many can go, good], most first
	for g in total:
		var n = total[g] - TRADE_KEEP - want.get(g, 0)
		if n > 0 and TRADE_VALUE.has(g):
			spare.append([n, g])
	spare.sort_custom(func(a, b): return a[0] > b[0])
	var offers = []
	var used = {}
	for s in short:
		if offers.size() >= (3 if s[0] > 0 else 2):
			break
		# Each deal asks for a different good if it can, the one there is most of first.
		var deal = {}
		for again in [false, true]:
			for sp in spare:
				if deal.is_empty() and sp[1] != s[1] and used.has(sp[1]) == again:
					deal = _price(sp[1], sp[0], s[1])
		if not deal.is_empty():
			used[deal.pay] = true
			offers.append(deal)
	return offers


# A deal for `get`, paid in `give` (no more than `can` of it), or {} if it can't be paid.
func _price(give: String, can: int, get: String) -> Dictionary:
	var m = clampi(roundi(TRADE_LOT / TRADE_VALUE[get]), 1, 5)
	while m >= 1:
		var n = ceili(TRADE_VALUE[get] * m * TRADE_MARKUP / TRADE_VALUE[give])
		if n <= can:
			return {"pay": give, "n": n, "buy": get, "m": m}
		m -= 1
	return {}


# Takes deal i: its price comes out of the stores (the HQ first), the goods go into the HQ,
# and the merchant goes on his way.
func _take_deal(i: int) -> void:
	if merchant.state != "here" or i >= merchant.offers.size():
		return
	var d = merchant.offers[i]
	if _store_total(d.pay) < d.n:
		_toast("Not enough %s in store" % ("iron ore" if d.pay == "ironore" else d.pay))
		return
	var left = d.n
	for s in _stores():
		var n = mini(left, s.stock.get(d.pay, 0))
		if n > 0:
			s.stock[d.pay] -= n
			left -= n
	var hq = buildings[hq_id]
	hq.stock[d.buy] = hq.stock.get(d.buy, 0) + d.m
	if demo:   # bought in, like the ready-filled stores
		demo_given[d.buy] = demo_given.get(d.buy, 0) + d.m
	trades += 1
	_toast("Traded %s for %s" % [_goods_name(d.pay, d.n), _goods_name(d.buy, d.m)])
	_sfx("built")
	_merchant_leave()
	save_game()


# "7 planks", "1 iron ore".
func _goods_name(g: String, n: int) -> String:
	return "%d %s%s" % [n, "iron ore" if g == "ironore" else g, "s" if n > 1 and g in ["log", "plank"] else ""]


# The market card's state line: where the merchant is.
func _market_state(b: Dictionary) -> String:
	if merchant.market == b.id:
		match merchant.state:
			"coming":
				return "A merchant is on his way"
			"here":
				return "Moving on in %ds" % ceili(merchant.stay)
			"leaving":
				return "The merchant has moved on"
	if _market().get("id", -1) != b.id:
		return "Merchants call at your first market"
	return "Next merchant in about %d min" % maxi(1, ceili(merchant.timer / 60.0))


# One deal on the market's card: what he wants, what he gives, and a button to take it.
func _deal_row(i: int, d: Dictionary, ok: bool) -> void:
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	info_deals.add_child(row)
	for side in [[d.pay, d.n], [d.buy, d.m]]:
		var n = _small_label("%d" % side[1], 20, UI_TEXT if ok or side[0] == d.buy else Color("ff9a7a"))
		n.custom_minimum_size = Vector2(24, 0)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_shadowed(n)
		row.add_child(n)
		var tr = TextureRect.new()
		tr.texture = art.scaled(side[0], 3 if art.tex[side[0]].get_width() <= 12 else 2)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		tr.custom_minimum_size = Vector2(38, 36)
		row.add_child(tr)
		if side[0] == d.pay:
			var a = _small_label(">", 20, Color("cdb994"))
			a.custom_minimum_size = Vector2(18, 0)
			row.add_child(a)
	var gap = Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var btn = Button.new()
	btn.text = "Trade"
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(92, 40)
	btn.add_theme_stylebox_override("normal", _tex_box("ui_tab", 10, 6))
	btn.add_theme_stylebox_override("hover", _tex_box("ui_btn_hover", 10, 6))
	btn.add_theme_stylebox_override("pressed", _tex_box("ui_card_down", 10, 6))
	btn.add_theme_stylebox_override("disabled", _tex_box("ui_card_down", 10, 6))
	btn.add_theme_color_override("font_color", UI_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(UI_TEXT, 0.45))
	btn.disabled = not ok
	btn.pressed.connect(func(): _take_deal(i))
	row.add_child(btn)


# ---------------------------------------------------------------- goals

# A small board under the top bar: the goal's picture, what to do, how far along, and the
# goods it pays out to the HQ.
func _build_goal_panel(ui: Control) -> void:
	goal_panel = PanelContainer.new()
	goal_panel.offset_left = 8
	goal_panel.gui_input.connect(_goal_input)
	var box = _tex_box("ui_card", 10, 0)   # a nailed-up wooden board, like the build cards
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 10
	box.content_margin_bottom = 10
	goal_panel.add_theme_stylebox_override("panel", box)
	ui.add_child(goal_panel)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	goal_panel.add_child(row)
	goal_icon = TextureRect.new()
	goal_icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	goal_icon.custom_minimum_size = Vector2(36, 36)
	goal_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(goal_icon)
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 3)
	row.add_child(col)
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	col.add_child(top)
	goal_text = Label.new()
	goal_text.add_theme_color_override("font_color", UI_GOLD)
	_shadowed(goal_text)
	top.add_child(goal_text)
	goal_count = Label.new()
	goal_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goal_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_shadowed(goal_count)
	top.add_child(goal_count)
	# The progress bar: a dark groove cut in the board, filling with gold lit along its top.
	goal_bar = ColorRect.new()
	goal_bar.color = Color(0.1, 0.05, 0.02, 0.7)
	goal_bar.custom_minimum_size = Vector2(0, 8)
	col.add_child(goal_bar)
	var lip = ColorRect.new()   # the groove's lit lower edge
	lip.color = Color(UI_WOOD_LIGHT, 0.9)
	lip.anchor_top = 1.0
	lip.anchor_bottom = 1.0
	lip.anchor_right = 1.0
	lip.offset_top = -2
	goal_bar.add_child(lip)
	goal_fill = ColorRect.new()
	goal_fill.color = UI_GOLD
	goal_bar.add_child(goal_fill)
	var shine = ColorRect.new()
	shine.color = Color("ecd282")
	shine.anchor_right = 1.0
	shine.offset_bottom = 2
	goal_fill.add_child(shine)
	var under = ColorRect.new()
	under.color = Color("c99a2e")
	under.anchor_top = 1.0
	under.anchor_bottom = 1.0
	under.anchor_right = 1.0
	under.offset_top = -2
	goal_fill.add_child(under)
	goal_hint = Label.new()
	goal_hint.add_theme_color_override("font_color", Color("e6d3a8"))
	_shadowed(goal_hint)
	goal_hint.add_theme_constant_override("line_spacing", 2)
	col.add_child(goal_hint)
	goal_reward = HBoxContainer.new()
	goal_reward.add_theme_constant_override("separation", 4)
	col.add_child(goal_reward)
	_apply_goal_fold()


func _goal_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		goal_folded = not goal_folded
		_apply_goal_fold()
		_sfx("click")
		_save_settings()


func _apply_goal_fold() -> void:
	goal_hint.visible = not goal_folded
	goal_reward.visible = not goal_folded
	goal_icon.custom_minimum_size = Vector2(36, 22) if goal_folded else Vector2(68, 68)
	if goal_icon.has_meta("big"):
		goal_icon.texture = goal_icon.get_meta("small" if goal_folded else "big")
	goal_panel.reset_size.call_deferred()


func _goal_progress(g: Array) -> int:
	match g[0]:
		"build":
			var n = 0
			for id in buildings:
				if buildings[id].built and buildings[id].type == g[1]:
					n += 1
			return n
		"make":
			return produced.get(g[1], 0)
		"trade":
			return trades
		"butcher":
			return produced.get("butchered", 0)
		"wastes":
			for t in wastes:
				if owned.has(t):
					return 1
			return 0
		"highlands":
			for t in hills:
				if owned.has(t):
					return 1
			return 0
		"river":
			for t in river:
				if owned.has(t):
					return 1
			return 0
		_:
			var n = 0
			for id in buildings:
				if buildings[id].built and not buildings[id].hq:
					n += 1
			return n


func _update_goal() -> void:
	if demo:   # the demo town has no goals: no board, and no rewards to fill its stores
		goal_panel.visible = false
		return
	if goal_idx >= GOALS.size():
		goal_panel.visible = false
		return
	var g = GOALS[goal_idx]
	var have = mini(_goal_progress(g), g[2])
	if have >= g[2]:
		_complete_goal(g)
		return
	goal_panel.visible = not build_panel.visible and not dist_panel.visible and not stores_panel.visible and not demo
	if king_goal != goal_idx and not demo and fixed_seed < 0:   # the King announces each new goal once
		king_goal = goal_idx
		_save_settings()
		if goal_idx < KING_GOALS.size():
			_king_tell(KING_GOALS[goal_idx], goal_idx == 0)
	if goal_text.text != g[3]:   # a new goal: set its picture and reward once
		goal_text.text = g[3]
		goal_hint.text = g[5]
		# A small picture for the folded board, a big one when it is open.
		var pic = g[1] if g[1] != "" else "hq"
		pic = PICS.get(pic, pic)
		var good = g[0] in ["make", "butcher", "river"]   # a good's small icon, shown bigger
		goal_icon.set_meta("small", art.scaled(pic, 2 if good else 1))
		goal_icon.set_meta("big", art.scaled(pic, 4 if good else (1 if pic in ["mill_icon", "inn_icon", "hq"] else 2)))
		_apply_goal_fold()
		for c in goal_reward.get_children():
			c.queue_free()
		var lb = Label.new()
		lb.text = "Reward"
		goal_reward.add_child(lb)
		for t in g[4]:
			var tr = TextureRect.new()
			tr.texture = art.scaled(t, 2)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			tr.custom_minimum_size = Vector2(22, 20)
			goal_reward.add_child(tr)
			var n = Label.new()
			n.text = "x%d" % g[4][t]
			goal_reward.add_child(n)
		goal_panel.reset_size.call_deferred()   # shrink to the new text
	goal_count.text = "%d/%d" % [have, g[2]]
	goal_fill.size = Vector2(goal_bar.size.x * float(have) / g[2], goal_bar.size.y - 2)


func _complete_goal(g: Array) -> void:
	var hq = buildings[hq_id]
	var parts = []
	for t in g[4]:
		hq.stock[t] = hq.stock.get(t, 0) + g[4][t]
		parts.append("%d %s" % [g[4][t], t])
	goal_idx += 1
	goal_text.text = ""
	_sfx("built")
	if parts.is_empty():
		_toast("Every goal done!" if goal_idx >= GOALS.size() else "Goal done!")
	else:
		_toast(("Every goal done! +" if goal_idx >= GOALS.size() else "Goal done! +") + ", ".join(parts))
	if goal_idx >= GOALS.size():
		if not won:   # the Guild Hall's own screen says it all
			_king_tell("Every task is done, my lord. The borderland is yours!", false, g[4])
	else:
		_king_tell(KING_PRAISE[(goal_idx - 1) % KING_PRAISE.size()], false, g[4])
	save_game()


# The Guild Hall stands: the game is won. A card in the middle of the screen says so, with
# how long it took and how big the guild has grown; the player can keep building after.
func _build_win(ui: Control) -> void:
	win_panel = PanelContainer.new()
	var look = _tex_box("ui_card", 10, 0)
	look.content_margin_left = 22
	look.content_margin_right = 22
	look.content_margin_top = 16
	look.content_margin_bottom = 16
	win_panel.add_theme_stylebox_override("panel", look)
	for side in ["anchor_left", "anchor_right", "anchor_top", "anchor_bottom"]:
		win_panel.set(side, 0.5)
	win_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	win_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	win_panel.visible = false
	ui.add_child(win_panel)
	var col = VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	win_panel.add_child(col)
	var title = _small_label("The Guild is founded!", 24, UI_GOLD)
	_shadowed(title)
	col.add_child(title)
	var pic = TextureRect.new()
	pic.texture = art.scaled("guildhall", 3)
	pic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	col.add_child(pic)
	win_text = _small_label("", 16, UI_TEXT)
	win_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shadowed(win_text)
	col.add_child(win_text)
	var keep = _wood_button("Keep building", "build_icon")
	keep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	keep.custom_minimum_size.y = 48
	keep.pressed.connect(func(): win_panel.visible = false)
	col.add_child(keep)


func _found_guild() -> void:
	if demo or won:
		return
	won = true
	for id in buildings:
		if buildings[id].type == "guildhall":
			buildings[id].founded = play_time
	var n = 0
	for id in buildings:
		if buildings[id].built and not buildings[id].hq:
			n += 1
	var made = 0
	for g in produced:
		if g in GOODS:
			made += produced[g]
	win_text.text = "Your Guild Hall stands, my lord, and the borderland is yours!\n\nFounded after %s of play, with %d buildings at work and %d goods made." % [_play_text(play_time), n, made]
	var vs = _view_size()
	win_panel.custom_minimum_size.x = minf(vs.x - 32.0, 420.0)
	win_text.custom_minimum_size.x = win_panel.custom_minimum_size.x - 44.0
	win_panel.visible = true
	win_panel.reset_size.call_deferred()
	sel_building = -1
	_sfx("built")
	save_game()


# "1 hour 5 minutes", "42 minutes", "under a minute".
func _play_text(t: float) -> String:
	var m = int(t / 60.0)
	if m < 1:
		return "under a minute"
	var h = m / 60
	m = m % 60
	var parts = []
	if h > 0:
		parts.append("%d hour%s" % [h, "" if h == 1 else "s"])
	if m > 0:
		parts.append("%d minute%s" % [m, "" if m == 1 else "s"])
	return " ".join(parts)


# ---------------------------------------------------------------- saving

# The whole game: the map's seed and land, and everything built, grown, dug and carried.
func _save_data() -> Dictionary:
	return {
		"version": SAVE_VERSION, "seed": map_seed, "size": GW,
		"water": water, "wastes": wastes, "occ": occ, "trees": trees, "rocks": rocks,
		"ores": ores, "fields": fields, "produced": produced, "saplings": saplings,
		"flags": flags, "roads": roads, "buildings": buildings, "next_id": next_id,
		"hq_id": hq_id, "cam": cam.position, "zoom": cam.zoom, "goal": goal_idx, "dist": dist_order,
		"play_time": play_time, "won": won,
		"merchant": merchant, "trades": trades, "hills": hills, "mountains": mountains, "seen": seen,
		"river": river, "clay": clay, "sand": sand,
	}


func save_game() -> void:
	save_timer = AUTOSAVE_EVERY
	if fixed_seed != -1:   # tests, or a new map on its way
		return
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_var(_save_data())
	f.close()


func _read_save() -> Variant:
	if not FileAccess.file_exists(SAVE_PATH):
		return null
	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return null
	var d = f.get_var()
	f.close()
	if typeof(d) != TYPE_DICTIONARY or d.get("version", 0) != SAVE_VERSION:
		return null
	return d


func _apply_save(d: Dictionary) -> void:
	water = d.water
	wastes = d.wastes
	waste_tiles = wastes.keys()
	occ = d.occ
	trees = d.trees
	rocks = d.rocks
	ores = d.ores
	fields = d.fields
	produced = d.produced
	saplings = d.saplings
	flags = d.flags
	roads = d.roads
	buildings = d.buildings
	next_id = d.next_id
	hq_id = d.hq_id
	goal_idx = d.get("goal", 0)
	play_time = d.get("play_time", 0.0)
	won = d.get("won", false)
	_dist_setup(d.get("dist", {}))   # saves from before distribution get the defaults
	_dist_refresh()
	merchant = d.get("merchant", _merchant_new())
	trades = d.get("trades", 0)
	for id in buildings:   # saves from before yards: claim what room there is
		if not buildings[id].has("yard"):
			_take_yard(buildings[id])
	if d.has("hills"):
		hills = d.hills
		mountains = d.mountains
	else:   # a save from before the highlands: they rise where the ground is still free
		_graft_highlands()
	if d.has("river"):
		river = d.river
		clay = d.clay
		sand = d.sand
	else:
		_graft_river()
	# Saves from before the stock bar showed only goods seen: what they hold or have made
	# (_update_hud adds those), and the basics.
	seen = d.get("seen", {})
	for g in ["log", "plank", "stone"]:
		seen[g] = true


# New map: the first tap asks, a second within a few seconds throws the save away and starts over.
func _new_map_tapped() -> void:
	if demo:   # in the demo town this just goes back to your game
		get_tree().reload_current_scene()
		return
	if new_map_pending <= 0.0:
		new_map_pending = 4.0
		_toast("Tap again to start a new map (this one is lost)")
		return
	new_map_pending = 0.0
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(SAVE_PATH)
	fixed_seed = -2   # nothing saves on the way out
	get_tree().reload_current_scene()


# The star button: the first tap asks, a second opens the demo town. In the demo town, one
# tap goes back to your own game, which was saved on the way out.
func _demo_tapped() -> void:
	if demo:
		get_tree().reload_current_scene()
		return
	if demo_pending <= 0.0:
		demo_pending = 4.0
		_toast("Tap again for a demo town with every building (your game is kept)")
		return
	demo_pending = 0.0
	save_game()
	fixed_seed = -2   # nothing more saves on the way out
	demo_next = true
	get_tree().reload_current_scene()


# Builds the demo town: watchtowers out to both kinds of seam, then one of every building
# where it can work, each finished, staffed and joined to the roads, and a full HQ.
func _build_demo() -> void:
	var hq = buildings[hq_id]
	hq.stock = {"log": 20, "plank": 80, "stone": 40, "bread": 20, "rations": 10, "fish": 4, "meat": 4, "pig": 2,
		"water": 16, "wheat": 20, "flour": 10, "coal": 10, "ironore": 10, "iron": 6, "tools": 30, "beer": 6,
		"granite": 6, "goldore": 4, "coins": 10, "wool": 6, "cloth": 2, "clay": 6, "brick": 8, "sand": 6, "glass": 3}
	demo_given = hq.stock.duplicate()   # so the stores list never shows more in store than made
	for g in GOODS:   # every good in the stock bar
		seen[g] = true
	var joined = {hq.flag: true}
	# Watchtowers out to the nearest seam of each kind (the wastes, then the highlands), and to
	# open pasture for the sheep.
	for mine in MINES:
		var kind = MINES[mine][0]
		var seam = Vector2i(-1, -1)
		for o in ores:
			if ores[o].type == kind and (seam.x < 0 or _dist(o, HQ_POS) < _dist(seam, HQ_POS)):
				seam = o
		if seam.x >= 0:
			_demo_reach(mine, seam, func(p): return _nearest(ores.keys().filter(func(o): return ores[o].type == kind), p, MINE_RADIUS - 1) != null, joined)
	var middle = Vector2.ZERO
	for h in hills:
		middle += Vector2(h) / hills.size()
	if not hills.is_empty():
		# The sheep farm goes up at once, before the mines there take the open ground, and
		# out of their way.
		var grazing = func(p): return _pasture({"pos": p}).size() >= SHEEP_PASTURE + 6 and _nearest(ores.keys(), p, MINE_RADIUS + 1) == null
		_demo_reach("sheepfarm", Vector2i(middle.round()), grazing, joined)
		var fold = _demo_site("sheepfarm", Vector2i(middle.round()), grazing, false, joined)
		if fold.x >= 0:
			_demo_place("sheepfarm", fold, joined)
	var near_trees = func(p, r, n): return trees.filter(func(t): return owned.has(t) and _dist(t, p) <= r).size() >= n
	var wc = Vector2i(-1, -1)
	# The inn goes in early, among the first buildings round the HQ, so it has plenty to cheer.
	var order = BUILDING_TYPES.duplicate()
	order.erase("inn")
	order.insert(order.find("bakery") + 1, "inn")
	# The highland mines go first, gold the pickiest, before the town spreads over their seams.
	for t in ["granitequarry", "goldmine"]:
		order.erase(t)
		order.push_front(t)
	# Then out to the river's clay, over its bridge and on to the sand, while there is room.
	for i in 3:
		var t = ["claypit", "bridge", "sandpit"][i]
		order.erase(t)
		order.insert(2 + i, t)
	for t in order:
		var anchor = HQ_POS
		var need = func(_p): return true
		match t:
			"watchtower":
				continue
			"woodcutter":
				need = func(p): return near_trees.call(p, WOOD_RADIUS - 2, 10)
			"forester":
				anchor = wc if wc.x >= 0 else HQ_POS
			"hunter":   # in a forest the woodcutter won't be felling
				need = func(p): return _demo_wild(p, wc) >= HUNT_MIN_TREES + 2
			"quarry":
				need = func(p): return _nearest(rocks.keys(), p, QUARRY_RADIUS - 2) != null
			"fisher":
				need = func(p): return water.keys().any(func(w): return owned.has(w) and _dist(w, p) < FISH_RADIUS)
			"farm":
				need = func(p): return _demo_room(p) >= 9
			"inn":   # in among the other buildings, to cheer as many as it can
				need = func(p): return _demo_busy(p) >= 3
			"pigfarm", "butcher":   # nothing just past the pen's fence, and the butcher near the pigs
				var pf = buildings.values().filter(func(o): return o.type == "pigfarm")
				if t == "butcher" and not pf.is_empty():
					anchor = pf[0].pos
				need = func(p): return [Vector2i(-2, 0), Vector2i(2, 0)].all(func(d): return occ.get(p + d, "") != "building")
			"sheepfarm":   # placed already, if there was room
				if buildings.values().any(func(o): return o.type == t):
					continue
				need = func(p): return _pasture({"pos": p}).size() >= SHEEP_PASTURE
				anchor = Vector2i(middle.round())
			"claypit", "sandpit":   # out to the river's banks first (and over the bridge for sand)
				var bank: Dictionary = clay if t == "claypit" else sand
				if bank.is_empty():
					continue
				var from = HQ_POS   # the sand nearest the bridge's far end, the clay nearest the castle
				for o in buildings.values():
					if t == "sandpit" and o.type == "bridge":
						from = o.far
				anchor = bank.keys()[0]
				for q in bank:
					if Vector2(q).distance_to(Vector2(from)) < Vector2(anchor).distance_to(Vector2(from)):
						anchor = q
				need = func(p): return bank.has(p)
				_demo_reach(t, anchor, need, joined)
			"bridge":
				_demo_bridge(joined)
				continue
			"coalmine", "ironmine", "granitequarry", "goldmine":
				var kind = MINES[t][0]
				var list = ores.keys().filter(func(o): return ores[o].type == kind)
				need = func(p): return _nearest(list, p, MINE_RADIUS - 1) != null
				anchor = list[0] if not list.is_empty() else HQ_POS
				for o in list:
					if _dist(o, HQ_POS) < _dist(anchor, HQ_POS):
						anchor = o
		var spot = _demo_site(t, anchor, need, false, joined)
		if spot.x < 0 and t == "inn":   # the town is crowded: anywhere it fits
			spot = _demo_site(t, anchor, func(_p): return true, false, joined)
		if spot.x >= 0:
			_demo_place(t, spot, joined)
			if t == "woodcutter":
				wc = spot
	_update_territory()
	_after_network_change()
	goal_panel.visible = false
	merchant.timer = 4.0   # a merchant walks in to the demo's market straight away
	cam.zoom = Vector2(1.2, 1.2)
	cam.position = _node_pos(HQ_POS + Vector2i(2, 2))
	_toast("Demo town: every building at work. Tap the star to go back to your game")


# Builds demo watchtowers towards `target` until a `type` site passing need(p) is on your land.
func _demo_reach(type: String, target: Vector2i, need: Callable, joined: Dictionary) -> void:
	for step in 8:
		if _demo_site(type, target, need, false, joined) != Vector2i(-1, -1):   # a site a road can reach
			return
		var reach = 999.0
		for src in land_src:
			reach = minf(reach, Vector2(src[0]).distance_to(Vector2(target)))
		var spot = _demo_site("watchtower", target, func(p): return Vector2(p).distance_to(Vector2(target)) < reach - 1.5, false, joined)
		if spot.x < 0 or not _demo_place("watchtower", spot, joined):
			return
		_update_territory()


# A finished demo bridge over the river where it is nearest the castle, with a road from its
# near bank to the network and on over the water, and land claimed on the far side.
func _demo_bridge(joined: Dictionary) -> void:
	for step in 5:
		if _demo_try_bridge(joined):
			return

		# No crossing with your land on both banks yet: a watchtower right by the water, nearest
		# the castle, so its land reaches over to the far bank.
		var spot = _demo_site("watchtower", HQ_POS, func(p): return river.keys().any(func(q): return _dist(p, q) <= 2), false, joined)
		if spot.x < 0 or not _demo_place("watchtower", spot, joined):
			return
		_update_territory()


func _demo_try_bridge(joined: Dictionary) -> bool:
	if river.is_empty():
		return true
	var spots = river.keys()
	spots.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(HQ_POS)) < Vector2(b).distance_to(Vector2(HQ_POS)))
	for p in spots:
		var plan = _bridge_plan(p)
		if plan.has("problem"):
			continue
		if occ.get(plan.near, "") in ["tree", "sapling"]:
			_demo_clear(plan.near)
		if not flags.has(plan.near) and occ.has(plan.near):
			continue
		var path = _demo_route(plan.near, joined)
		if path.is_empty():
			continue
		if occ.get(plan.far, "") in ["tree", "sapling"]:
			_demo_clear(plan.far)
		if occ.has(plan.far) and not flags.has(plan.far) and occ[plan.far] != "road":
			continue
		if path.size() > 1:
			for q in path.slice(1, path.size() - 1):
				_demo_clear(q)
			var end: Vector2i = path[path.size() - 1]
			if occ.get(end) == "road":
				_split_road(end)
			if not flags.has(plan.near):
				_add_flag(plan.near)
			_add_road(path)
		_try_bridge(p)
		var b = _bridge_at(p)
		if b == null:
			return false
		b.built = true
		b.worker = true
		b.req = {}
		_open_bridge(b)
		joined[b.flag] = true
		joined[b.far] = true
		# A watchtower over the bridge, so there is land for the sand pit on the far side.
		var this_side = _dry_land_from(HQ_POS)
		var spot = _demo_site("watchtower", b.far, func(q): return not this_side.has(q) and _dist(q, b.far) >= 2, false, joined)
		if spot.x >= 0 and _demo_place("watchtower", spot, joined):
			_update_territory()
		sel_building = -1
		return true
	return false


# Buildings an inn at p would cheer.
func _demo_busy(p: Vector2i) -> int:
	return _inn_reach({"pos": p}).size()


# Trees on your land within a hunter's reach of p that the woodcutter at wc won't fell.
func _demo_wild(p: Vector2i, wc: Vector2i) -> int:
	var n = 0
	for t in trees:
		if owned.has(t) and _dist(t, p) <= HUNT_RADIUS and (wc.x < 0 or _dist(t, wc) > WOOD_RADIUS):
			n += 1
	return n


# Free ground around p where a farm could sow.
func _demo_room(p: Vector2i) -> int:
	var n = 0
	for dy in range(-FARM_RADIUS, FARM_RADIUS + 1):
		for dx in range(-FARM_RADIUS, FARM_RADIUS + 1):
			var q = p + Vector2i(dx, dy)
			if owned.has(q) and not occ.has(q) and not wastes.has(q) and not water.has(q):
				n += 1
	return n


# Why a demo building can't go at p, treating trees and saplings as cleared.
func _demo_problem(p: Vector2i, type: String) -> String:
	var kept = {}
	for q in [p, p + Vector2i(0, 1)]:
		if occ.get(q, "") in ["tree", "sapling"]:
			kept[q] = occ[q]
			occ.erase(q)
	var problem = _build_problem(p, type)
	for q in kept:
		occ[q] = kept[q]
	return problem


# The spot nearest `anchor` (by straight line) for a demo building: on your land, passing
# need(p), a tile clear of other buildings all round and, unless only checking, with a road
# that can reach the network. Returns (-1, -1) if there is none.
func _demo_site(type: String, anchor: Vector2i, need: Callable, check_only: bool, joined := {}) -> Vector2i:
	var cands = owned.keys()
	cands.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(anchor)) < Vector2(b).distance_to(Vector2(anchor)))
	var tried = 0
	for p in cands:
		if _demo_problem(p, type) != "" or not need.call(p):
			continue
		var crowded = false
		for dy in range(-1, 3):
			for dx in range(-1, 2):
				if occ.get(p + Vector2i(dx, dy), "") in ["building", "flag", "field"] and Vector2i(dx, dy) != Vector2i(0, 1):
					crowded = true
		for dx in [-1, 1]:   # nor right beside a large building's yard, over its sprite
			if occ.get(p + Vector2i(dx, 0), "") == "yard":
				crowded = true
		if crowded:
			continue
		if check_only:
			return p
		if not _demo_route(p + Vector2i(0, 1), joined, p).is_empty():
			return p
		tried += 1
		if tried > 40:
			break
	return Vector2i(-1, -1)


# A road route from `from` to the nearest flag or road of the network, through free ground
# or trees (the demo clears them). `block` is a tile to keep off (the building itself).
func _demo_route(from: Vector2i, joined: Dictionary, block := Vector2i(-1, -1)) -> Array:
	if joined.has(from):
		return [from]
	var prev = {from: from}
	var queue = [from]
	var qi = 0
	var end = Vector2i(-1, -1)
	while qi < queue.size() and end.x < 0:
		var cur: Vector2i = queue[qi]
		qi += 1
		for d in DIRS:
			var n: Vector2i = cur + d
			if prev.has(n) or not _in_bounds(n) or not owned.has(n) or water.has(n) or n == block:
				continue
			var o = occ.get(n, "")
			if (o == "flag" and joined.has(n)) or o == "road":
				prev[n] = cur
				end = n
				break
			if o == "" or o == "tree" or o == "sapling":
				prev[n] = cur
				queue.append(n)
	if end.x < 0:
		return []
	var path = [end]
	var c = end
	while c != from:
		c = prev[c]
		path.push_front(c)
	return path


# Puts up a finished, staffed demo building at p and joins it to the network, with flags
# every few tiles along a long road. Returns false if it could not be joined.
func _demo_place(type: String, p: Vector2i, joined: Dictionary) -> bool:
	for q in [p, p + Vector2i(0, 1)]:
		if occ.get(q, "") in ["tree", "sapling"]:
			_demo_clear(q)
	var path = _demo_route(p + Vector2i(0, 1), joined, p)
	if path.is_empty():
		return false
	var b = _add_building(type, p, true)
	b.worker = true
	b.has_tool = type not in OWN_TOOLS
	if path.size() > 1:
		for q in path.slice(1, path.size() - 1):
			_demo_clear(q)
		var end: Vector2i = path[path.size() - 1]
		if occ.get(end) == "road":
			_split_road(end)
		_add_road(path)
		for k in range(3, path.size() - 2, 3):
			if occ.get(path[k]) == "road":
				_split_road(path[k])
				joined[path[k]] = true
	joined[b.flag] = true
	return true


func _demo_clear(q: Vector2i) -> void:
	if occ.get(q, "") == "tree":
		trees.erase(q)
		occ.erase(q)
	elif occ.get(q, "") == "sapling":
		saplings.erase(q)
		occ.erase(q)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED,
			NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		if is_inside_tree() and cam != null and fixed_seed == -1:
			save_game()


func _exit_tree() -> void:
	for ci in ground_items:
		RenderingServer.free_rid(ci)
	ground_items = []
