extends RefCounted
# Pixel art for The Borderland Guild, drawn in code at 1x and shown at 2x (or more) with
# nearest-neighbour filtering. Small sprites are text grids (one character per pixel, "."
# is transparent); buildings and the ground are painted by functions below.

const SOFT_EDGED = ["hq", "woodcutter", "farm", "forester", "fisher", "hunter", "sawmill", "sawmill_turn0", "sawmill_turn1", "sawmill_turn2", "sawmill_turn3", "well", "quarry", "smokehouse", "watchtower", "bakery", "smelter", "toolmaker", "mill", "marketplace", "pigfarm", "butcher", "brewery", "inn", "mint", "sheepfarm", "weaver"]   # drawn with shaded edges instead of black outlines
const PAL = {
	"k": Color("2a1d1a"),  # outline
	"x": Color("2b2b3a"),  # dark opening
	"T": Color("3d2818"),  # shadowed timber inside a shed
	"o": Color("f5d76e"),  # lit window
	"w": Color("6b4226"),  # wood dark
	"W": Color("9c6a3c"),  # wood light
	"b": Color("5b3a22"),  # bark
	"p": Color("e8c27a"),  # plank / cut wood
	"P": Color("c49a52"),  # plank shade
	"s": Color("8d8f99"),  # stone
	"S": Color("b8bac2"),  # stone light
	"d": Color("5f6170"),  # stone dark / mortar
	"r": Color("b8433a"),  # red roof
	"R": Color("d9654f"),  # red roof light
	"q": Color("8a2f2a"),  # red roof dark
	"e": Color("2f7d73"),  # teal roof
	"E": Color("46a394"),  # teal roof light
	"t": Color("1f5a52"),  # teal roof dark
	"u": Color("4a6fa5"),  # blue roof
	"U": Color("6b90c6"),  # blue roof light
	"v": Color("34507d"),  # blue roof dark
	"g": Color("2f6b34"),  # leaf dark
	"G": Color("3f8a3c"),  # leaf
	"l": Color("6db85a"),  # leaf light
	"L": Color("9bd77a"),  # leaf highlight
	"f": Color("d94a3d"),  # flag red
	"F": Color("a83228"),  # flag red dark
	"y": Color("f2c94c"),  # gold
	"h": Color("f0c39a"),  # skin
	"c": Color("3f5fa8"),  # tunic
	"C": Color("2c4580"),  # tunic dark / trousers
	"n": Color("6a3f22"),  # hair
	"m": Color("d5dde5"),  # metal light
	"M": Color("7b8794"),  # metal
	"a": Color("b98c55"),  # dirt
	"z": Color("d9b45a"),  # straw
	"Z": Color("ecd282"),  # straw light
	"Y": Color("a8853a"),  # straw dark
	"B": Color("c27a35"),  # crust / clay roof
	"O": Color("e0a35a"),  # crust light
	"N": Color("7e4a22"),  # crust dark
	"i": Color("efe6d2"),  # sack cloth / plaster
	"I": Color("cfc3a6"),  # sack shade
	"j": Color("5aa9e6"),  # water
	"J": Color("8fcaf2"),  # water light
	"A": Color("3a3d47"),  # tarred tower
	"D": Color("5a5f6d"),  # tarred tower, lit side
	"H": Color("262830"),  # tarred tower, shade
	"1": Color("8f8068"),  # waste rock
	"2": Color("776a55"),  # waste rock, dark
	"3": Color("a8987c"),  # waste rock, light
	"4": Color("5a4e3e"),  # waste rock, darkest
	"K": Color("e0702c"),  # furnace glow
	"5": Color("a8552e"),  # rust (iron vein)
	"6": Color("d9864a"),  # rust, light
	"7": Color("6e3220"),  # rust, dark
	"8": Color("1c1c22"),  # coal
	"9": Color("4a4c58"),  # coal, glinting
}

const TREE_ROUND = [
	".....kkkk.....",
	"...kkGGlGkk...",
	"..kGGlLlGGGk..",
	".kGGlLlGGgGGk.",
	".kGlGGGGGgGGk.",
	"kGGGGGgGGlGgGk",
	"kGlGGGGGlLGgGk",
	"kGGGgGGGGlGGgk",
	"kgGGGGGgGGGggk",
	".kgGGgGGGGggk.",
	".kggGGGgGgggk.",
	"..kkggggggkk..",
	"....kkbbkk....",
	".....kbbk.....",
	".....kbbk.....",
	"....kbbbbk....",
	"....kkkkkk....",
]

const TREE_PINE = [
	".....kk.....",
	"....kGlk....",
	"....kGGk....",
	"...kGlGgk...",
	"...kGGGgk...",
	"..kGlGGGgk..",
	"..kkGGGgkk..",
	"..kGlGGGgk..",
	".kGlGGGGggk.",
	".kGGGGGGggk.",
	".kkGGGGGgkk.",
	".kGlGGGGggk.",
	"kGlGGGGGGggk",
	"kGGGGGGGgggk",
	"kkkggggggkkk",
	"...kkkkkk...",
	".....bb.....",
	"....kbbk....",
	"....kkkk....",
]

const SAPLING = [
	[
		"......",
		"......",
		"..l...",
		"..gl..",
		"..b...",
		".kbk..",
	],
	[
		"..ll....",
		".lGLl...",
		".GGlG...",
		"..gG.l..",
		"...bgl..",
		"...b....",
		"..kbk...",
	],
	[
		"...kkk....",
		"..kGlGk...",
		".kGlLlGk..",
		".kGGlGgk..",
		".kgGGggk..",
		"..kgggk...",
		"....b.....",
		"....b.....",
		"...kbk....",
	],
]

# The worker who carries goods along the roads: the player's own character, 8x10, in his
# own colours. Walking, carrying with both arms up, and resting.
const WORKER_PAL = {
	"a": Color("a07d32"), "b": Color("c39b42"),   # hair, shadow and lit
	"c": Color("f8c77a"), "d": Color("f0b169"), "g": Color("e4a863"), "h": Color("f0bd6e"), "n": Color("efaf6a"),   # skin
	"e": Color("2c7ec2"),                         # eyes
	"f": Color("4c2f1d"),                         # collar
	"i": Color("4d4628"), "j": Color("5a6441"), "m": Color("435133"),   # green tunic
	"k": Color("734a2d"), "l": Color("7b5234"), "o": Color("502f1c"),   # leather and belt
	"p": Color("555555"),                         # boots
}
const WORKER_HEAD = ["..abbb..", ".abccc..", ".adece..", ".adccc..", "faghhh.."]
const WORKER_WALK = [
	["ijkjjlmj", "jjklllmn", "nooooo..", ".ikkll..", ".pp..pp."],   # striding
	["ijkjjlmj", "njklllmj", ".ooooo.n", "..ikl...", "..ppp..."],   # passing, arms swung
]
const WORKER_CARRY = [   # both hands up to the load on his head
	["n.abbbn.", "jabcccj.", "jadecej.", ".adccc..", ".aghhh..", ".jkjjl..", ".jklll..", ".ooooo..", ".ikkll..", ".pp..pp."],
	["n.abbbn.", "jabcccj.", "jadecej.", ".adccc..", ".aghhh..", ".jkjjl..", ".jklll..", ".ooooo..", "..ikl...", "..ppp..."],
]
const WORKER_SIT = ["ijkjjlmj", "jjklllmn", "nooooo..", ".pkkllp."]

const LOG = [
	".kkkkkk.",
	"kpWwWwWk",
	"kPwWwWwk",
	".kkkkkk.",
]

const PLANK = [
	"kkkkkkkk",
	"kppppppk",
	"kPPPPPPk",
	"kkkkkkkk",
]

const FLAG = [
	[
		"k......",
		"kffffk.",
		"kfyfffk",
		"kFFFFk.",
		"k......",
		"k......",
		"k......",
		"k......",
		"k......",
		"k......",
	],
	[
		"k......",
		"kfffk..",
		"kfyffk.",
		"kFFFFFk",
		"k..kkk.",
		"k......",
		"k......",
		"k......",
		"k......",
		"k......",
	],
]

const LOG_PILE = [
	"..kkk..",
	".kpWpk.",
	"kkkkkkk",
	"kpWkpWk",
	"kkkkkkk",
]

const FENCED_SPROUT = [
	"...l...",
	"..lGl..",
	"...g...",
	"...b...",
	"kwkwkwk",
	"kwkwkwk",
]

# Goods have a 1px clear margin; outline() adds their dark edge.
const STONE = [
	"..........",
	"...SSSs...",
	"..SSssssd.",
	"..Sssssdd.",
	"..sssdddd.",
	"..........",
]

const WHEAT = [
	"..........",
	"..Z.Z.Z...",
	"..zZzZz...",
	"...zzz....",
	"...YwY....",
	"...zYz....",
	"..z.Y.z...",
	"..........",
]

const FLOUR = [   # a flour sack: gathered top tied with cord, a slumped base and a wheat stamp
	"..........",
	"...iIiI...",
	"...wwww...",
	"...iiiI...",
	"..iiizzI..",
	".iiizYiII.",
	".iizYiiII.",
	".iiYiiiII.",
	"..IIIIII..",
	"..........",
]

const WATER = [   # a pail of water: arched handle, blue showing at the rim, staves and iron hoops
	"..........",
	"...MMMM...",
	"..M....M..",
	".M......M.",
	".wJJjJjjw.",
	".mMMMMMMM.",
	"..WwWwWw..",
	"..WwWwWw..",
	"..mMMMMM..",
	"..........",
]
const WATER_GAP = [Rect2i(3, 2, 4, 1), Rect2i(2, 3, 6, 1)]   # see through under the handle

const BREAD = [
	"..........",
	"...OOOO...",
	"..OBOBOO..",
	"..BOBOBB..",
	"..NNNNNN..",
	"..........",
]

const FISH = [
	"..........",
	"...UUUU..U",
	"..UkUUUUUU",
	"..uuuuuuuu",
	"...uuuu..u",
	"..........",
]

const MEAT = [
	"..........",
	"...ff.....",
	"..fRRf....",
	"..fRfff...",
	"..ffffF...",
	"...FFFSS..",
	"......SSS.",
	"..........",
]

# A pig, side on and facing right: pink, with a floppy ear, a snout and a curly tail. Its
# colours are in PIG_PAL; the walking pigs in the pig farm's pen are the same pig in two
# steps, and the piglets a smaller one.
const PIG_PAL = {"Q": Color("e3949a"), "V": Color("f6c3bb"), "X": Color("b8656f"), "+": Color("8e4552")}
const PIG = [
	"..........",
	"......XQ..",
	"..VVVVVQX.",
	"X.VVVVVVxQ",
	".XVVVVVVQX",
	"..QQQQQQQ.",
	"..XQ..XQ..",
	"..........",
]
const PEN_PIG = [
	".....Q.",
	"..VVVVQ",
	"X.QVVxX",
	"..X..X.",
]
const PEN_PIG_STEP = "...X..X"   # legs mid-stride
const PIGLET = [
	"..VVVQ",
	"X.QVxX",
	"..X.X.",
]
const PIGLET_STEP = "...X.X"

# A bundle of smoked rations, tied with string.
const RATIONS = [   # rations: a wicker basket packed with a ham and a fish, tail up
	"..........",
	".SS...U.U.",
	"..Sf...U..",
	"..fRf..Uu.",
	".fRRff.Uu.",
	".ffffFuuu.",
	".ZZZZZZZZ.",
	".zYzYzYzY.",
	"..YYYYYY..",
	"..........",
]

# Coal: black lumps with a dull sheen.
const COAL = [
	"..........",
	"....MD....",
	"..DMADAD..",
	"..ADDAHDA.",
	"..HAHHAHH.",
	"..........",
]

# Iron ore: grey stone shot through with rust.
const IRONORE = [
	"..........",
	"...SsB....",
	"..SsBNsS..",
	"..sBsdNBs.",
	"..dNddBdd.",
	"..........",
]

# Iron: two smelted bars, one on the other.
const IRON = [
	"..........",
	"....mmmm..",
	"...MMMMMd.",
	"..mmmmmd..",
	"..MMMMMdd.",
	"..........",
]

# Tools: a hammer and an axe, crossed.
const TOOLS = [
	"..........",
	".MMm...Mm.",
	".MMmW.WMM.",
	"....WW....",
	"....WW....",
	"...W..W...",
	"..W....W..",
	"..........",
]

# A pond, for build-menu buttons.
const POND = [
	"..........",
	"..l.......",
	".lG.......",
	".GUUUUUU..",
	".UuuUuuuU.",
	".uuuuuuuu.",
	"..uuuuuu..",
	"..........",
]

var tex = {}      # name -> its patch of the sprite sheet (AtlasTexture), at 1x
var imgs = {}     # name -> Image at 1x


func build() -> void:
	_add("tree_round", _soften(grid(TREE_ROUND)))
	_add("tree_pine", _soften(grid(TREE_PINE)))
	# More trees for variety: tall ones (tree_pine1-4) and round ones (tree_round1-4).
	_add("tree_pine1", _conifer(11, 23, 5, FOLIAGE.fir, 3))
	_add("tree_pine2", _conifer(13, 20, 4, FOLIAGE.spruce, 3))
	_add("tree_pine3", _conifer(11, 18, 3, FOLIAGE.larch, 3))
	_add("tree_pine4", _column(7, 22, FOLIAGE.cypress, 3))
	_add("tree_round1", _broadleaf(16, 17, [[6, 6, 4.5], [11, 5, 4.5], [8.5, 8, 5.5], [4, 9, 3.5], [13, 9, 3.5]], FOLIAGE.oak, false))
	_add("tree_round2", _broadleaf(11, 18, [[5.5, 5, 4.0], [3.8, 8.5, 3.3], [7.2, 8.5, 3.3], [5.5, 11, 3.0]], FOLIAGE.birch, false))
	_add("tree_round3", _broadleaf(14, 16, [[7, 6, 5.5], [3.8, 8.5, 3.5], [10.2, 8.5, 3.5]], FOLIAGE.beech, false))
	_add("tree_round4", _broadleaf(15, 16, [[5, 5, 4.0], [10, 6, 4.5], [7.5, 9, 5.0]], FOLIAGE.lime, false))
	for i in SAPLING.size():
		_add("sapling%d" % i, _soften(grid(SAPLING[i])))
	for i in WORKER_WALK.size():
		_add("carrier%d" % i, _worker(WORKER_HEAD + WORKER_WALK[i]))
	for i in WORKER_CARRY.size():
		_add("carry%d" % i, _worker(WORKER_CARRY[i]))
	# Resting: a breath (knees bend, so he dips a pixel), a stretch, and sitting down.
	var breath = WORKER_HEAD + WORKER_WALK[0]
	breath.remove_at(8)
	_add("rest_breath", _worker(breath))
	_add("rest_stretch", _worker(WORKER_CARRY[1]))
	_add("rest_sit", _worker(WORKER_HEAD + WORKER_SIT))
	var look = WORKER_HEAD + WORKER_SIT
	look[2] = ".aecec.."   # glancing aside
	_add("rest_look", _worker(look))
	for i in FLAG.size():
		var fl = grid(FLAG[i])
		# A soft shadow cast to the right of the pole's foot.
		fl.set_pixel(1, 9, Color(0.05, 0.08, 0.04, 0.4))
		fl.set_pixel(2, 9, Color(0.05, 0.08, 0.04, 0.3))
		fl.set_pixel(3, 9, Color(0.05, 0.08, 0.04, 0.15))
		_add("flag%d" % i, fl)
	_add("log", grid(LOG))
	_add("plank", grid(PLANK))
	_add("log_c", _soften(grid(LOG)))   # on the map: no dark edges
	_add("plank_c", _soften(grid(PLANK)))
	for name in ["stone", "wheat", "flour", "water", "bread", "fish", "meat", "rations", "pond",
			"coal", "ironore", "iron", "tools", "beer"]:
		var g = grid({"stone": STONE, "wheat": WHEAT, "flour": FLOUR, "water": WATER, "bread": BREAD,
			"fish": FISH, "meat": MEAT, "rations": RATIONS, "pond": POND, "coal": COAL, "ironore": IRONORE,
			"iron": IRON, "tools": TOOLS, "beer": BEER}[name])
		var gap = WATER_GAP if name == "water" else []
		_add(name + "_c", _carried(g, gap))
		outline(g)
		for r in gap:   # outline() closes gaps; open them again
			g.fill_rect(r, Color(0, 0, 0, 0))
		_add(name, g)
	var pig = _pig_grid(PIG)
	_add("pig_c", _carried(pig))
	outline(pig)
	_add("pig", pig)
	_add("rock_big", _rock(16, 12, 1))
	_add("rock_small", _rock(11, 8, 2))
	# More boulders (rock_big1-3), each with a worn-down small version.
	_add("rock_big1", _rock(15, 11, 5, "mossy"))
	_add("rock_small1", _rock(11, 8, 6, "mossy"))
	_add("rock_big2", _rock(19, 8, 7, "slab"))
	_add("rock_small2", _rock(13, 6, 8, "slab"))
	_add("rock_big3", _rock(12, 15, 9, "crag"))
	_add("rock_small3", _rock(9, 10, 10, "crag"))
	# Ore boulders on the wastes: two shapes each, full and worked down.
	for kind in ["coal", "iron"]:
		var n = 20 if kind == "coal" else 30
		_add("ore_%s0" % kind, _ore_rock(16, 12, n + 1, kind, "plain"))
		_add("ore_%s1" % kind, _ore_rock(14, 13, n + 2, kind, "crag"))
		_add("ore_%s_low0" % kind, _ore_rock(11, 8, n + 3, kind, "plain"))
		_add("ore_%s_low1" % kind, _ore_rock(10, 9, n + 4, kind, "crag"))
		_add("ore_%s" % kind, imgs["ore_%s0" % kind])
	for st in 3:
		_add("field%d" % st, _field(st))
	_add("farm", _farmhouse())
	_add("bakery", _bakery())
	_add("quarry", _quarry())
	_add("well", _well())
	_add("mill", _mill_base())
	for f in 4:
		_add("mill_sails%d" % f, _mill_sails(f * PI / 8.0))
	var icon: Image = imgs["mill"].duplicate()
	blit(icon, imgs["mill_sails2"], 0, 0)
	_add("mill_icon", icon)
	_add("build_icon", _build_icon())
	_add("flag_icon", _flag_icon())
	_add("dist_icon", _dist_icon())
	for n in [1, 2, 3]:
		_add("speed%d" % n, _speed_icon(n))
	_add("speed_half", _speed_icon(1, 0.5))
	for on in [true, false]:
		_add("sound_" + ("on" if on else "off"), _speaker_icon(on))
		_add("music_" + ("on" if on else "off"), _note_icon(on))
	_add("new_map", _map_icon())
	_add("zoom_in", _zoom_icon(true))
	_add("zoom_out", _zoom_icon(false))
	_add("demo", _framed(grid([
		"......Z......",
		".....ZZy.....",
		".....ZZy.....",
		"ZZZZZZZyyyyyY",
		".ZZZZZZyyyyY.",
		"..ZZZZZyyyY..",
		"...ZZZyyyY...",
		"...ZZyyyyY...",
		"..ZZyY.yyYY..",
		"..ZyY...yYY..",
		".ZY.......YY.",
	])))
	_add("post", grid(["kkkk", "kffk", "kFFk", "kWwk", "kWwk", "kWwk", "kWwk", "kkkk"]))
	_add("watchtower", _watchtower())
	# The "makes" arrow on build buttons.
	_add("arrow", grid(["....y..", "....yy.", "yyyyyyy", "....yy.", "....y.."]))
	_add("hq", _hq())
	_add("woodcutter", _woodcutter())
	_add("forester", _forester())
	_add("sawmill", _sawmill(0))
	for f in 4:   # the water wheel turning, frame by frame
		_add("sawmill_turn%d" % f, _sawmill(f))
	_add("fisher", _fisher())
	_add("hunter", _hunter())
	_add("smokehouse", _smokehouse())
	_add("coalmine", _mine("coal"))
	_add("ironmine", _mine("ironore"))
	_add("smelter", _smelter())
	_add("toolmaker", _toolmaker())
	_add("scaffold", _scaffold())
	_add("storehouse", _storehouse())
	_add("marketplace", _marketplace())
	var bubble = grid([   # over the merchant's head while he is at the market: a gold coin
		".iiiiiiiii.",
		"iiiiyyyiiii",
		"iiiyZZyYiii",
		"iiiyZyyYiii",
		"iiiyyyyYiii",
		"iiiiYYYiiii",
		".iiiiiiiii.",
		"..iii......",
		"..i........",
	])
	soft_outline(bubble)
	_add("trade_bubble", bubble)
	for f in 3:   # the merchant and his mule: two walking frames and one standing
		_add("merchant%d" % f, _merchant(f))
	_add("pigfarm", _pigfarm())
	_add("pigfarm_fence", _pigfarm_fence())
	_add("butcher", _butcher())
	for step in 2:   # the pigs in the pen, walking
		_add("pig_walk%d" % step, _pen_pig(PEN_PIG, "" if step == 0 else PEN_PIG_STEP))
		_add("piglet_walk%d" % step, _pen_pig(PIGLET, "" if step == 0 else PIGLET_STEP))
	# The highlands: mountains, granite and gold-veined boulders, sheep, their goods and buildings.
	# Mountains are drawn over a footprint of whole tiles: 4 by 2, 3 by 2, 4 by 2 and 2 by 2.
	_add("mountain0", _mountain(64, 32, [[23, 16, 40, 22], [44, 15, 32, 19]], 3))
	_add("mountain1", _mountain(48, 32, [[24, 15, 44, 23]], 7))
	_add("mountain2", _mountain(64, 32, [[15, 17, 26, 14], [33, 14, 33, 17], [50, 17, 23, 13]], 11))
	_add("mountain3", _mountain(32, 32, [[16, 16, 24, 15]], 13))
	_add("ore_granite0", _granite_rock(16, 12, 51, "plain"))
	_add("ore_granite1", _granite_rock(16, 14, 52, "tor"))
	_add("ore_granite_low0", _granite_rock(11, 8, 53, "plain"))
	_add("ore_granite_low1", _granite_rock(11, 9, 54, "tor"))
	_add("ore_gold0", _gold_rock(16, 12, 61, "plain"))
	_add("ore_gold1", _gold_rock(14, 13, 62, "crag"))
	_add("ore_gold_low0", _gold_rock(11, 8, 63, "plain"))
	_add("ore_gold_low1", _gold_rock(10, 9, 64, "crag"))
	for name in ["granite", "wool", "cloth", "goldore", "coins"]:
		var hg = _hl_grid({"granite": GRANITE, "wool": WOOL, "cloth": CLOTH, "goldore": GOLDORE, "coins": COINS}[name])
		_add(name + "_c", _carried(hg))
		outline(hg)
		_add(name, hg)
	for step in 2:   # sheep on the hills: two steps of walking, and grazing
		_add("sheep_walk%d" % step, _sheep(SHEEP, [] if step == 0 else SHEEP_STEP))
	_add("sheep_graze", _sheep(SHEEP_GRAZE, []))
	_add("granitequarry", _granitequarry())
	_add("goldmine", _goldmine())
	_add("mint", _mint())
	_add("guildhall", _guildhall())
	_add("sheepfarm", _sheepfarm())
	_add("weaver", _weaver())
	_add("brewery", _brewery())
	_add("inn", _inn())
	for f in 4:   # the drinkers on the inn's bench: in their laps, drinking, a toast
		_add("inn_drinkers%d" % f, _inn_drinkers(f))
	_add("cheer_note", _cheer_note(false))   # drifting up over buildings the inn cheers on
	_add("cheer_notes", _cheer_note(true))
	# Buildings stand square on the ground with grass at their feet.
	for n in ["hq", "woodcutter", "forester", "sawmill", "sawmill_turn0", "sawmill_turn1", "sawmill_turn2", "sawmill_turn3", "quarry", "well", "farm", "mill", "bakery", "fisher", "hunter", "smokehouse", "smelter", "toolmaker", "watchtower", "marketplace", "pigfarm", "butcher", "brewery", "inn", "mint", "sheepfarm", "weaver"]:
		_ground_building(imgs[n], n in SOFT_EDGED)
		tex[n] = ImageTexture.create_from_image(imgs[n])
	# The grass tufts at every building's foot in the meadow's own greens, not the brighter leaf
	# greens, so they blend into the ground around them.
	for n in ["hq", "woodcutter", "forester", "sawmill", "sawmill_turn0", "sawmill_turn1", "sawmill_turn2", "sawmill_turn3", "quarry", "well", "farm", "mill", "bakery", "fisher", "hunter", "smokehouse", "smelter", "toolmaker", "watchtower", "coalmine", "ironmine", "scaffold", "storehouse", "marketplace", "pigfarm", "butcher", "brewery", "inn", "granitequarry", "goldmine", "mint", "sheepfarm", "weaver"]:
		if imgs.has(n):
			_meadow_tufts(imgs[n])
			tex[n] = ImageTexture.create_from_image(imgs[n])
	for n in imgs.keys():   # and round the boulders and ore rocks
		if n.begins_with("rock_") or n.begins_with("ore_"):
			_meadow_tufts(imgs[n])
			tex[n] = ImageTexture.create_from_image(imgs[n])
	build_river()
	var inn_icon: Image = imgs["inn"].duplicate()   # the inn with its drinkers, for its build button
	blit(inn_icon, imgs["inn_drinkers0"], 0, 0)
	_add("inn_icon", inn_icon)
	_add("shadow_s", _shadow(14, 5))
	_add("shadow_xs", _shadow(9, 3))
	_add("shadow_l", _shadow(24, 7))
	_add("cursor", _cursor("y"))
	_add("cursor_red", _cursor("f"))
	_add("remove_icon", _remove_icon())
	_add("road_icon", _road_icon())
	_ui_parts()
	_pack_atlas()


# Puts every sprite on one big sheet and points each texture at its patch of it, so the map's
# hundreds of sprites can be drawn in a few batches instead of one draw call each (which is
# what makes phones slow). Rows of sprites, tallest first, with clear gaps between them.
func _pack_atlas() -> void:
	var names = imgs.keys()
	names.sort_custom(func(a, b): return imgs[a].get_height() > imgs[b].get_height())
	var width = 1024
	var gap = 2
	var spots = {}
	var x = gap
	var y = gap
	var row_h = 0
	for n in names:
		var im: Image = imgs[n]
		if x + im.get_width() + gap > width:
			x = gap
			y += row_h + gap
			row_h = 0
		spots[n] = Vector2i(x, y)
		x += im.get_width() + gap
		row_h = maxi(row_h, im.get_height())
	var sheet = Image.create(width, y + row_h + gap, false, Image.FORMAT_RGBA8)
	for n in names:
		var im: Image = imgs[n]
		if im.get_format() != Image.FORMAT_RGBA8:
			im = im.duplicate()
			im.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), spots[n])
	var sheet_tex = ImageTexture.create_from_image(sheet)
	for n in names:
		var at = AtlasTexture.new()
		at.atlas = sheet_tex
		at.region = Rect2(spots[n], imgs[n].get_size())
		tex[n] = at


func _add(name: String, img: Image) -> void:
	imgs[name] = img
	tex[name] = ImageTexture.create_from_image(img)


# A copy of a sprite scaled up by a whole number, for UI icons.
func scaled(name: String, s: int) -> ImageTexture:
	var img: Image = imgs[name].duplicate()
	img.resize(img.get_width() * s, img.get_height() * s, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


# The worker from his own palette, with a soft shaded edge so he stands out on the grass.
func _worker(rows: Array) -> Image:
	var img = Image.create(rows[0].length() + 2, rows.size() + 2, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in rows[y].length():
			var ch = rows[y][x]
			if ch != ".":
				img.set_pixel(x + 1, y + 1, WORKER_PAL[ch] if ch != "e" else WORKER_PAL["c"])
	soft_outline(img)   # with the eyes skin-coloured, so the edge beside an eye isn't blue
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "e":
				img.set_pixel(x + 1, y + 1, WORKER_PAL["e"])
	return img


func grid(rows: Array) -> Image:
	var w: int = rows[0].length()
	var img = Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var row: String = rows[y]
		if row.length() != w:
			push_error("art: row %d is %d wide, expected %d: %s" % [y, row.length(), w, row])
		for x in mini(w, row.length()):
			var ch = row[x]
			if ch == ".":
				continue
			if not PAL.has(ch):
				push_error("art: unknown colour '%s'" % ch)
				continue
			img.set_pixel(x, y, PAL[ch])
	return img


# ---------------------------------------------------------------- painting helpers

func fill(img: Image, x0: int, y0: int, x1: int, y1: int, ch: String) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			img.set_pixel(x, y, PAL[ch])


func px(img: Image, x: int, y: int, ch: String) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, PAL[ch])


func blit(dst: Image, src: Image, x: int, y: int) -> void:
	dst.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(x, y))


# Gives every opaque shape a 1px dark outline on its transparent sides.
func outline(img: Image) -> void:
	var w = img.get_width()
	var h = img.get_height()
	var add = []
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.0:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and img.get_pixel(n.x, n.y).a > 0.0 and img.get_pixel(n.x, n.y) != PAL["k"]:
					add.append(Vector2i(x, y))
					break
	for p in add:
		img.set_pixel(p.x, p.y, PAL["k"])


# A gable roof: apex at (cx, top), eaves `half` pixels either side at `bottom`.
# Light falls from the left; alternate rows are darker to read as tiles.
func roof(img: Image, cx: float, top: int, bottom: int, half_bottom: int, base: String, light: String, dark: String) -> void:
	var rows = bottom - top
	for y in range(top, bottom + 1):
		var half = 1.0 + float(y - top) / float(rows) * (half_bottom - 1)
		var x0 = int(round(cx - half))
		var x1 = int(round(cx + half)) - 1
		for x in range(x0, x1 + 1):
			var ch = base
			if (y - top) % 3 == 2:
				ch = dark
			elif x < cx - 1 and x <= x0 + 2:
				ch = light
			px(img, x, y, ch)
	for x in range(int(round(cx - half_bottom)), int(round(cx + half_bottom))):
		px(img, x, bottom, dark)


# Timber-framed walls with plank lines, a door and a lit window.
func timber_walls(img: Image, x0: int, y0: int, x1: int, y1: int) -> void:
	fill(img, x0, y0, x1, y1, "W")
	for y in range(y0 + 2, y1 + 1, 3):
		for x in range(x0, x1 + 1):
			px(img, x, y, "w")
	for y in range(y0, y1 + 1):
		px(img, x0, y, "w")
		px(img, x1, y, "w")


func door(img: Image, x: int, y_bottom: int, w: int, h: int) -> void:
	fill(img, x - 1, y_bottom - h, x + w, y_bottom, "k")
	fill(img, x, y_bottom - h + 1, x + w - 1, y_bottom, "w")
	for yy in range(y_bottom - h + 1, y_bottom + 1):
		px(img, x + w / 2, yy, "b")
	px(img, x + w - 1 - (1 if w > 2 else 0), y_bottom - h / 2, "y")


func window(img: Image, x: int, y: int) -> void:
	fill(img, x - 1, y - 1, x + 3, y + 3, "k")
	fill(img, x, y, x + 2, y + 2, "o")
	px(img, x + 1, y, "k")
	px(img, x + 1, y + 1, "k")
	px(img, x + 1, y + 2, "k")
	px(img, x, y + 1, "k")
	px(img, x + 2, y + 1, "k")


# ---------------------------------------------------------------- buildings

func _house(r: String, rl: String, rd: String, chimney: bool, extra: Callable) -> Image:
	var img = Image.create(25, 23, false, Image.FORMAT_RGBA8)
	if chimney:
		fill(img, 15, 3, 17, 8, "s")
		fill(img, 15, 3, 17, 3, "d")
	timber_walls(img, 4, 12, 19, 21)
	roof(img, 12.0, 2, 12, 10, r, rl, rd)
	outline(img)
	door(img, 10, 21, 4, 6)
	window(img, 6, 14)
	window(img, 16, 14)
	extra.call(img)
	return img


# A farmhouse: a deep, rounded thatch over plaster and timber walls, a stone chimney,
# and a sheaf of the wheat it grows by the wall.
func _farmhouse() -> Image:
	var img = Image.create(28, 21, false, Image.FORMAT_RGBA8)
	# Walls: plaster between timbers; the right-hand bay is in shade.
	fill(img, 4, 11, 21, 18, "i")
	fill(img, 14, 11, 21, 18, "I")
	for x in [4, 13, 21]:
		fill(img, x, 11, x, 18, "w")
	px(img, 4, 11, "W"); px(img, 13, 11, "W")
	# Stone footing, half hidden in the grass.
	for x in range(4, 22):
		px(img, x, 18, ["s", "S", "s", "G", "s", "l", "G"][x % 7])
	for x in [6, 11, 17]:
		px(img, x, 17, "G")
	for x in range(4, 22):                 # the thatch shades the top of the wall
		img.set_pixel(x, 11, _shade(img.get_pixel(x, 11)))
	# Door, plank by plank.
	fill(img, 7, 13, 10, 17, "w")
	for x in [8, 10]:
		fill(img, x, 13, x, 17, "W")
	fill(img, 7, 12, 10, 12, "b")
	px(img, 9, 15, "y")
	# Window with a warm light behind it.
	fill(img, 16, 13, 19, 15, "w")
	fill(img, 17, 14, 18, 14, "o")
	px(img, 17, 13, "o")
	fill(img, 16, 16, 19, 16, "W")
	# Thatch: a rounded mass, light on top, combed into streaks, a ragged eave.
	var bulge = [0, 1, 2, 3, 3, 4, 4, 5, 5]
	for i in bulge.size():
		var y = 2 + i
		var x0 = 7 - bulge[i]
		var x1 = 20 + bulge[i]
		for x in range(x0, x1 + 1):
			var ch = "z"
			if i == 0 or (i <= 3 and x % 3 == 1 and i != 2):
				ch = "Z"                   # sunlit stalks near the top
			elif i >= 3 and x % 3 == 0 and i != 5:
				ch = "Y"                   # combed streaks running down
			if x == x0 or x == x1:
				ch = "Y"
			px(img, x, y, ch)
	for x in range(2, 26):                 # the eave hangs over, ragged
		px(img, x, 10, "Y")
		if x % 3 != 1 and x > 2 and x < 25:
			px(img, x, 11, "Y")
	# A sheaf of wheat leaning on the wall.
	blit(img, grid(WHEAT), 20, 12)
	# Stone chimney standing up through the thatch.
	var out = Image.create(28, 23, false, Image.FORMAT_RGBA8)
	fill(out, 17, 0, 18, 6, "s")
	fill(out, 16, 0, 19, 0, "d")
	px(out, 17, 0, "S"); px(out, 18, 2, "d"); px(out, 17, 4, "d")
	blit(out, img, 0, 2)
	soft_outline(out)
	return out


# The forester's cabin: a little mossy log hut with a stone chimney, tucked in front of
# a tall fir, with a berry bush by the end wall.
func _forester() -> Image:
	var img = Image.create(28, 25, false, Image.FORMAT_RGBA8)
	# Stone chimney.
	fill(img, 15, 1, 16, 7, "s")
	px(img, 15, 1, "S"); px(img, 16, 3, "d"); px(img, 15, 5, "d")
	# Log walls: round logs with seams, cut ends poking out at the corners.
	for y in range(14, 23):
		var seam = (y - 14) % 2 == 1
		fill(img, 3, y, 18, y, "w" if seam else "W")
		if not seam:
			px(img, 2, y, "p"); px(img, 19, y, "P")
	for x in range(2, 20):   # the roof shades the top logs
		img.set_pixel(x, 14, _shade(img.get_pixel(x, 14)))
	# The gable end on the right, in shade: logs under a triangle of logs up to the ridge.
	var side_log = _shade(PAL["W"])
	var side_seam = _shade(PAL["w"])
	for y in range(6, 23):
		var x_from = 20 if y >= 14 else 18 + (y - 5) / 3 + 1
		var x_to = 25 if y >= 14 else 18 + (y - 5) / 3 + int((y - 5) * 0.7)
		for x in range(x_from, x_to + 1):
			img.set_pixel(x, y, side_seam if (y - 14) % 2 != 0 else side_log)
	for x in range(20, 26):   # the eave shades the top of the end wall too
		img.set_pixel(x, 14, _shade(img.get_pixel(x, 14)))
	# Moss creeping up from the ground.
	for c in [[3, 22, "G"], [4, 22, "G"], [3, 21, "l"], [5, 22, "l"], [17, 22, "G"], [18, 22, "G"], [18, 21, "l"], [12, 22, "G"]]:
		px(img, c[0], c[1], c[2])
	# Rounded plank door in a dark frame.
	fill(img, 5, 17, 10, 22, "T")
	fill(img, 6, 16, 9, 16, "T")
	fill(img, 6, 17, 9, 22, "w")
	fill(img, 7, 18, 7, 22, "b")
	fill(img, 6, 17, 6, 17, "T"); fill(img, 9, 17, 9, 17, "T")
	px(img, 7, 17, "W"); px(img, 6, 18, "W")
	px(img, 9, 20, "y")
	# Window with a flower box.
	fill(img, 12, 16, 15, 18, "w")
	fill(img, 13, 17, 14, 17, "o")
	fill(img, 12, 20, 15, 20, "b")
	px(img, 12, 19, "f"); px(img, 13, 19, "l"); px(img, 14, 19, "y"); px(img, 15, 19, "l")
	# Roof of wooden shingles, thick with moss, the left end sloping down.
	for y in range(5, 14):
		var x0 = 8 - (y - 5)
		var x1 = 18 + (y - 5) / 3
		for x in range(x0, x1 + 1):
			var ch = "b" if (y % 2 == 0 and (x + y / 2) % 3 == 0) else "w"
			if x == x0:
				ch = "W"
			elif x == x1:
				ch = "b"   # the barge board along the gable
			px(img, x, y, ch)
	# A few soft clumps of moss on the shingles.
	for c in [[9, 5, "l"], [10, 5, "l"], [9, 6, "G"], [10, 6, "G"], [11, 6, "l"], [10, 7, "g"],
			[15, 8, "l"], [16, 8, "G"], [15, 9, "G"], [16, 9, "G"], [17, 9, "l"], [16, 10, "g"],
			[5, 10, "l"], [6, 10, "G"], [4, 11, "G"], [5, 11, "G"], [6, 11, "g"]]:
		px(img, c[0], c[1], c[2])
	for x in range(0, 21):   # thick eave in shadow, darker than the logs below it
		img.set_pixel(x, 13, _shade(PAL["b"]))
		var above = img.get_pixel(x, 12)
		if above.a > 0.0 and above != PAL["G"] and above != PAL["l"] and above != PAL["g"]:
			img.set_pixel(x, 12, above.lerp(_shade(above), 0.6))
		if x % 7 == 3:
			px(img, x, 13, "g")
	# Footing, half hidden in the grass.
	for x in range(2, 26):
		px(img, x, 23, ["s", "G", "s", "l", "G"][x % 5])
	# A tall fir from the woods grows right behind, on the right, rising over the roof
	# (the same tree as on the map, drawn without its dark outline).
	var out = Image.create(36, 29, false, Image.FORMAT_RGBA8)
	blit(out, _conifer(11, 23, 5, FOLIAGE.fir, 3, false), 22, 2)
	blit(out, img, 3, 4)
	# A little berry bush against the end wall.
	var bush = [
		"...lL...",
		"..lGlGl.",
		".lGfGGlG",
		"lGGGgfGg",
		"GgfGGGgg",
		".gGgFgg.",
	]
	for y in bush.size():
		for x in bush[y].length():
			if bush[y][x] != ".":
				px(out, 24 + x, 22 + y, bush[y][x])
	soft_outline(out)
	return out


# The fisher's hut: a little board shack on stilts over the water, with a lean-to roof,
# a deck, and the catch hanging to dry.
func _fisher() -> Image:
	var img = Image.create(29, 24, false, Image.FORMAT_RGBA8)
	# Stilts down into the water.
	for x in [5, 9, 13, 17, 22]:
		fill(img, x, 18, x, 22, "w")
	# Deck.
	fill(img, 3, 17, 25, 17, "W")
	fill(img, 3, 18, 25, 18, "w")
	# Board walls.
	for y in range(9, 17):
		for x in range(4, 17):
			px(img, x, y, "w" if x % 3 == 1 else "W")
	for x in range(4, 17):
		img.set_pixel(x, 9, _shade(img.get_pixel(x, 9)))
	fill(img, 7, 12, 9, 16, "T")   # open doorway
	fill(img, 7, 11, 9, 11, "w")
	fill(img, 12, 11, 14, 13, "w")
	fill(img, 13, 12, 13, 12, "o")
	px(img, 12, 12, "o")
	# Lean-to roof of weathered shingles, high at the back, low at the front.
	var slate = PAL["u"].lerp(PAL["s"], 0.45)
	for x in range(2, 19):
		var top = 3 + (x - 2) / 4
		for y in range(top, 9):
			var c = slate
			if y == top:
				c = slate.lerp(PAL["S"], 0.35)
			elif (y + x / 4) % 2 == 0:
				c = _shade(slate).lerp(slate, 0.5)
			img.set_pixel(x, y, c)
		img.set_pixel(x, 8, _shade(slate))
	# Drying rack on the deck, two fish hung by the tail.
	for x in [19, 25]:
		fill(img, x, 9, x, 16, "w")
	fill(img, 19, 9, 25, 9, "W")
	for x in [21, 23]:
		px(img, x, 10, "M")
		fill(img, x, 11, x, 13, "m")
		px(img, x, 14, "M")
	# A basket on the deck.
	fill(img, 20, 15, 24, 16, "B")
	fill(img, 20, 16, 24, 16, "N")
	px(img, 21, 15, "m"); px(img, 23, 15, "m")
	# The water, one bright row with a glint.
	for x in range(0, 27):
		px(img, x, 22, "J" if x % 6 == 2 else "j")
	soft_outline(img, [Rect2i(20, 10, 5, 5)])   # see through the rack between the fish
	return img


# The hunter's lodge: a steep A-frame of shingles reaching to the ground, antlers on the
# peak, and a hide stretched to dry beside it.
func _hunter() -> Image:
	var img = Image.create(29, 24, false, Image.FORMAT_RGBA8)
	var cx = 11.5
	var recess = _shade(PAL["b"])   # the gable wall, deep under the eaves
	for y in range(2, 23):
		var half = (y - 1) * 0.55
		for x in range(0, 23):
			var dx = x + 0.5 - cx
			if absf(dx) > half:
				continue
			if absf(dx) > half - 3.0 or y < 5:
				# Shingles: lit on the left slope, in shade on the right.
				var ch = "W" if dx < 0 else "w"
				if (y % 2 == 0) and (x + y / 2) % 3 == 0:
					ch = "w" if dx < 0 else "b"
				if dx < 0 and absf(dx) > half - 1.0:
					ch = "p"   # the sunny edge
				px(img, x, y, ch)
			else:
				img.set_pixel(x, y, recess.lerp(_shade(recess), 0.5) if x % 3 == 0 else recess)
	px(img, 11, 1, "w"); px(img, 12, 1, "w")
	# Plank door.
	fill(img, 10, 18, 13, 22, "W")
	fill(img, 11, 18, 11, 22, "w")
	px(img, 13, 19, "w")
	px(img, 12, 20, "y")
	# A small lit window over the door.
	fill(img, 11, 13, 12, 14, "o")
	# A hide stretched on a frame of poles, tied out at its corners.
	for x in [22, 27]:
		fill(img, x, 11, x, 22, "w")
	fill(img, 22, 11, 27, 11, "W")
	fill(img, 22, 20, 27, 20, "W")
	for q in [[23, 12], [26, 12], [23, 19], [26, 19]]:
		px(img, q[0], q[1], "B")
	for y in range(13, 19):
		var inset = 1 if y == 13 or y == 18 else 0
		for x in range(23 + inset, 27 - inset):
			px(img, x, y, "O" if x < 25 else "B")
	px(img, 24, 15, "N"); px(img, 25, 17, "N")
	# Antlers mounted on the peak.
	var out = Image.create(29, 27, false, Image.FORMAT_RGBA8)
	blit(out, img, 0, 3)
	for q in [[8, 0], [15, 0], [8, 1], [10, 1], [13, 1], [15, 1], [9, 2], [10, 2], [13, 2], [14, 2]]:
		px(out, q[0], q[1], "p")
	px(out, 11, 3, "P"); px(out, 12, 3, "P")
	soft_outline(out, [Rect2i(23, 15, 4, 8), Rect2i(9, 0, 6, 2)])   # see through the hide frame and between the tines
	return out


# An open-fronted woodshed: slate roof on timber posts, logs stacked inside, a chopping
# stump with the axe in it, and a bit of fence either side.
func _woodcutter() -> Image:
	var img = Image.create(24, 17, false, Image.FORMAT_RGBA8)
	# Dark inside of the shed, with logs piled on the floor.
	fill(img, 7, 6, 15, 15, "T")
	fill(img, 7, 6, 15, 6, "T")
	# Darker towards the roof: the light only reaches in low.
	var deep = _shade(PAL["T"])
	var shades = [_shade(deep), deep, PAL["T"].lerp(deep, 0.6), PAL["T"].lerp(deep, 0.3)]
	for i in shades.size():
		for x in range(7, 16):
			img.set_pixel(x, 6 + i, shades[i])
	# The same logs it sends out: one on the floor, one stacked behind it.
	var log_img = _soft_log()
	blit(img, log_img, 8, 11)
	blit(img, log_img, 7, 13)
	# Posts, braces and the beam.
	for x0 in [5, 16]:
		fill(img, x0, 5, x0 + 1, 15, "W")
		fill(img, x0 + 1, 5, x0 + 1, 15, "w")
	px(img, 7, 7, "W")
	px(img, 15, 7, "W")
	fill(img, 4, 5, 18, 5, "w")
	# Slate roof: courses of dark tiles, each row overhanging a little more.
	for y in range(1, 5):
		var x0 = 6 - (y - 1) / 2
		var x1 = 16 + (y - 1) / 2
		if y == 1:
			fill(img, x0, y, x1, y, "D")   # the ridge catches the light
			for x in range(x0 + 1, x1, 3):
				px(img, x, y, "s")
		elif y % 2 == 1:
			fill(img, x0, y, x1, y, "A")
		else:
			fill(img, x0, y, x1, y, "D")
			for x in range(x0, x1 + 1):
				if (x + y * 2) % 4 == 0:
					px(img, x, y, "A")
				elif (x + y * 2) % 4 == 1:
					px(img, x, y, "s")
	fill(img, 4, 4, 18, 4, "H")
	# A short chopping block just outside, with the axe bitten into it.
	fill(img, 19, 14, 21, 15, "w")
	px(img, 20, 14, "W")
	fill(img, 19, 13, 21, 13, "p")
	px(img, 19, 11, "m")
	px(img, 19, 12, "m")
	px(img, 20, 12, "M")
	px(img, 20, 11, "W")
	px(img, 21, 10, "W")
	px(img, 22, 9, "W")
	soft_outline(img)
	return img


# The log good with its edge in dark bark instead of black, for drawing inside a building.
func _soft_log() -> Image:
	var img = grid(LOG)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y) == PAL["k"]:
				img.set_pixel(x, y, PAL["W"] if y == 0 else PAL["b"])   # light catches the top
	return img


# A good as seen on the map, carried or waiting at a flag: rimmed in its own shade instead of
# a dark outline, so it sits quietly on the road.
func _carried(g: Image, gap: Array = []) -> Image:
	var img = g.duplicate()
	soft_outline(img, gap)
	return img


# A colour a good step darker and a little cooler: shading in place of a black outline.
func _shade(c: Color) -> Color:
	return Color(c.r * 0.62, c.g * 0.6, c.b * 0.68, c.a)


# Swaps a hand-drawn sprite's black outline pixels for a darker shade of the colour beside
# them, so it matches the soft-edged art.
func _soften(img: Image) -> Image:
	var w = img.get_width()
	var h = img.get_height()
	var swap = {}
	for y in h:
		for x in w:
			if img.get_pixel(x, y) != PAL["k"]:
				continue
			for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
				var n = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h:
					var c = img.get_pixel(n.x, n.y)
					if c.a > 0.0 and c != PAL["k"]:
						swap[Vector2i(x, y)] = _shade(c)
						break
	for p in swap:
		img.set_pixel(p.x, p.y, swap[p])
	return img


# Like outline(), but each edge pixel is a darker shade of the colour beside it.
func soft_outline(img: Image, keep_clear: Array = []) -> void:   # keep_clear: Rect2i gaps to leave open
	var w = img.get_width()
	var h = img.get_height()
	var add = {}
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.0 or keep_clear.any(func(r): return r.has_point(Vector2i(x, y))):
				continue
			for d in [Vector2i(0, -1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, 1)]:
				var n = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and img.get_pixel(n.x, n.y).a > 0.0:
					add[Vector2i(x, y)] = _shade(img.get_pixel(n.x, n.y))
					break
	for p in add:
		img.set_pixel(p.x, p.y, add[p])


# After soft_outline: the edges round anything gold made a warm dark amber, so gold icons
# keep their shape on the wooden buttons.
func amber_edges(img: Image) -> void:
	var golds = [_shade(PAL["y"]), _shade(PAL["Z"]), _shade(PAL["Y"])]
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y) in golds:
				img.set_pixel(x, y, Color("7a4e1c"))


# A timber smokehouse under a slate roof: fish hung in rows over a smouldering fire in the
# open smoking room, a stone chimney trailing smoke, and barrels at either end.
func _smokehouse() -> Image:
	var img = Image.create(34, 26, false, Image.FORMAT_RGBA8)
	# Plank walls.
	for y in range(13, 25):
		for x in range(5, 29):
			px(img, x, y, "w" if x % 3 == 1 else "W")
	fill(img, 5, 13, 28, 13, "b")   # in the shade of the eaves
	# The smoking room: dark and smoky, embers glowing on the floor.
	var deep = PAL["T"]
	for y in range(15, 25):
		var c = _shade(deep) if y < 18 else deep.lerp(_shade(deep), float(24 - y) / 7.0)
		for x in range(8, 21):
			img.set_pixel(x, y, c)
	fill(img, 8, 16, 20, 16, "w")   # the rack
	for x0 in [9, 12, 15, 18]:
		fill(img, x0, 17, x0 + 1, 20, "B")
		px(img, x0, 18, "O")
		px(img, x0 + 1, 20, "N")
		px(img, x0, 21, "N")
		px(img, x0 + 1, 21, "N")
	for q in [[10, 24, "K"], [11, 24, "o"], [13, 24, "K"], [16, 24, "K"], [17, 24, "o"], [12, 23, "K"]]:
		px(img, q[0], q[1], q[2])
	# Posts and the lintel over the smoking room.
	fill(img, 5, 14, 6, 24, "W")
	fill(img, 6, 14, 6, 24, "w")
	fill(img, 21, 14, 22, 24, "W")
	fill(img, 22, 14, 22, 24, "w")
	fill(img, 27, 14, 28, 24, "W")
	fill(img, 28, 14, 28, 24, "w")
	fill(img, 5, 14, 28, 14, "W")
	# Plank door with an iron latch.
	fill(img, 23, 17, 26, 24, "b")
	for x in [24, 26]:
		fill(img, x, 17, x, 24, "w")
	px(img, 25, 21, "M")
	# Stone chimney.
	for y in range(4, 13):
		for x in range(22, 26):
			px(img, x, y, "s" if (x + y) % 3 else "d")
		px(img, 22, y, "S")
	fill(img, 21, 3, 26, 3, "S")
	fill(img, 21, 4, 26, 4, "s")
	# Slate roof: courses of dark tiles, each row overhanging a little more.
	for y in range(6, 13):
		var x0 = [8, 7, 7, 6, 5, 4, 3][y - 6]
		var x1 = 33 - x0
		for x in range(x0, x1 + 1):
			if x >= 22 and x <= 25 and y < 9:
				continue   # the chimney stands in front of the ridge
			var ch = "A"
			if y == 6:
				ch = "D" if x % 3 else "s"
			elif y == 12:
				ch = "H"
			elif y % 2 == 0:
				ch = ["A", "D", "s", "D"][(x + y * 2) % 4]
			img.set_pixel(x, y, PAL[ch] if x > x0 else PAL[ch].lerp(PAL["s"], 0.4))
	# Barrels at either end.
	for bx in [1, 29]:
		fill(img, bx, 19, bx + 3, 19, "P")
		for y in range(20, 25):
			for x in range(bx, bx + 4):
				var ch = "W" if x < bx + 2 else "w"
				if y == 20 or y == 23:
					ch = "M"
				px(img, x, y, ch)
		px(img, bx, 21, "p")
	soft_outline(img)
	# Puffs of smoke drifting off the chimney, room above for them.
	var out = Image.create(34, 29, false, Image.FORMAT_RGBA8)
	blit(out, img, 0, 3)
	img = out
	for q in [[23, 3, "m"], [24, 3, "m"], [23, 4, "S"], [24, 4, "m"], [25, 1, "m"], [26, 1, "m"], [27, 1, "S"],
			[26, 0, "m"], [25, 2, "S"], [26, 2, "S"], [28, 0, "S"]]:
		px(img, q[0], q[1], q[2])
	# Grass at the foot of the walls and barrels.
	for t in [[5, false], [27, true], [33 - 3, false]]:
		var x = t[0]
		px(img, x - 1, 27, "G")
		px(img, x, 27, "l")
		px(img, x, 26, "l")
		px(img, x + 1, 27, "G")
		if t[1]:
			px(img, x + 1, 26, "l")
			px(img, x - 1, 26, "G")
	return img


# An open timber barn by a mill stream: the water wheel drives the saw inside, and the
# planks it cuts are stacked at the back. `frame` turns the wheel (0-3, one spoke-gap).
func _sawmill(frame: int) -> Image:
	var img = Image.create(38, 27, false, Image.FORMAT_RGBA8)
	# Inside the barn: dark, darkest under the roof.
	fill(img, 14, 12, 29, 24, "T")
	var deep = _shade(PAL["T"])
	var shades = [_shade(deep), deep, PAL["T"].lerp(deep, 0.6), PAL["T"].lerp(deep, 0.3)]
	for i in shades.size():
		for x in range(14, 30):
			img.set_pixel(x, 13 + i, shades[i])
	# The saw bench, its round blade standing up through the table.
	for y in range(16, 22):
		for x in range(17, 23):
			var d = Vector2(x + 0.5 - 20.0, y + 0.5 - 19.5).length()
			if d <= 2.6:
				px(img, x, y, "M" if d > 1.8 else "m")
	fill(img, 17, 20, 23, 20, "W")
	fill(img, 17, 21, 23, 21, "w")
	fill(img, 18, 22, 18, 24, "w")
	fill(img, 22, 22, 22, 24, "w")
	# Planks stacked at the back, their sawn ends towards us.
	for y in range(19, 25):
		fill(img, 24, y, 28, y, "p" if (y - 19) % 2 == 0 else "P")
		px(img, 24, y, "Z" if (y - 19) % 2 == 0 else "p")
	# Posts and beam.
	for x0 in [13, 29]:
		fill(img, x0, 12, x0 + 1, 24, "W")
		fill(img, x0 + 1, 12, x0 + 1, 24, "w")
	fill(img, 13, 12, 31, 12, "w")
	# The gable end on the right, in shade: board walls up to the ridge.
	var side = _shade(PAL["W"])
	var side_gap = _shade(PAL["w"])
	for y in range(5, 25):
		var x_from = 31 if y >= 12 else 29 + (y - 4) / 3 + 1
		var x_to = 35 if y >= 12 else 29 + (y - 4) / 3 + int((y - 4) * 0.6)
		for x in range(x_from, x_to + 1):
			img.set_pixel(x, y, side_gap if x % 3 == 0 else side)
	for x in range(31, 36):
		img.set_pixel(x, 12, _shade(img.get_pixel(x, 12)))
	# Shingle roof, lit along the ridge, darker at the eave.
	for y in range(4, 12):
		var x0 = 15 - (y - 4)
		var x1 = 29 + (y - 4) / 3
		for x in range(x0, x1 + 1):
			var ch = "b" if (y % 2 == 1 and (x + y / 2) % 3 == 0) else "w"
			if y == 4 or x == x0:
				ch = "W"
			elif x == x1:
				ch = "b"
			px(img, x, y, ch)
	for x in range(8, 32):
		img.set_pixel(x, 11, _shade(PAL["b"]))
		img.set_pixel(x, 10, img.get_pixel(x, 10).lerp(_shade(img.get_pixel(x, 10)), 0.6))
	# Stone footing along the front of the barn.
	for x in range(13, 36):
		px(img, x, 25, ["s", "S", "s", "d"][x % 4])
	# The water wheel: rim, eight spokes and paddles, turning a little each frame.
	var c = Vector2(9.5, 17.5)
	var turn = frame * PI / 16.0
	for y in range(9, 27):
		for x in range(1, 19):
			var v = Vector2(x + 0.5, y + 0.5) - c
			var r = v.length()
			if r > 8.2:
				continue
			var near = 99.0   # distance from the nearest spoke's centre line
			for k in 8:
				var dir = Vector2.from_angle(turn + k * PI / 4.0)
				if v.dot(dir) > 0.0:
					near = minf(near, absf(v.cross(dir)))
			if r <= 1.5:
				px(img, x, y, "b")
			elif r >= 6.0 and r <= 7.1:
				px(img, x, y, "w" if v.y > 0 else "W")
			elif r > 7.1 and near < 1.1:
				px(img, x, y, "b" if v.y > 0 else "w")   # paddle
			elif r < 6.0 and near < 0.6:
				px(img, x, y, "W" if v.y < 0 else "w")   # spoke
			elif r < 6.0:
				img.set_pixel(x, y, Color("2e3a26"))      # the shady mill-race wall behind
	px(img, 9, 17, "M")                 # axle
	# The mill stream, running in front of the wheel's foot.
	for x in range(0, 20):
		px(img, x, 25, "J" if (x + frame) % 5 == 0 else "j")
	for x in [6, 10, 13]:   # foam where the paddles dip
		px(img, x + frame % 2, 25, "i")
	soft_outline(img)
	return img


const WATCH_FLAG_AT = Vector2(10.0, -1.0)   # foot of the flagpole on the tower's peak, as HQ_FLAG_AT


# A timber lookout on a stone footing: a slate roof over an open lookout with a lantern,
# braced legs with a ladder up the middle, and grass round the stones.
func _watchtower() -> Image:
	var img = Image.create(21, 31, false, Image.FORMAT_RGBA8)
	# Braced legs, splaying out towards the ground, with a ladder between them.
	for y in range(14, 24):
		var lx = 5 if y < 19 else 4
		fill(img, lx, y, lx, y, "W")
		fill(img, lx + 1, y, lx + 1, y, "w")
		fill(img, 20 - lx - 1, y, 20 - lx - 1, y, "W")
		fill(img, 20 - lx, y, 20 - lx, y, "w")
	for panel in [14, 19]:
		for t in 5:
			px(img, 7 + t + (1 if t > 2 else 0), panel + t, "w")
			px(img, 13 - t - (1 if t > 2 else 0), panel + t, "w")
	for y in range(14, 24):
		px(img, 9, y, "W")
		px(img, 11, y, "w")
		if y % 2 == 0:
			px(img, 10, y, "W")
	# The platform.
	fill(img, 2, 13, 18, 13, "w")
	px(img, 2, 13, "W")
	# The lookout: dark inside, a lantern hung from the roof, a plank rail in front.
	fill(img, 5, 8, 15, 10, "T")
	for x in range(5, 16):
		img.set_pixel(x, 8, _shade(PAL["T"]))
	px(img, 10, 8, "M")
	px(img, 10, 9, "o")
	for x0 in [4, 15]:
		fill(img, x0, 8, x0, 12, "W")
		fill(img, x0 + 1, 8, x0 + 1, 12, "w")
	for x in range(3, 18):
		px(img, x, 11, "p" if x < 10 else "P")
		px(img, x, 12, "W" if x % 4 else "w")
	# A pointed roof of slate, the left face in sun.
	var tile = PAL["u"].lerp(PAL["s"], 0.45)
	var lit = tile.lerp(PAL["S"], 0.35)
	var dark = _shade(tile)
	var halves = [1, 2, 3, 5, 6, 7, 9]
	for y in range(1, 8):
		var half = halves[y - 1]
		for x in range(10 - half, 11 + half):
			var c = lit if x < 10 else (tile if x == 10 else tile.lerp(dark, 0.45))
			if y == 7:
				c = dark
			elif y % 2 == 0 and (x + y) % 3 == 0:
				c = c.lerp(dark, 0.5)
			img.set_pixel(x, y, c)
	# The stone footing.
	var brick = PAL["S"]
	var mortar = PAL["s"]
	for x in range(2, 19):
		img.set_pixel(x, 24, PAL["m"] if x % 4 != 1 else brick)
		img.set_pixel(x, 25, mortar)
	for y in range(26, 30):
		var row = (y - 26) / 3
		for x in range(3, 18):
			var c = brick
			if (y - 26) % 3 == 2:
				c = mortar
			elif (x + row * 3) % 5 == 0:
				c = mortar
			elif (y - 26) % 3 == 0:
				c = brick.lerp(PAL["m"], 0.5)
			if x >= 15:
				c = c.lerp(_shade(c), 0.3)
			elif x == 3:
				c = c.lerp(PAL["m"], 0.3)
			img.set_pixel(x, y, c)
	soft_outline(img, [Rect2i(7, 14, 7, 10)])   # see between the legs
	for t in [[4, true], [12, false], [16, true]]:
		var x = t[0]
		px(img, x - 1, 29, "G")
		px(img, x, 29, "l")
		px(img, x, 28, "l")
		px(img, x + 1, 29, "G")
		if t[1]:
			px(img, x + 1, 28, "l")
			px(img, x - 1, 28, "G")
			px(img, x, 27, "L")
	return img


# The HQ: a quiet grey castle, two corner towers and a gatehouse in front of a taller
# keep. Weathered stone with no hard outlines; its flag is drawn by the game so it flaps.
const HQ_FLAG_AT = Vector2(16.5, 2.0)   # foot of the flagpole on the keep, in art pixels
func _hq() -> Image:
	var img = Image.create(34, 33, false, Image.FORMAT_RGBA8)
	# The keep, set back and a little in shadow.
	_stones(img, 11, 4, 22, 16, 0.45)
	_merlons(img, 11, 22, 2, 0.45)
	for x in [14, 19]:
		_slit(img, x, 8)
	# The curtain wall and gatehouse.
	_stones(img, 7, 14, 26, 31, 0.0)
	_merlons(img, 7, 26, 12, 0.0)
	# Corner towers, lit from the left.
	for x0 in [1, 25]:
		_stones(img, x0, 8, x0 + 7, 31, 0.0)
		_merlons(img, x0, x0 + 7, 6, 0.0)
		for y in range(6, 32):
			var l = img.get_pixel(x0, y)
			if l.a > 0.0:
				img.set_pixel(x0, y, l.lerp(PAL["S"], 0.35))
			var r = img.get_pixel(x0 + 7, y)
			if r.a > 0.0:
				img.set_pixel(x0 + 7, y, _shade(r))
		_slit(img, x0 + 3, 13)
		_slit(img, x0 + 3, 22)
	# Shadow where the towers stand forward of the wall.
	for y in range(14, 32):
		img.set_pixel(9, y, _shade(img.get_pixel(9, y)).lerp(img.get_pixel(9, y), 0.5))
		img.set_pixel(24, y, _shade(img.get_pixel(24, y)))
	# Arched wooden gate in a dressed-stone frame.
	for y in range(21, 32):
		for x in range(13, 21):
			var dx = absf(x + 0.5 - 17.0)
			var top = 21.0 + (0.0 if dx < 2.0 else (1.0 if dx < 3.0 else 2.0))
			if y < top:
				continue
			var inner = dx < 3.0 and y >= top + 1.0
			if not inner:
				px(img, x, y, "d")
			else:
				px(img, x, y, "b" if int(x) % 2 == 0 else "w")
	px(img, 18, 27, "y")
	soft_outline(img)
	return img


# Weathered stone: mostly one grey, with a few lighter and darker stones, never a grid.
func _stones(img: Image, x0: int, y0: int, x1: int, y1: int, dim: float) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var h = _hash(x * 7 + 3, y * 13 + 1) % 23
			var c = PAL["s"]
			if h == 0 or h == 1:
				c = c.lerp(PAL["S"], 0.6)
			elif h == 2 or h == 3:
				c = c.lerp(PAL["d"], 0.6)
			elif (y % 4 == 0 and (x + y / 4 * 3) % 6 == 0):
				c = c.lerp(PAL["d"], 0.35)   # the odd mortar line
			img.set_pixel(x, y, c.lerp(_shade(c), dim))


# A row of battlements along the top of a wall or tower (2 up, 2 wide, 1 apart), with
# the walkway's lip lit and a soft shadow under it.
func _merlons(img: Image, x0: int, x1: int, top: int, dim: float) -> void:
	_stones(img, x0, top + 2, x1, top + 3, dim)
	for x in range(x0, x1 + 1):
		if (x - x0) % 3 != 2 or x == x1:
			_stones(img, x, top, x, top + 1, dim)
		img.set_pixel(x, top + 2, img.get_pixel(x, top + 2).lerp(PAL["S"], 0.3))
		img.set_pixel(x, top + 3, img.get_pixel(x, top + 3).lerp(_shade(img.get_pixel(x, top + 3)), 0.6))


# An arrow slit: a short dark gap.
func _slit(img: Image, x: int, y: int) -> void:
	img.set_pixel(x, y, Color("2e2f38"))
	img.set_pixel(x, y + 1, Color("2e2f38"))
# A thatched, timber-framed bakery with a big stone oven built onto its side: the oven's
# mouth glows, and its tall chimney trails smoke.
func _bakery() -> Image:
	var img = Image.create(34, 29, false, Image.FORMAT_RGBA8)
	# Walls: plaster between timbers, the right-hand bay in shade.
	fill(img, 3, 18, 22, 27, "i")
	fill(img, 13, 18, 22, 27, "I")
	for x in [3, 12, 22]:
		fill(img, x, 18, x, 27, "w")
	fill(img, 3, 22, 22, 22, "w")
	for x in range(3, 23):   # stone footing
		px(img, x, 27, ["s", "S", "s", "d"][x % 4])
	# Door, plank by plank, and windows with a warm light behind them.
	fill(img, 6, 20, 9, 26, "w")
	for x in [7, 9]:
		fill(img, x, 20, x, 26, "W")
	fill(img, 6, 19, 9, 19, "b")
	px(img, 8, 23, "y")
	fill(img, 15, 19, 19, 21, "w")
	fill(img, 16, 20, 18, 20, "o")
	px(img, 16, 19, "o"); px(img, 18, 19, "o")
	# A loaf on a little shelf under the window.
	fill(img, 15, 25, 19, 25, "W")
	blit(img, grid(BREAD), 13, 21)
	# The stone oven: a squat block with a rounded top and a glowing arched mouth.
	var rows = {17: [24, 30], 18: [23, 31]}
	for y in range(17, 28):
		var span = rows.get(y, [23, 32])
		_stones(img, span[0], y, span[1], y, 0.0)
		for x in range(30, span[1] + 1):
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(_shade(img.get_pixel(x, y)), 0.35))
	for x in range(25, 30):   # the mouth, darkest at the back, embers on its floor
		for y in range(21, 26):
			if (y == 21 and (x == 25 or x == 29)):
				continue
			px(img, x, y, "x")
	for q in [[26, 25, "K"], [27, 25, "o"], [28, 25, "K"], [27, 24, "K"], [26, 24, "N"]]:
		px(img, q[0], q[1], q[2])
	fill(img, 24, 26, 30, 26, "S")   # stone sill
	fill(img, 24, 27, 30, 27, "s")
	# The chimney, rising from the back of the oven.
	_stones(img, 26, 3, 29, 16, 0.0)
	for y in range(3, 17):
		img.set_pixel(26, y, img.get_pixel(26, y).lerp(PAL["S"], 0.3))
		img.set_pixel(29, y, img.get_pixel(29, y).lerp(_shade(img.get_pixel(29, y)), 0.35))
	fill(img, 25, 3, 30, 3, "S")
	fill(img, 25, 4, 30, 4, "d")
	# Thatch: straight-sided, combed into streaks, a ragged eave over the wall.
	for y in range(9, 18):
		var x0 = 8 - (y - 9) * 7 / 8
		var x1 = 25
		for x in range(x0, x1 + 1):
			var ch = "z"
			if y == 9 or (y <= 12 and x % 3 == 1 and y != 11):
				ch = "Z"
			elif y >= 12 and x % 3 == 0 and y != 14:
				ch = "Y"
			if x == x0:
				ch = "Y"
			if x == x1:
				ch = "N"   # in the chimney's shadow
			px(img, x, y, ch)
	for x in range(1, 26):
		px(img, x, 17, "Y")
		if x % 3 != 1 and x > 1 and x < 26:
			px(img, x, 18, "Y")
	for x in range(3, 23):
		if img.get_pixel(x, 19) == PAL["i"] or img.get_pixel(x, 19) == PAL["I"]:
			img.set_pixel(x, 19, _shade(img.get_pixel(x, 19)).lerp(img.get_pixel(x, 19), 0.5))
	soft_outline(img)
	# Smoke drifting from the chimney.
	for q in [[27, 1, "m"], [28, 1, "m"], [28, 0, "S"], [30, 0, "m"], [31, 0, "S"]]:
		px(img, q[0], q[1], q[2])
	# Grass at the foot.
	for t in [[2, true], [11, false], [23, false], [32, true]]:
		var x = t[0]
		px(img, x - 1, 27, "G")
		px(img, x, 27, "l")
		px(img, x, 26, "l")
		px(img, x + 1, 27, "G")
		if t[1]:
			px(img, x + 1, 26, "l")
			px(img, x - 1, 26, "G")
	return img


# A quarry cut into a heap of grey boulders, like the ones it works: a timber-framed
# opening with rails running out of the dark, and cut stone waiting by the entrance.
func _quarry() -> Image:
	var img = Image.create(33, 20, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 21
	# The heap behind, in shadow, so the gaps between boulders read as deep cracks.
	_dome(img, rng, 16.5, 29.0, 17.0, 18, 0.04)
	var crack = _shade(PAL["d"])
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, crack)
	# Boulders, back to front.
	for b in [[16.5, 13.0, 7.0, 7], [8.5, 11.0, 7.0, 11], [24.5, 11.0, 7.0, 11],
			[5.0, 9.0, 7.0, 18], [10.5, 8.0, 6.0, 15], [28.0, 9.0, 7.0, 18], [22.5, 8.0, 6.0, 15]]:
		var rock = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		_dome(rock, rng, b[0], b[1] - 1.0, b[2] - 1.0, b[3] - 1, 0.07)
		soft_outline(rock)   # each boulder rimmed in its own shade
		blit(img, rock, 0, 0)
	# The dark way in, deepest at the top.
	var deep = PAL["x"]
	for y in range(9, 19):
		var c = _shade(deep) if y < 12 else deep.lerp(_shade(deep), float(18 - y) / 7.0)
		for x in range(13, 21):
			img.set_pixel(x, y, c)
	# Rails running out of the dark on sleepers.
	for y in [14, 16, 18]:
		fill(img, 14, y, 19, y, "w")
	for y in range(13, 19):
		var in_x = 14 if y >= 16 else 15
		px(img, in_x, y, "M")
		px(img, 33 - in_x, y, "M")
	# Posts, lintel and corner braces.
	fill(img, 11, 9, 11, 18, "W")
	fill(img, 12, 9, 12, 18, "w")
	fill(img, 21, 9, 21, 18, "W")
	fill(img, 22, 9, 22, 18, "w")
	fill(img, 10, 7, 23, 7, "W")
	fill(img, 10, 8, 23, 8, "w")
	px(img, 13, 9, "W"); px(img, 14, 9, "w"); px(img, 13, 10, "w")
	px(img, 20, 9, "W"); px(img, 19, 9, "w"); px(img, 20, 10, "w")
	soft_outline(img)
	# Grass growing up round the feet of the boulders.
	for t in [[3, true], [6, false], [9, true], [24, true], [27, false], [30, true]]:
		var x = t[0]
		px(img, x - 1, 18, "G")
		px(img, x, 18, "l")
		px(img, x, 17, "l")
		px(img, x + 1, 18, "G")
		if t[1]:
			px(img, x + 1, 17, "l")
			px(img, x - 1, 17, "G")
			px(img, x, 16, "L")
	return img


# A mine dug into a heap of the wastes' boulders, veined with what it digs (coal or iron
# ore): a timber-framed adit with a lantern, and a cart heaped with ore on the rails.
func _mine(good: String) -> Image:
	var kind = "coal" if good == "coal" else "iron"
	var main = "8" if kind == "coal" else "5"
	var lit = "9" if kind == "coal" else "6"
	var dark = "8" if kind == "coal" else "7"
	var swap = {PAL["S"]: Color("cbbb98"), PAL["s"]: Color("ab9a7a"), PAL["d"]: Color("8a7a5f")}
	var img = Image.create(33, 20, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 31 if kind == "coal" else 37
	# The heap behind, in shadow, so the gaps between boulders read as deep cracks.
	_dome(img, rng, 16.5, 23.0, 14.0, 18, 0.04)
	var crack = swap[PAL["d"]]
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, crack)
	# Boulders, back to front, each veined with ore.
	for b in [[16.5, 11.0, 5.0, 8], [10.0, 8.0, 6.0, 12], [23.0, 8.0, 6.0, 12],
			[7.0, 7.0, 6.0, 18], [26.0, 7.0, 6.0, 18]]:
		var rock = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		_dome(rock, rng, b[0], b[1] - 1.0, b[2] - 1.0, b[3] - 1, 0.07)
		for y in rock.get_height():
			for x in rock.get_width():
				var c = rock.get_pixel(x, y)
				if swap.has(c):
					# Lit like the rocks on the map: only the heap's own foot is damp and dark.
					rock.set_pixel(x, y, swap[PAL["s"]] if c == PAL["d"] and y < 16 else swap[c])
		for v in 2:
			var x = int(b[0]) + rng.randi_range(-int(b[1] / 3), int(b[1] / 3))
			var y = b[3] - 1 - rng.randi_range(2, int(b[2]) - 2)
			var dir = 1 if rng.randf() < 0.5 else -1
			for t in rng.randi_range(3, 5):
				if x >= 0 and x < 33 and y > 0 and rock.get_pixel(x, y).a > 0.0 and rock.get_pixel(x, y - 1).a > 0.0:
					px(rock, x, y, main if t % 3 != 2 else dark)
					if rng.randf() < 0.45:
						px(rock, x, y - 1, lit)
				x += dir
				if rng.randf() < 0.5:
					y += 1 if rng.randf() < 0.6 else -1
		# Each boulder parted from the ones behind by a thin line of the rocks' own shadow.
		for y in rock.get_height():
			for x in rock.get_width():
				if rock.get_pixel(x, y).a == 0.0 and img.get_pixel(x, y).a > 0.0:
					for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var q = Vector2i(x, y) + d
						if q.x >= 0 and q.y >= 0 and q.x < rock.get_width() and q.y < rock.get_height() and rock.get_pixel(q.x, q.y).a > 0.0:
							rock.set_pixel(x, y, crack)
							break
		blit(img, rock, 0, 0)
	# The dark way in, deepest at the top.
	var deep = PAL["x"]
	for y in range(9, 19):
		var c = _shade(deep) if y < 12 else deep.lerp(_shade(deep), float(18 - y) / 7.0)
		for x in range(13, 21):
			img.set_pixel(x, y, c)
	# Rails, and a cart heaped with ore coming out of the dark.
	for y in [16, 18]:
		fill(img, 14, y, 19, y, "w")
	for y in range(15, 19):
		px(img, 14, y, "M")
		px(img, 19, y, "M")
	fill(img, 14, 13, 19, 15, "W")
	fill(img, 14, 15, 19, 15, "w")
	px(img, 14, 13, "p")
	for x in [15, 18]:
		px(img, x, 16, "H")
	for q in [[15, 12], [16, 12], [17, 12], [18, 12], [16, 11], [17, 11], [15, 11], [17, 10]]:
		px(img, q[0], q[1], main)
	for q in [[16, 11], [15, 12], [17, 10], [18, 12]]:   # lumps catching the light
		px(img, q[0], q[1], lit)
	if kind == "coal":
		px(img, 16, 10, "m"); px(img, 17, 12, "9")   # a glint on the coal
	else:
		px(img, 16, 12, "7")
	# Posts, lintel and corner braces, and a lantern by the door.
	fill(img, 11, 9, 11, 18, "W")
	fill(img, 12, 9, 12, 18, "w")
	fill(img, 21, 9, 21, 18, "W")
	fill(img, 22, 9, 22, 18, "w")
	fill(img, 10, 7, 23, 7, "W")
	fill(img, 10, 8, 23, 8, "w")
	px(img, 13, 9, "W"); px(img, 14, 9, "w"); px(img, 13, 10, "w")
	px(img, 20, 9, "W"); px(img, 19, 9, "w"); px(img, 20, 10, "w")
	px(img, 23, 9, "M")
	px(img, 23, 10, "o")
	px(img, 23, 11, "y")
	soft_outline(img)
	# A flat foot that fades into the wastes: a skirt of rubble and dusty earth in the
	# ground's own colours, with pebbles and tufts of dead grass.
	var ground = [Color("857760"), PAL["1"], Color("998a6f"), DUSTY[0], DUSTY[1]]
	for y in range(14, 19):
		var reach = [6, 5, 4, 3, 3][y - 14]
		for x in range(reach, 33 - reach):
			if x >= 11 and x <= 22:
				continue   # the adit and its rails
			var c = img.get_pixel(x, y)
			var edge = c.a == 0.0 or (y == 18) or (y >= 16 and _hash(x * 5, y * 3) % 3 == 0 and (x < 4 or x > 28))
			if edge:
				img.set_pixel(x, y, ground[_hash(x * 7, y * 11) % ground.size()])
	for q in [[4, 17], [8, 17], [24, 17], [27, 17], [9, 18], [25, 18]]:   # pebbles
		px(img, q[0], q[1], "3")
		px(img, q[0] + 1, q[1], "3")
		px(img, q[0], q[1] + 1 if q[1] < 18 else q[1], "2")
	for x in [4, 7, 25, 28]:   # dead grass
		img.set_pixel(x, 18, DRY_TUFT)
		img.set_pixel(x, 17, DRY[2])
		img.set_pixel(x + 1, 18, DRY[0])
	# Trim to the heap, with no dark edge under the foot: the ground row is the last.
	var used = img.get_region(Rect2i(0, 0, 33, 19)).get_used_rect()
	img = img.get_region(Rect2i(used.position.x, used.position.y, used.size.x, 19 - used.position.y))
	return img


# A smelter: a tapering stone furnace with a glowing arched mouth and dark smoke from the
# top, and an open lean-to shed with bellows and iron bars stacked inside.
func _smelter() -> Image:
	var img = Image.create(35, 29, false, Image.FORMAT_RGBA8)
	# The open shed beside the furnace: dark under its roof.
	for y in range(14, 28):
		var c = _shade(PAL["T"]) if y < 17 else PAL["T"].lerp(_shade(PAL["T"]), float(27 - y) / 10.0)
		for x in range(19, 32):
			img.set_pixel(x, y, c)
	# The furnace: a tapering stone stack, lit on the left.
	for y in range(5, 28):
		var half = 3 + (y - 5) * 5 / 22
		_stones(img, 12 - half, y, 12 + half, y, 0.0)
		img.set_pixel(12 - half, y, img.get_pixel(12 - half, y).lerp(PAL["S"], 0.4))
		for x in range(12 + half - 1, 12 + half + 1):
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(_shade(img.get_pixel(x, y)), 0.4))
	for x in range(8, 17):   # a cap of lit stones round the top
		px(img, x, 4, "S" if x < 12 else "s")
		px(img, x, 5, "d")
	# Firelight warming the stones round the mouth.
	for y in range(16, 28):
		for x in range(5, 20):
			var d = Vector2(x - 12, (y - 24) * 1.3).length()
			if d < 7.0 and img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(PAL["K"], 0.28 * (1.0 - d / 7.0)))
	# The arched mouth, framed in big lit voussoirs and an iron lintel band.
	var ring = [[10, 19], [11, 19], [12, 19], [13, 19], [14, 19], [9, 20], [15, 20], [8, 21], [16, 21]]
	for y in range(22, 28):
		ring.append([8, y]); ring.append([16, y])
	for q in ring:
		var c = PAL["S"] if (q[0] + q[1]) % 2 == 0 else PAL["s"]
		img.set_pixel(q[0], q[1], c.lerp(PAL["K"], 0.18))
	for q in [[12, 19], [9, 20], [15, 20], [8, 23], [16, 23], [8, 26], [16, 26]]:   # joints between the blocks
		img.set_pixel(q[0], q[1], PAL["d"].lerp(PAL["K"], 0.15))
	# Inside: sooty dark at the top, flames licking up, a bed of white-hot coals.
	var soot = _shade(PAL["F"])
	var rows = {
		20: "...SSS...",
		21: "..SSFSS..",
		22: ".SFfFfFS.",
		23: ".FfKfKfF.",
		24: ".fKoKoKf.",
		25: ".KoyoyoK.",
		26: ".yoNyNoy.",
		27: ".NKNKNKN.",
	}
	for y in rows:
		var row: String = rows[y]
		for i in row.length():
			var ch = row[i]
			if ch == ".":
				continue
			var x = 8 + i
			if ch == "S":
				img.set_pixel(x, y, soot)
			else:
				px(img, x, y, ch)
	# Bellows pumping into the side of the furnace.
	fill(img, 20, 21, 23, 21, "W")
	fill(img, 20, 22, 23, 23, "N")
	px(img, 21, 22, "B"); px(img, 22, 22, "B")
	fill(img, 20, 24, 23, 24, "W")
	px(img, 19, 23, "M")
	px(img, 24, 20, "w"); px(img, 25, 19, "w")   # handle
	# Iron bars stacked in the shed.
	var bar = grid(IRON)
	blit(img, bar, 22, 23)
	blit(img, bar, 22, 21)
	# The shed's posts and a lean-to roof of shingles off the furnace.
	fill(img, 31, 15, 31, 27, "W")
	fill(img, 32, 15, 32, 27, "w")
	for x in range(17, 34):
		var top = 11 + (x - 17) / 5
		for y in range(top, top + 3):
			var ch = "W" if y == top else ("w" if (x + y) % 3 else "b")
			px(img, x, y, ch)
		px(img, x, top + 3, "b")
	soft_outline(img)
	# Black smoke rolling up from the top, thinning as it drifts.
	var out = Image.create(35, 33, false, Image.FORMAT_RGBA8)
	blit(out, img, 0, 4)
	img = out
	var smoke = [
		"...............DDd..",
		"..............DAAAD.",
		"...............AAA..",
		".............DD.....",
		"............DAAD....",
		".............AA.....",
		"...........DA.......",
	]
	for y in smoke.size():
		for x in smoke[y].length():
			if smoke[y][x] != ".":
				px(img, x, y, smoke[y][x])
	# Grass at the foot.
	for t in [[4, true], [18, false], [32, true]]:
		var x = t[0]
		px(img, x - 1, 31, "G")
		px(img, x, 31, "l")
		px(img, x, 30, "l")
		px(img, x + 1, 31, "G")
		if t[1]:
			px(img, x + 1, 30, "l")
			px(img, x - 1, 30, "G")
	return img


# A toolmaker's workshop: a stone smithy under a dark slate roof, its wide doorway lit by
# the forge inside, tools hung on the wall, and an anvil on a stump out front.
func _toolmaker() -> Image:
	var img = Image.create(35, 28, false, Image.FORMAT_RGBA8)
	# Stone walls, lit on the left.
	_stones(img, 3, 14, 25, 26, 0.0)
	for y in range(14, 27):
		img.set_pixel(3, y, img.get_pixel(3, y).lerp(PAL["S"], 0.4))
		for x in [24, 25]:
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(_shade(img.get_pixel(x, y)), 0.35))
	# The wide doorway: dark inside, the forge glowing at the back.
	for y in range(17, 27):
		var c = _shade(PAL["T"]) if y < 20 else PAL["T"].lerp(_shade(PAL["T"]), float(26 - y) / 8.0)
		for x in range(6, 15):
			img.set_pixel(x, y, c)
	_stones(img, 7, 23, 10, 26, 0.3)   # the hearth
	for q in [[7, 22, "N"], [8, 22, "K"], [9, 22, "o"], [10, 22, "K"], [8, 21, "K"], [9, 21, "K"], [9, 20, "f"]]:
		px(img, q[0], q[1], q[2])
	for y in range(17, 23):   # firelight on the inside of the door frame
		for x in [6, 14]:
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(PAL["K"], 0.12))
	fill(img, 5, 16, 15, 16, "W")   # lintel and posts
	fill(img, 5, 17, 5, 26, "W")
	fill(img, 15, 17, 15, 26, "w")
	# Tools hung on a plank board.
	for x in range(17, 24):
		fill(img, x, 17, x, 23, "W" if x % 2 else "w")
	fill(img, 17, 17, 23, 17, "b")
	fill(img, 17, 18, 19, 18, "M")   # hammer
	px(img, 17, 18, "m")
	fill(img, 18, 19, 18, 22, "W")
	fill(img, 21, 18, 23, 18, "M")   # pick
	px(img, 21, 19, "M"); px(img, 23, 19, "M")
	px(img, 21, 18, "m")
	fill(img, 22, 19, 22, 22, "W")
	# A dark slate roof, like the smokehouse's.
	for y in range(7, 14):
		var x0 = [6, 5, 5, 4, 3, 2, 2][y - 7]
		var x1 = 28 - x0
		for x in range(x0, x1 + 1):
			var ch = "A"
			if y == 7:
				ch = "D" if x % 3 else "s"
			elif y == 13:
				ch = "H"
			elif y % 2 == 0:
				ch = ["A", "D", "s", "D"][(x + y * 2) % 4]
			img.set_pixel(x, y, PAL[ch] if x > x0 else PAL[ch].lerp(PAL["s"], 0.4))
	# Stone chimney over the forge end.
	_stones(img, 8, 2, 10, 8, 0.0)
	fill(img, 7, 2, 11, 2, "S")
	for y in range(3, 9):
		img.set_pixel(10, y, img.get_pixel(10, y).lerp(_shade(img.get_pixel(10, y)), 0.35))
	# The anvil on its stump, with a glowing bar on it.
	fill(img, 28, 26, 32, 26, "W")
	fill(img, 31, 26, 32, 26, "w")
	fill(img, 28, 25, 32, 25, "p")
	fill(img, 29, 24, 31, 24, "M")
	fill(img, 27, 22, 33, 22, "m")
	fill(img, 28, 23, 33, 23, "M")
	px(img, 27, 23, "M")
	fill(img, 29, 21, 31, 21, "K")
	px(img, 30, 21, "o")
	soft_outline(img)
	# A puff of smoke drifting off the chimney.
	var out = Image.create(35, 31, false, Image.FORMAT_RGBA8)
	blit(out, img, 0, 3)
	img = out
	for q in [[9, 3, "S"], [10, 3, "m"], [11, 1, "S"], [12, 1, "m"], [13, 1, "S"], [12, 0, "m"], [13, 0, "m"]]:
		px(img, q[0], q[1], q[2])
	# Grass at the foot.
	for t in [[3, true], [17, false], [24, true], [34 - 1, false]]:
		var x = t[0]
		px(img, x - 1, 29, "G")
		px(img, x, 29, "l")
		px(img, x, 28, "l")
		if x + 1 < 35:
			px(img, x + 1, 29, "G")
		if t[1]:
			px(img, x + 1, 28, "l")
			px(img, x - 1, 28, "G")
	return img


# A small wooden crate, lit on the left, with a cross brace.
func _crate(img: Image, x: int, y: int) -> void:
	fill(img, x, y, x + 4, y + 4, "w")          # the frame
	fill(img, x + 1, y + 1, x + 3, y + 1, "p")  # slats, the top one catching the light
	fill(img, x + 1, y + 3, x + 3, y + 3, "P")
	fill(img, x, y, x + 4, y, "W")


# The storehouse: a big timber barn on a stone footing with a red tiled gable, its wide doors
# open on crates and sacks, a hoist over the loft door lifting a crate, and more goods
# stacked outside.
func _storehouse() -> Image:
	var img = Image.create(36, 31, false, Image.FORMAT_RGBA8)
	var apex = 14
	# Board walls, the right-hand end in shade.
	for y in range(15, 28):
		for x in range(3, 27):
			var ch = "W" if (x / 2) % 2 == 0 else "w"
			if x == 3:
				ch = "p"
			img.set_pixel(x, y, PAL[ch] if x < 23 else _shade(PAL[ch]).lerp(PAL[ch], 0.4))
	for x in range(3, 27):   # stone footing
		px(img, x, 27, ["s", "S", "s", "d"][x % 4])
	# Gable boards, up to the roof.
	for y in range(5, 15):
		var half = (y - 4)
		for x in range(apex - half, apex + half + 2):
			if x >= 3 and x <= 26:
				img.set_pixel(x, y, PAL["W"] if (x / 2) % 2 == 0 else PAL["w"])
	# The loft door, open and dark, with a beam and rope over it lifting a crate.
	fill(img, apex - 2, 9, apex + 3, 13, "x")
	fill(img, apex - 3, 8, apex + 4, 8, "b")
	fill(img, apex - 3, 14, apex + 4, 14, "b")
	fill(img, apex, 6, apex + 1, 7, "N")   # the hoist beam's end
	px(img, apex + 1, 8, "i")
	for y in range(9, 12):
		px(img, apex + 1, y, "I")   # rope
	_crate(img, apex - 1, 12)
	# Red tiled roof: two thick slopes meeting at the ridge, overhanging the walls.
	for i in 13:
		var y = 3 + i
		for t in 3:
			var xl = apex - i - t + 1
			var xr = apex + 1 + i + t
			var light = ["R", "r", "q"][t]
			if xl >= 0:
				px(img, xl, y, light if (i + t) % 3 else "q")
			if xr < 30:
				px(img, xr, y, ["r", "q", "q"][t] if (i + t) % 3 else "q")
	px(img, apex, 2, "R"); px(img, apex + 1, 2, "r")
	# The big double doors, swung open on a dark store of goods.
	for y in range(18, 27):
		for x in range(8, 20):
			img.set_pixel(x, y, _shade(PAL["T"]) if y > 19 else _shade(_shade(PAL["T"])))
	fill(img, 7, 17, 20, 17, "b")   # lintel
	for x in [6, 7]:
		fill(img, x, 18, x, 26, "p" if x == 6 else "P")   # left door, catching the light
	for x in [20, 21]:
		fill(img, x, 18, x, 26, "w" if x == 20 else "b")
	_crate(img, 9, 22)
	for sx in [14, 17]:   # two sacks, tied at the neck
		fill(img, sx, 23, sx + 2, 26, "i")
		fill(img, sx + 2, 24, sx + 2, 26, "I")
		px(img, sx + 1, 22, "i")
		px(img, sx + 1, 21, "I")
	# Goods stacked outside: crates and a barrel.
	_crate(img, 27, 22)
	_crate(img, 30, 22)
	_crate(img, 27, 17)
	fill(img, 33, 16, 34, 21, "W")   # a barrel with two iron hoops, on the crates
	fill(img, 32, 17, 32, 20, "W")
	fill(img, 35, 17, 35, 20, "w")
	fill(img, 32, 17, 35, 17, "M")
	fill(img, 32, 20, 35, 20, "M")
	px(img, 33, 16, "p")
	soft_outline(img)
	# Grass along the foot, tufts of different heights so it sits in the meadow.
	for x in range(1, 36):   # a ragged fringe of grass along the bottom row
		var h = _hash(x * 5 + 2, 41) % 7
		if h < 5:
			px(img, x, 28, ["G", "l", "G", "g", "l"][h])
	for t in [[2, 2], [5, 1], [8, 1], [11, 2], [20, 1], [23, 2], [26, 1], [29, 2], [33, 2]]:
		var x = t[0]
		px(img, x, 27, "l")
		px(img, x - 1, 28, "G")
		px(img, x + 1, 28, "l")
		if t[1] == 2:   # a taller tuft: two blades leaning apart
			px(img, x - 1, 26, "l")
			px(img, x + 1, 27, "G")
			px(img, x + 1, 26, "L")
	return img


# The market: an open stall under a striped awning, goods laid out on a counter draped in
# a teal cloth, a pennant on top and a barrel and sacks beside it.
func _marketplace() -> Image:
	var img = Image.create(32, 27, false, Image.FORMAT_RGBA8)
	# The back of the stall, in the awning's shade, with a shelf of pots and jars.
	for y in range(12, 19):
		for x in range(5, 25):
			img.set_pixel(x, y, _shade(PAL["T"]) if y < 14 else PAL["T"])
	fill(img, 5, 15, 24, 15, "w")   # the shelf
	for q in [[7, "B", "O"], [10, "j", "J"], [13, "B", "O"], [19, "S", "m"], [22, "j", "J"]]:
		fill(img, q[0], 13, q[0] + 1, 14, q[1])
		px(img, q[0], 13, q[2])
	fill(img, 16, 12, 17, 14, "i")   # a hanging string of garlic
	px(img, 17, 14, "I")
	# Posts, lit on the left.
	for x0 in [3, 25]:
		fill(img, x0, 10, x0, 25, "W")
		fill(img, x0 + 1, 10, x0 + 1, 25, "w")
	# The counter: a plank top and a teal cloth hanging over the front, fringed in gold.
	fill(img, 4, 18, 25, 18, "p")
	fill(img, 4, 19, 25, 19, "P")
	for y in range(20, 25):
		for x in range(5, 25):
			var ch = "e" if (x / 3) % 2 == 0 else "E"
			if y == 24:
				ch = "y" if x % 2 == 0 else "t"
			px(img, x, y, ch)
	fill(img, 5, 20, 24, 20, "t")   # under the lip of the counter
	fill(img, 5, 25, 24, 25, "w")
	# Goods on the counter: a basket of apples, loaves, a fish and a sack of grain.
	fill(img, 6, 16, 9, 17, "Y")
	fill(img, 6, 17, 9, 17, "z")
	for q in [[6, 15], [8, 15], [7, 15], [9, 16], [7, 16]]:
		px(img, q[0], q[1], "f")
	px(img, 6, 15, "R")
	fill(img, 11, 16, 13, 17, "B")
	fill(img, 11, 16, 12, 16, "O")
	fill(img, 14, 17, 16, 17, "N")
	fill(img, 14, 16, 15, 16, "O")
	fill(img, 17, 16, 20, 17, "U")
	fill(img, 17, 17, 20, 17, "u")
	px(img, 21, 16, "U")
	px(img, 21, 17, "u")
	px(img, 18, 16, "k")
	fill(img, 22, 15, 24, 17, "i")
	fill(img, 24, 16, 24, 17, "I")
	px(img, 23, 14, "I")
	# The awning: red and cream stripes sloping out over the posts, scalloped along its edge.
	for y in range(4, 11):
		var x0 = 6 - (y - 4) * 5 / 6
		var x1 = 29 - x0
		for x in range(x0, x1 + 1):
			var red = ((x - 1) / 3) % 2 == 0
			var ch = ("R" if y < 6 else "f") if red else ("i" if y < 8 else "I")
			if y == 4:
				ch = "F" if red else "I"
			px(img, x, y, ch)
	for x in range(1, 29):   # the scallops: each stripe ends in a rounded flap
		var red = ((x - 1) / 3) % 2 == 0
		px(img, x, 11, "F" if red else "I")
		if (x - 1) % 3 == 1:
			px(img, x, 12, "F" if red else "I")
	fill(img, 6, 3, 23, 3, "w")   # the ridge pole
	# A gold pennant on a pole above the ridge.
	fill(img, 14, 0, 14, 2, "w")
	fill(img, 15, 0, 17, 0, "y")
	px(img, 15, 1, "y")
	px(img, 16, 1, "Y")
	# A barrel beside the stall, and a sack leaning on it.
	fill(img, 27, 19, 30, 24, "W")
	fill(img, 29, 19, 30, 24, "w")
	fill(img, 27, 20, 30, 20, "M")
	fill(img, 27, 23, 30, 23, "M")
	fill(img, 27, 18, 30, 18, "p")
	fill(img, 0, 21, 2, 24, "i")
	fill(img, 2, 22, 2, 24, "I")
	px(img, 1, 20, "I")
	soft_outline(img)
	return img


# The travelling merchant leading his pack mule, facing right. In a broad hat and a plum
# cloak, with a staff; the mule carries bundles and a striped blanket. `frame` 0 and 1 walk,
# 2 stands.
const MERCHANT_PAL = {
	"a": Color("4e3424"), "b": Color("6f4d32"),   # hat, shade and lit
	"c": Color("f0c39a"), "d": Color("d9a27a"),   # skin
	"e": Color("2a1d1a"),                         # eye
	"f": Color("e6e1d3"),                         # beard
	"g": Color("7a3c6e"), "h": Color("9c5490"), "i": Color("552a4e"),   # plum cloak
	"j": Color("c99a2e"),                         # gold clasp and belt
	"k": Color("3d2818"),                         # boots
	"l": Color("9c6a3c"),                         # staff
	"m": Color("8a7a6a"), "M": Color("a89886"), "o": Color("66584c"),   # the mule's grey-brown coat
	"p": Color("d8cbb8"),                         # muzzle and belly
	"q": Color("2e2620"),                         # hooves, mane and eye
	"r": Color("efe6d2"), "s": Color("cfc3a6"),   # bundles
	"t": Color("b8433a"), "T": Color("d9654f"),   # red blanket
	"u": Color("2f7d73"),                         # teal stripe
	"v": Color("8a5c35"),                         # rope and tack
}
const MULE_BODY = [   # about a worker's height at the ears
	"...........o.o..",
	"....rrs....MoM..",
	"..rrrrsrr..MMqm.",
	"..vrrsrssvmMmmpq",
	".tTTTTTTtmmmo...",
	"qtuuuuuutmmo....",
	".qmmmmmmmmmo....",
	"..oppppppmo.....",
]
const MULE_LEGS = [
	["..mo....mo......", ".q..q..q..q....."],
	["...mo..mo.......", "...qq..qq......."],
	["..mo....mo......", "..qq....qq......"],
]
const MERCHANT_BODY = [   # a worker's size, with his broad hat on top
	"...aaa...",
	"..abbba..",
	".aaaaaaa.",
	"...ccec..",
	".l.cccd..",
	".l.fffd..",
	".lhgjgg..",
	".lcggggi.",
	".lhjjjgi.",
]
const MERCHANT_LEGS = [
	[".l.gi.gi.", ".l.k...k."],
	[".l..ggi..", ".l..kk..."],
	[".l..gi.i.", ".l..k..k."],
]


func _merchant(frame: int) -> Image:
	var mule = MULE_BODY + MULE_LEGS[frame]
	var man = MERCHANT_BODY + MERCHANT_LEGS[frame]
	var img = Image.create(32, 18, false, Image.FORMAT_RGBA8)
	var put = func(rows: Array, ox: int, oy: int) -> void:
		for y in rows.size():
			for x in rows[y].length():
				var ch = rows[y][x]
				if ch != ".":
					img.set_pixel(ox + x + 1, oy + y + 1, MERCHANT_PAL[ch])
	put.call(man, 21, 18 - 3 - man.size())
	put.call(mule, 4, 18 - 3 - mule.size())   # its hooves level with his feet
	soft_outline(img)
	# The lead rope from his hand back to the mule's halter.
	for q in [Vector2i(20, 9), Vector2i(21, 10), Vector2i(22, 11), Vector2i(23, 12)]:
		img.set_pixel(q.x, q.y, MERCHANT_PAL["v"])
	return img


# A grid drawn with the pig's own pinks (PIG_PAL) as well as the usual palette.
func _pig_grid(rows: Array) -> Image:
	var w: int = rows[0].length()
	var img = Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var ch = rows[y][x]
			if ch != ".":
				img.set_pixel(x, y, PIG_PAL[ch] if PIG_PAL.has(ch) else PAL[ch])
	return img


# A pig at work in the pen: soft-edged like the goods on the map. `step` swaps in the legs
# mid-stride.
func _pen_pig(rows: Array, step: String) -> Image:
	var r = rows.duplicate()
	if step != "":
		r[r.size() - 1] = step
	var img = Image.create(r[0].length() + 2, r.size() + 2, false, Image.FORMAT_RGBA8)
	blit(img, _pig_grid(r), 1, 1)
	soft_outline(img)
	return img


# The pig farm: a timber sty under a clay tiled roof, straw spilling from the loft and a
# half door with a pig looking out, and beside it a muddy pen behind a rail fence with a
# trough. The pigs in the pen are drawn by the game; the pen's front rail is a sprite of its
# own (pigfarm_fence) that goes over them.
const PEN = Rect2i(23, 19, 10, 8)   # where the pen pigs stand (the middle of their feet), in sprite pixels
func _pigfarm() -> Image:
	var img = Image.create(40, 31, false, Image.FORMAT_RGBA8)
	# The pen's mud: wet and dark at the back, drier and paler towards the front, with
	# a puddle, hoof-churned ruts and bits of straw.
	var mud = Color("6b5236")
	var wet = Color("4e3b28")
	var dry = Color("8c7253")
	for y in range(15, 30):
		for x in range(17, 39):
			var c = mud.lerp(dry, clampf(float(y - 19) / 10.0, 0.0, 0.7))
			var h = _hash(x * 3 + 1, y * 7 + 2) % 9
			if h == 0:
				c = c.lerp(wet, 0.7)
			elif h == 1:
				c = c.lerp(dry, 0.6)
			img.set_pixel(x, y, c)
	for q in [[21, 27, 5], [30, 28, 4], [18, 23, 3], [34, 25, 3], [26, 21, 3]]:   # ruts
		for x in range(q[0], q[0] + q[2]):
			img.set_pixel(x, q[1], wet)
	for x in range(30, 36):   # the puddle, the sky in it
		for y in [18, 19, 20]:
			if (y == 18 or y == 20) and (x == 30 or x == 35):
				continue
			img.set_pixel(x, y, Color("4f6470") if y > 18 else Color("6f8a98"))
	px(img, 32, 19, "J"); px(img, 33, 18, "J")
	for q in [[24, 24], [29, 26], [19, 28], [35, 28], [22, 19], [35, 22]]:
		px(img, q[0], q[1], "z")
		px(img, q[0] + 1, q[1], "Y")
	# The back rail and posts of the pen fence, and its far side.
	for x in range(17, 39):
		px(img, x, 12, "p")
		px(img, x, 15, "p")
		px(img, x, 16, "P")
	for x in [24, 31, 38]:
		fill(img, x, 10, x, 17, "W")
		px(img, x, 10, "p")
		px(img, x, 17, "w")
	for y in range(15, 29):
		px(img, 38, y, "W" if y % 3 else "p")
	# A trough against the back fence, full of slops.
	fill(img, 18, 16, 23, 18, "W")
	fill(img, 18, 18, 23, 18, "w")
	fill(img, 19, 16, 22, 16, "N")
	px(img, 20, 16, "Y"); px(img, 22, 16, "z")
	px(img, 18, 19, "w"); px(img, 23, 19, "w")
	# The sty: rough stone walls, lit on the left and in shade at the pen end.
	_stones(img, 3, 16, 16, 29, 0.0)
	for y in range(16, 30):
		img.set_pixel(3, y, img.get_pixel(3, y).lerp(PAL["S"], 0.4))
		for x in [15, 16]:
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(_shade(img.get_pixel(x, y)), 0.35))
	for x in range(3, 17):
		img.set_pixel(x, 16, _shade(img.get_pixel(x, 16)))   # under the eaves
	# The half door: the top leaf open on the dark, a pig looking out over the bottom one.
	for y in range(19, 24):
		for x in range(6, 12):
			img.set_pixel(x, y, _shade(PAL["T"]))
	blit(img, _pig_grid(["..XQ..", ".VVVQX", "QVV+VQ", ".QQQQ."]), 6, 20)
	fill(img, 6, 24, 11, 28, "W")
	for x in [7, 9, 11]:
		fill(img, x, 24, x, 28, "w")
	fill(img, 5, 24, 12, 24, "p")   # the bottom leaf's top rail
	fill(img, 5, 18, 12, 18, "b")   # lintel and frame
	fill(img, 5, 19, 5, 28, "W")
	fill(img, 12, 19, 12, 28, "w")
	# A sack of feed by the wall.
	fill(img, 13, 25, 15, 28, "i")
	fill(img, 15, 26, 15, 28, "I")
	px(img, 14, 24, "i")
	px(img, 14, 23, "I")
	px(img, 13, 26, "z")
	# Clay tiled roof: courses of tiles, each a little wider, the eave overhanging.
	for y in range(6, 17):
		var x0 = 6 - (y - 6) * 5 / 10
		var x1 = 13 + (y - 6) * 5 / 10
		for x in range(x0, x1 + 1):
			var ch = "B"
			if y == 6:
				ch = "O"
			elif y == 16:
				ch = "N"
			elif y % 2 == 0:
				ch = "N" if (x + y) % 4 == 0 else "B"
			elif (x + y) % 4 == 1:
				ch = "O"
			var c = PAL[ch]
			if x == x0:
				c = c.lerp(PAL["O"], 0.5)   # the lit edge
			elif x >= x1 - 1:
				c = _shade(c).lerp(c, 0.5)
			img.set_pixel(x, y, c)
	# The loft hatch in the roof, a bale of straw in it.
	fill(img, 7, 9, 12, 12, "x")
	fill(img, 6, 8, 13, 8, "W")
	fill(img, 6, 9, 6, 12, "W")
	fill(img, 13, 9, 13, 12, "w")
	fill(img, 7, 11, 12, 12, "z")
	fill(img, 7, 11, 12, 11, "Z")
	px(img, 9, 12, "Y"); px(img, 11, 12, "Y")
	for q in [[8, 13, "Y"], [10, 13, "Z"], [11, 13, "Y"]]:
		px(img, q[0], q[1], q[2])
	# A ridge vent on top.
	fill(img, 8, 4, 11, 5, "W")
	fill(img, 7, 3, 12, 3, "N")
	soft_outline(img, [Rect2i(17, 13, 21, 2), Rect2i(17, 11, 21, 1)])   # see through the rails
	return img


# The pen's front rail and posts, drawn over the pigs.
func _pigfarm_fence() -> Image:
	var img = Image.create(40, 31, false, Image.FORMAT_RGBA8)
	for x in range(17, 39):
		px(img, x, 26, "p")
		px(img, x, 27, "P")
	for x in [17, 24, 31, 38]:
		fill(img, x, 24, x, 29, "W")
		px(img, x, 24, "p")
		px(img, x, 29, "w")
	soft_outline(img, [Rect2i(18, 23, 20, 3), Rect2i(18, 28, 20, 3)])
	# Grass growing up round the posts.
	for x in [24, 31]:
		px(img, x - 1, 29, "G")
		px(img, x + 1, 29, "l")
		px(img, x + 1, 28, "l")
	return img


# The butcher's: a small plastered shop under a red tiled roof, a red and white striped
# awning over the open counter, hams and a string of sausages hung on hooks, a sign with
# a pig on it, and a chopping block with a cleaver outside.
func _butcher() -> Image:
	var img = Image.create(31, 27, false, Image.FORMAT_RGBA8)
	# Walls: plaster between timbers, the right-hand bay in shade.
	fill(img, 3, 12, 23, 25, "i")
	fill(img, 17, 12, 23, 25, "I")
	for x in [3, 16, 23]:
		fill(img, x, 12, x, 25, "w")
	fill(img, 3, 12, 23, 12, "w")
	for x in range(3, 24):   # stone footing
		px(img, x, 25, ["s", "S", "s", "d"][x % 4])
	# The shop opening: dark inside, hooks on a rail, hams and sausages hanging.
	for y in range(17, 22):
		for x in range(5, 15):
			img.set_pixel(x, y, _shade(PAL["T"]) if y < 19 else PAL["T"])
	fill(img, 5, 17, 14, 17, "M")
	for hx in [6, 10]:   # two hams
		px(img, hx + 1, 18, "M")
		fill(img, hx, 19, hx + 2, 20, "f")
		px(img, hx, 19, "R")
		fill(img, hx + 1, 21, hx + 1, 21, "F")
		px(img, hx + 2, 20, "F")
	for sx in [8, 13]:   # sausages in loops
		px(img, sx, 18, "B")
		px(img, sx, 19, "N")
		px(img, sx, 20, "B")
	# The counter, with a joint on a board.
	fill(img, 4, 22, 15, 22, "p")
	fill(img, 4, 23, 15, 24, "W")
	for x in [6, 10, 14]:
		fill(img, x, 23, x, 24, "w")
	blit(img, grid([".ff.SS", "fRff.S", "fffF.."]), 7, 19)
	# The door, plank by plank.
	fill(img, 18, 16, 21, 24, "w")
	for x in [19, 21]:
		fill(img, x, 16, x, 24, "W")
	fill(img, 18, 15, 21, 15, "b")
	px(img, 20, 20, "y")
	# A red tiled roof.
	for y in range(3, 12):
		var x0 = 7 - (y - 3) * 6 / 8
		var x1 = 20 + (y - 3) * 6 / 8
		for x in range(x0, x1 + 1):
			var ch = "r"
			if y == 3:
				ch = "R"
			elif y == 11:
				ch = "q"
			elif y % 2 == 1:
				ch = "q" if (x + y) % 3 == 0 else "r"
			elif (x + y) % 4 == 1:
				ch = "R"
			var c = PAL[ch]
			if x == x0:
				c = c.lerp(PAL["R"], 0.5)
			elif x >= x1 - 1:
				c = _shade(c).lerp(c, 0.5)
			img.set_pixel(x, y, c)
	# A little chimney.
	fill(img, 17, 1, 19, 4, "s")
	fill(img, 16, 1, 20, 1, "S")
	px(img, 19, 3, "d")
	# The striped awning, sloping out over the counter, with a scalloped edge.
	for y in range(13, 17):
		for x in range(3 - (y - 13) / 2, 17 + (y - 13) / 2):
			var red = ((x + 1) / 2) % 2 == 0
			var c = PAL["f"] if red else PAL["i"]
			if y == 13:
				c = c.lerp(Color.WHITE, 0.15)
			elif y == 16:
				c = _shade(c).lerp(c, 0.4)
			img.set_pixel(x, y, c)
	for x in range(2, 19):   # the scallops
		if x % 2 == 0:
			img.set_pixel(x, 17, PAL["F"] if ((x + 1) / 2) % 2 == 0 else PAL["I"])
	# The sign on a bracket by the door: a pig on a board.
	fill(img, 22, 13, 26, 13, "w")
	px(img, 23, 14, "M"); px(img, 26, 14, "M")
	fill(img, 22, 15, 27, 18, "W")
	fill(img, 22, 18, 27, 18, "w")
	blit(img, _pig_grid([".VVQV", "VVVV+", ".X.X."]), 23, 15)
	# The chopping block, a cleaver bitten into it.
	fill(img, 25, 22, 29, 25, "W")
	fill(img, 28, 22, 29, 25, "w")
	fill(img, 25, 22, 29, 22, "p")
	px(img, 26, 22, "P")
	fill(img, 26, 19, 28, 21, "m")
	px(img, 28, 21, "M")
	fill(img, 29, 19, 30, 19, "b")
	soft_outline(img)
	# Grass at the foot.
	for t in [[2, true], [16, false], [24, true]]:
		var x = t[0]
		px(img, x - 1, 26, "G")
		px(img, x, 26, "l")
		px(img, x, 25, "l")
		px(img, x + 1, 26, "G")
		if t[1]:
			px(img, x + 1, 25, "l")
			px(img, x - 1, 25, "G")
	return img


# ---------------------------------------------------------------- the brewery and the inn

# Beer: a wooden tankard with brass hoops and a handle, its foam head spilling over the rim.
const BEER = [
	"..........",
	"...iiI....",
	"..iiiiiI..",
	"..pIiIww..",
	"..yyyYYww.",
	"..pWWwwYw.",
	"..pWWww.w.",
	"..yyyYYww.",
	"..PWWww...",
	"..........",
]

# The inn's drinkers, seated side by side on the bench and facing out: two regulars, one in
# a green jerkin and a ginger-bearded one in blue, each with a tankard (see _inn_drinkers).
const DRINK_PAL = {
	"a": Color("6a3f22"), "A": Color("8a5a32"),   # brown hair
	"r": Color("b8622a"), "R": Color("d9873f"),   # ginger hair and beard
	"h": Color("f0c39a"), "H": Color("d9a27a"),   # skin
	"e": Color("2a1d1a"),                         # eyes
	"g": Color("5b8a3c"), "G": Color("456d2e"),   # green jerkin
	"b": Color("4f74b0"), "B": Color("3a5788"),   # blue jerkin
	"t": Color("806246"), "T": Color("614a34"),   # breeches
	"k": Color("3d2c20"),                         # boots
	"w": Color("c08a4a"), "W": Color("8a5a32"),   # tankard
	"i": Color("efe6d2"),                         # foam
}
# Where the drinkers sit on the bench (the top left of the left one), in the inn's pixels.
const INN_BENCH = Vector2i(1, 26)


# One drinker, 7 wide and 9 tall, sitting with the top left of his head at (ox, oy).
# pose: "lap" (tankard held in his lap), "drink" (lifted to his mouth) or "toast" (raised
# high towards his neighbour, on the side `toward`: 1 right, -1 left).
func _drinker(img: Image, ox: int, oy: int, hair: String, coat: String, beard: bool, pose: String, toward: int) -> void:
	var put = func(x: int, y: int, k: String) -> void:
		if ox + x >= 0 and ox + x < img.get_width() and oy + y >= 0:
			img.set_pixel(ox + x, oy + y, DRINK_PAL[k])
	var lit = hair.to_upper()
	var dark = coat.to_upper()
	# Head: hair on top and at the sides, a round face, eyes; the ginger one has a beard.
	for x in range(1, 6):
		put.call(x, 0, lit if x > 1 and x < 5 else hair)
	put.call(1, 1, hair)
	for x in range(2, 5):
		put.call(x, 1, "h")
	put.call(5, 1, "H")
	for y in [2, 3]:
		for x in range(1, 5):
			put.call(x, y, "h")
		put.call(5, y, "H")
	put.call(2, 2, "e")
	put.call(4, 2, "e")
	if beard:
		for x in range(1, 6):
			put.call(x, 3, lit if x < 5 else hair)
	# Body, the right side in shade; breeches on the bench and boots hanging below it.
	for y in [4, 5]:
		for x in range(1, 6):
			put.call(x, y, dark if x == 5 else coat)
	if beard:
		put.call(3, 4, hair)
	for x in range(1, 6):
		put.call(x, 6, "T" if x == 5 else "t")
	for y in [7, 8]:
		put.call(1, y, "k")
		put.call(5, y, "k")
	var mug = func(x: int, y: int, w: int) -> void:   # foam over a wooden tankard, 3 tall
		for i in w:
			put.call(x + i, y, "i")
			put.call(x + i, y + 1, "w" if i < w - 1 else "W")
			put.call(x + i, y + 2, "w" if i < w - 1 else "W")
	match pose:
		"lap":   # arms down, both hands round the tankard
			put.call(0, 4, dark)
			put.call(6, 4, dark)
			put.call(1, 5, "h")
			put.call(5, 5, "h")
			mug.call(2, 4, 3)
		"drink":   # elbows out, the tankard tipped up to his mouth
			put.call(0, 4, dark)
			put.call(6, 4, dark)
			put.call(1, 4, "h")
			put.call(5, 4, "h")
			mug.call(2, 3, 3)
		"toast":   # one arm up, tankard high; the other hand on his knee
			var arm = 6 if toward > 0 else 0
			var free = 0 if toward > 0 else 6
			for y in [2, 3, 4]:
				put.call(arm, y, dark)
			put.call(arm, 1, "h")
			mug.call(arm, -1, 2)
			if toward > 0:   # a splash of foam where the tankards meet
				put.call(arm + 1, -2, "i")
				put.call(arm + 2, -2, "i")
			put.call(free, 4, dark)
			put.call(free, 5, "h")


# The two drinkers on the inn's bench, over the inn's own canvas so they line up with it.
# frame 0: tankards in their laps; 1: the left one drinks; 2: a toast; 3: the right one drinks.
func _inn_drinkers(frame: int) -> Image:
	var img = Image.create(INN_W, INN_H, false, Image.FORMAT_RGBA8)
	var poses = [["lap", "lap"], ["drink", "lap"], ["toast", "toast"], ["lap", "drink"]][frame]
	_drinker(img, INN_BENCH.x, INN_BENCH.y, "a", "g", false, poses[0], 1)
	_drinker(img, INN_BENCH.x + 8, INN_BENCH.y, "r", "b", true, poses[1], -1)
	soft_outline(img)
	return img


# A barrel standing on end: two iron hoops, lit on the left, its lid catching the light.
func _barrel(img: Image, x: int, y: int) -> void:
	fill(img, x, y + 1, x + 3, y + 5, "W")
	fill(img, x + 2, y + 1, x + 3, y + 5, "w")
	px(img, x, y + 2, "p")
	fill(img, x, y + 2, x + 3, y + 2, "M")
	fill(img, x, y + 4, x + 3, y + 4, "M")
	fill(img, x, y, x + 3, y, "p")
	px(img, x + 3, y, "P")


# A barrel lying on its side, 9 long: rounded ends, two iron hoops and the bung on top.
func _barrel_side(img: Image, x: int, y: int) -> void:
	fill(img, x + 1, y, x + 7, y, "p")
	fill(img, x, y + 1, x + 8, y + 2, "W")
	fill(img, x + 1, y + 3, x + 7, y + 3, "w")
	for xx in [x, x + 8]:   # the heads, in shade
		fill(img, xx, y + 1, xx, y + 2, "w")
	for xx in [x + 2, x + 6]:
		fill(img, xx, y, xx, y + 3, "M")
		px(img, xx, y, "m")
	px(img, x + 4, y, "b")


# The brewery: a stone brewhouse under a teal tiled roof, a louvred vent on the ridge
# letting out the steam. Through the wide arch a copper kettle sits over a glowing fire;
# barrels of beer are stacked on their sides by the wall and a sheaf of wheat leans by the door.
func _brewery() -> Image:
	var img = Image.create(36, 30, false, Image.FORMAT_RGBA8)
	# Stone walls, the right-hand end in shade.
	_stones(img, 3, 14, 26, 27, 0.0)
	for y in range(14, 28):
		for x in range(22, 27):
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(_shade(img.get_pixel(x, y)), 0.35))
	# The wide arch: dark inside, a copper kettle on a brick hearth over its fire.
	for y in range(18, 28):
		for x in range(6, 18):
			if y == 18 and (x == 6 or x == 17):
				continue
			if y == 18 and (x == 7 or x == 16):
				continue
			if y == 19 and (x == 6 or x == 17):
				continue
			img.set_pixel(x, y, _shade(PAL["T"]) if y < 21 else PAL["T"])
	for x in range(7, 17):   # the arch's stones, lit along their top
		var y = 17 if x > 7 and x < 16 else 18
		img.set_pixel(x, y, PAL["S"].lerp(PAL["s"], 0.3))
	px(img, 6, 19, "S"); px(img, 17, 19, "s"); px(img, 6, 18, "S"); px(img, 17, 18, "s")
	# The kettle: a round copper belly with a lid and a pipe going up into the dark.
	var belly = {20: [10, 13], 21: [9, 14], 22: [8, 15], 23: [8, 15], 24: [8, 15], 25: [9, 14]}
	for y in belly:
		for x in range(belly[y][0], belly[y][1] + 1):
			var ch = "B"
			if x <= belly[y][0] + 1 and y < 24:
				ch = "O"
			elif x >= belly[y][1] - 1 or y == 25:
				ch = "N"
			px(img, x, y, ch)
	fill(img, 10, 19, 13, 19, "N")   # the lid
	px(img, 11, 19, "O")
	fill(img, 11, 18, 12, 18, "O")
	fill(img, 14, 18, 14, 19, "M")   # the pipe off to the vent
	px(img, 9, 22, "y")              # a glint on the copper
	fill(img, 8, 26, 15, 27, "q")    # the brick hearth, the fire glowing in its mouth
	fill(img, 10, 26, 13, 26, "x")
	for q in [[10, 26, "K"], [11, 26, "o"], [12, 26, "K"], [13, 26, "N"], [11, 27, "r"], [9, 27, "R"]]:
		px(img, q[0], q[1], q[2])
	# The door, plank by plank, under a wooden lintel.
	fill(img, 19, 19, 22, 27, "w")
	for x in [20, 22]:
		fill(img, x, 19, x, 27, "W")
	fill(img, 18, 18, 23, 18, "b")
	px(img, 21, 23, "y")
	# Teal tiled roof: rows of tiles, each row overhanging a little more.
	for y in range(4, 14):
		var x0 = [8, 7, 7, 6, 5, 4, 4, 3, 2, 1][y - 4]
		var x1 = 29 - x0
		for x in range(x0, x1 + 1):
			var ch = "e"
			if y == 4:
				ch = "E"
			elif y == 13:
				ch = "t"
			elif y % 3 == 1:
				ch = "t" if (x + y) % 4 else "e"
			elif (x + y) % 5 == 0:
				ch = "E"
			var c = PAL[ch]
			if x <= x0 + 1:
				c = c.lerp(PAL["E"], 0.5)
			elif x >= x1 - 1:
				c = _shade(c).lerp(c, 0.5)
			img.set_pixel(x, y, c)
	for x in range(3, 27):   # the eave shades the top of the wall
		img.set_pixel(x, 14, _shade(img.get_pixel(x, 14)))
	# The vent on the ridge: a little louvred box with its own cap.
	fill(img, 14, 1, 19, 3, "w")
	for y in [1, 3]:
		fill(img, 15, y, 18, y, "T")
	fill(img, 14, 1, 14, 3, "W")
	fill(img, 13, 0, 20, 0, "t")
	fill(img, 14, 0, 18, 0, "E")
	# Barrels of beer by the wall: two standing, and one lying across them.
	_barrel(img, 26, 21)
	_barrel(img, 31, 21)
	_barrel_side(img, 27, 17)
	# A sack of grain by the arch, ears of wheat poking out of its neck.
	fill(img, 1, 23, 4, 27, "i")
	fill(img, 4, 24, 4, 27, "I")
	fill(img, 1, 27, 4, 27, "I")
	px(img, 2, 22, "i"); px(img, 3, 22, "I")
	for q in [[1, 20, "Z"], [2, 19, "Z"], [3, 20, "z"], [4, 19, "Z"], [2, 21, "Y"], [3, 21, "Y"]]:
		px(img, q[0], q[1], q[2])
	soft_outline(img)
	# Steam curling up from the vent, room above for it.
	var out = Image.create(36, 33, false, Image.FORMAT_RGBA8)
	blit(out, img, 0, 3)
	img = out
	for q in [[16, 2, "m"], [17, 2, "S"], [17, 1, "m"], [18, 1, "m"], [18, 0, "S"], [20, 0, "m"], [21, 0, "S"]]:
		px(img, q[0], q[1], q[2])
	_tufts(img, 30, [[1, false], [6, true], [18, false], [25, true], [30, false], [35, true]])
	return img


# Tufts of grass along a building's foot row y: [x, tall].
func _tufts(img: Image, y: int, at: Array) -> void:
	for t in at:
		var x = t[0]
		px(img, x - 1, y, "G")
		px(img, x, y, "l")
		px(img, x, y - 1, "l")
		px(img, x + 1, y, "G")
		if t[1]:
			px(img, x + 1, y - 1, "l")
			px(img, x - 1, y - 1, "G")


# The inn: two storeys of plaster and timber under a blue slate roof, the upper floor
# jutting out over the lower. Every window glows warm, smoke drifts from the chimney, a
# sign with a tankard hangs from an iron bracket by the door, and a bench out front waits
# for the drinkers (drawn over it, see _inn_drinkers).
const INN_W = 40
const INN_H = 37
func _inn() -> Image:
	var img = Image.create(INN_W, INN_H - 3, false, Image.FORMAT_RGBA8)
	# Ground floor: plaster between timbers, the right-hand bay in shade, on a stone footing.
	fill(img, 6, 22, 32, 32, "i")
	fill(img, 26, 22, 32, 32, "I")
	for x in [6, 17, 25, 32]:
		fill(img, x, 22, x, 32, "w")
	for x in range(6, 33):
		px(img, x, 32, ["s", "S", "s", "d"][x % 4])
	# Upper floor, jutting out a pixel each side, with crossed braces between the windows.
	fill(img, 5, 13, 33, 20, "i")
	fill(img, 27, 13, 33, 20, "I")
	for x in [5, 13, 20, 27, 33]:
		fill(img, x, 13, x, 20, "w")
	fill(img, 4, 21, 34, 21, "W")   # the jetty beam
	fill(img, 5, 22, 33, 22, "b")   # and the shadow under it
	for q in [[14, 19], [21, 26]]:   # the braces
		for i in 6:
			px(img, q[0] + i, 14 + i, "w")
			px(img, q[1] - i, 14 + i, "w")
	# Lit windows: dark frames, warm panes with a cross of glazing bars.
	var win = func(x: int, y: int, w: int, h: int) -> void:
		fill(img, x, y, x + w + 1, y + h + 1, "w")
		fill(img, x + 1, y + 1, x + w, y + h, "o")
		for yy in range(y + 1, y + h + 1):
			px(img, x + 1 + w / 2, yy, "W")
		for xx in range(x + 1, x + w + 1):
			px(img, xx, y + 1 + h / 2, "W")
		px(img, x + 1, y + 1, "Z")   # the glass catching the light
		fill(img, x, y + h + 2, x + w + 1, y + h + 2, "W")   # the sill
	win.call(7, 14, 4, 3)
	win.call(28, 14, 3, 3)
	win.call(26, 24, 4, 3)
	# The door, arched, with light spilling round its edge and a lantern by it.
	fill(img, 18, 24, 23, 32, "w")
	fill(img, 19, 23, 22, 23, "w")
	fill(img, 19, 25, 22, 31, "W")
	for x in [20, 22]:
		fill(img, x, 25, x, 31, "w")
	fill(img, 19, 24, 22, 24, "b")
	px(img, 21, 28, "y")
	fill(img, 18, 32, 23, 32, "S")   # the doorstep
	px(img, 24, 25, "M")             # the lantern on its hook
	fill(img, 24, 26, 24, 27, "o")
	px(img, 24, 28, "N")
	# Blue slate roof: rows of slates, each row overhanging a little more.
	for y in range(4, 13):
		var x0 = 9 - (y - 4) * 7 / 8
		var x1 = INN_W - 1 - x0
		for x in range(x0, x1 + 1):
			var ch = "u"
			if y == 4:
				ch = "U"
			elif y == 12:
				ch = "v"
			elif y % 2 == 1:
				ch = "v" if (x + y) % 3 == 0 else "u"
			elif (x * 2 + y) % 5 == 0:
				ch = "U"
			var c = PAL[ch]
			if x <= x0 + 1:
				c = c.lerp(PAL["U"], 0.5)
			elif x >= x1 - 1:
				c = _shade(c).lerp(c, 0.5)
			img.set_pixel(x, y, c)
	for x in range(5, 34):   # the eave shades the top of the wall
		img.set_pixel(x, 13, _shade(img.get_pixel(x, 13)).lerp(img.get_pixel(x, 13), 0.4))
	# A dormer window lit in the roof.
	fill(img, 17, 6, 22, 11, "i")
	fill(img, 18, 8, 21, 10, "w")
	fill(img, 19, 9, 20, 10, "o")
	px(img, 19, 9, "Z")
	for i in 4:
		px(img, 16 + i, 7 - i, "U")
		px(img, 17 + i, 7 - i, "u")
		px(img, 23 - i, 7 - i, "v")
		px(img, 22 - i, 7 - i, "u")
	# The stone chimney.
	_stones(img, 28, 0, 31, 8, 0.0)
	for y in range(0, 9):
		img.set_pixel(31, y, _shade(img.get_pixel(31, y)).lerp(img.get_pixel(31, y), 0.5))
	fill(img, 27, 0, 32, 0, "S")
	# The sign: an iron bracket out from the corner post, a board hung on two chains with
	# a foaming tankard painted on it.
	fill(img, 33, 23, 38, 23, "M")
	px(img, 33, 22, "m")
	fill(img, 33, 24, 33, 25, "M")   # the brace under it
	for x in [34, 38]:
		px(img, x, 24, "d")
	fill(img, 34, 25, 38, 30, "W")
	fill(img, 34, 30, 38, 30, "w")
	fill(img, 38, 25, 38, 30, "w")
	fill(img, 34, 25, 37, 25, "p")
	for q in [[35, 26, "i"], [36, 26, "I"], [35, 27, "y"], [36, 27, "Y"], [37, 27, "N"],
			[35, 28, "B"], [36, 28, "N"], [37, 28, "N"]]:
		px(img, q[0], q[1], q[2])
	# A brace crossing the bay behind the bench.
	for i in 8:
		px(img, 8 + i, 23 + i, "w")
		px(img, 15 - i, 23 + i, "w")
	# The bench out front: a plank seat on stout legs.
	fill(img, 1, 29, 16, 29, "p")
	fill(img, 1, 30, 16, 30, "P")
	for x in [2, 15]:
		fill(img, x, 31, x, 32, "w")
	soft_outline(img)
	# Smoke curling from the chimney, room above for it.
	var out = Image.create(INN_W, INN_H, false, Image.FORMAT_RGBA8)
	blit(out, img, 0, 3)
	img = out
	for q in [[29, 2, "m"], [30, 2, "S"], [30, 1, "m"], [31, 1, "m"], [32, 0, "S"], [33, 0, "m"], [34, 0, "S"]]:
		px(img, q[0], q[1], q[2])
	_tufts(img, INN_H - 2, [[1, true], [5, false], [16, false], [25, true], [33, false], [37, true]])
	return img


# The cheer over a building near a supplied inn: a little gold note, and a pair joined by
# a beam, that drift up and fade.
func _cheer_note(pair: bool) -> Image:
	var rows = [
		"..Zy.",
		"..yZy",
		"..y.y",
		"..y..",
		"Zyy..",
		"yyY..",
		".Y...",
	]
	if pair:
		rows = [
			"..ZZZZZ",
			"..yyyyy",
			"..y...y",
			"..y...y",
			"Zyy.Zyy",
			"yyY.yyY",
			".Y...Y.",
		]
	var img = Image.create(rows[0].length() + 2, rows.size() + 2, false, Image.FORMAT_RGBA8)
	blit(img, grid(rows), 1, 1)
	soft_outline(img)
	amber_edges(img)
	return img


# A stone well seen straight on: a tiled roof on two posts, a windlass with its crank,
# and a banded bucket hanging over the dark shaft.
func _well() -> Image:
	var img = Image.create(17, 19, false, Image.FORMAT_RGBA8)
	# Posts, lit on the left.
	for x0 in [3, 12]:
		fill(img, x0, 6, x0, 11, "W")
		fill(img, x0 + 1, 6, x0 + 1, 11, "w")
	# The beam under the roof.
	fill(img, 2, 6, 14, 6, "T")
	# Windlass and crank.
	fill(img, 5, 7, 11, 7, "W")
	px(img, 14, 7, "M")
	px(img, 15, 7, "M")
	px(img, 15, 8, "w")
	px(img, 15, 9, "W")
	# Rope and bucket: wooden staves between iron bands.
	px(img, 8, 8, "P")
	fill(img, 6, 9, 10, 9, "M")
	px(img, 6, 9, "m")
	for x in range(6, 11):
		px(img, x, 10, "W" if x % 2 == 0 else "w")
	fill(img, 7, 11, 9, 11, "M")
	# Clay-tiled roof in overlapping courses.
	var tile = PAL["B"].lerp(PAL["r"], 0.35)
	var lit = tile.lerp(PAL["O"], 0.5)
	var dark = _shade(tile)
	for y in range(1, 6):
		var x0 = 6 - y
		var x1 = 10 + y
		for x in range(x0, x1 + 1):
			var c = tile
			if y == 1:
				c = dark.lerp(tile, 0.5)   # ridge tiles
			elif y == 5:
				c = dark   # the eave's shadow edge
			elif y % 2 == 0:
				c = lit if (x + y) % 3 != 0 else tile
			else:
				c = dark if (x + y / 2 * 2) % 3 == 0 else tile.lerp(dark, 0.35)
			if x == x0 and y < 5:
				c = c.lerp(PAL["O"], 0.3)
			elif x == x1 and y < 5:
				c = _shade(c).lerp(c, 0.4)
			img.set_pixel(x, y, c)
	# Capstones round the rim.
	var brick = PAL["S"]
	var mortar = PAL["s"]
	for x in range(1, 16):
		img.set_pixel(x, 12, PAL["m"] if x % 4 != 0 else brick)
		img.set_pixel(x, 13, mortar)
	# Stone courses, staggered, a little shaded towards the right.
	for y in range(14, 18):
		var row = (y - 14) / 3
		for x in range(2, 15):
			var c = brick
			if (y - 14) % 3 == 2:
				c = mortar
			elif (x + row * 3) % 5 == 0:
				c = mortar
			elif (y - 14) % 3 == 0:
				c = brick.lerp(PAL["m"], 0.5)
			if x >= 12:
				c = c.lerp(_shade(c), 0.3)
			elif x == 2:
				c = c.lerp(PAL["m"], 0.3)
			img.set_pixel(x, y, c)
	soft_outline(img, [Rect2i(5, 8, 7, 4), Rect2i(14, 8, 1, 4)])   # open between the posts and by the crank
	# Grass growing up against the foot of the wall.
	for t in [[2, true], [7, false], [13, true]]:
		var x = t[0]
		px(img, x - 1, 17, "G")
		px(img, x, 17, "l")
		px(img, x, 16, "l")
		px(img, x + 1, 17, "G")
		if t[1]:
			px(img, x + 1, 16, "l")
			px(img, x - 1, 16, "G")
			px(img, x, 15, "L")
	return img


const MILL_W = 40
const MILL_H = 50
const MILL_TOP = 4          # clear space above the cap, so an upright sail isn't cut off
const MILL_HUB = Vector2(20, 14 + MILL_TOP)


# A tarred tower mill: a black tapering tower with a white ogee cap and finial, a white
# lattice gallery round its middle, and small white-framed windows.
func _mill_base() -> Image:
	var img = Image.create(MILL_W, MILL_H - MILL_TOP, false, Image.FORMAT_RGBA8)
	var cx = MILL_W / 2
	var top = 16
	var bottom = MILL_H - MILL_TOP - 2
	for y in range(top, bottom + 1):
		var half = 4 + (y - top) * 4 / (bottom - top)
		fill(img, cx - half, y, cx + half - 1, y, "A")
		px(img, cx - half, y, "D")
		px(img, cx - half + 1, y, "D")
		px(img, cx + half - 1, y, "H")
		px(img, cx + half - 2, y, "H")
	# The cap: a white dome with a flared rim, topped by a red ball on a stalk.
	for y in range(8, 17):
		var half = [2, 4, 5, 5, 6, 6, 6, 5, 6][y - 8]
		fill(img, cx - half, y, cx + half - 1, y, "i")
		px(img, cx + half - 1, y, "I")
		px(img, cx + half - 2, y, "I")
	fill(img, cx - 6, 15, cx + 5, 15, "I")
	px(img, cx - 3, 9, "m")
	px(img, cx - 4, 10, "m")
	fill(img, cx - 1, 6, cx, 7, "i")
	fill(img, cx - 1, 4, cx, 5, "f")
	px(img, cx - 1, 4, "R")
	# The gallery: a rail, a lattice of crossed struts and a deck, wider than the tower.
	var gy = 33
	var gh = 8
	fill(img, cx - gh, gy, cx + gh - 1, gy, "i")
	for x in range(cx - gh, cx + gh):
		var k = (x - cx + gh) % 4
		px(img, x, gy + 1, "i" if k == 0 or k == 2 else "A")
		px(img, x, gy + 2, "i" if k == 1 or k == 3 else "A")
		if k == 0 or x == cx + gh - 1:   # solid white posts at both ends
			px(img, x, gy + 1, "i")
			px(img, x, gy + 2, "i")
	fill(img, cx - gh, gy + 3, cx + gh - 1, gy + 3, "I")
	soft_outline(img)
	_mill_window(img, cx - 1, 23)
	_mill_window(img, cx - 1, 28)
	# The door, framed in white.
	fill(img, cx - 3, bottom - 6, cx + 2, bottom, "i")
	fill(img, cx - 2, bottom - 5, cx + 1, bottom, "w")
	px(img, cx - 1, bottom - 5, "b")
	px(img, cx - 1, bottom - 4, "b")
	px(img, cx + 1, bottom - 2, "y")
	# Shade the frame: lit lintel, the left jamb fading down, the right jamb in shadow.
	for y in range(bottom - 5, bottom + 1):
		var t = float(y - (bottom - 5)) / 5.0
		img.set_pixel(cx - 3, y, PAL["i"].lerp(PAL["I"], 0.25 + 0.5 * t))
		img.set_pixel(cx + 2, y, PAL["I"].lerp(_shade(PAL["I"]), 0.25 + 0.35 * t))
	px(img, cx + 2, bottom - 6, "I")
	var tall = Image.create(MILL_W, MILL_H, false, Image.FORMAT_RGBA8)
	tall.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(0, MILL_TOP))
	return tall


func _mill_window(img: Image, x: int, y: int) -> void:
	fill(img, x - 1, y - 1, x + 2, y + 2, "i")
	fill(img, x, y, x + 1, y + 1, "x")


# Four white lattice sails around the hub at angle `a`, on the same canvas as the mill.
# Each sail is a stock from the hub with a frame of rails and crossbars on one side.
func _mill_sails(a: float) -> Image:
	var img = Image.create(MILL_W, MILL_H, false, Image.FORMAT_RGBA8)
	var reach = 16.0
	for y in MILL_H:
		for x in MILL_W:
			var d = Vector2(x + 0.5, y + 0.5) - MILL_HUB
			for k in 4:
				var ang = a + k * PI / 2.0
				var dir = Vector2(cos(ang), sin(ang))
				var t = d.dot(dir)
				var w = d.dot(Vector2(-dir.y, dir.x))
				if t < 1.0 or t > reach:
					continue
				if absf(w) < 0.55:
					img.set_pixel(x, y, PAL["I"])     # the stock
				elif t > 3.5 and absf(w) < 3.0:
					var bar = fposmod(t, 3.0) < 1.0
					var rail = absf(w) > 2.1 or t > reach - 0.8
					img.set_pixel(x, y, PAL["i"] if bar or rail else PAL["M"])
	soft_outline(img)
	var h = Vector2i(MILL_HUB)
	fill(img, h.x - 1, h.y - 1, h.x, h.y, "w")
	px(img, h.x - 1, h.y - 1, "W")
	return img


# A boulder half sunk in the ground: a lumpy dome on a flat base, darker where it meets the
# earth, with grass tufts growing up over its foot. Big ones get a smaller stone beside them.
func _rock(w: int, h: int, seed_n: int, style := "plain") -> Image:
	var img = Image.create(w + 2, h + 3, false, Image.FORMAT_RGBA8)   # a spare row above for the outline
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_n
	var base = h + 1   # the ground line (image row), just above the outline row
	match style:
		"crag":   # a tall pointed stone with a lower shoulder
			_dome(img, rng, (w + 2) * 0.58, w * 0.8, h, base, 0.14)
			_dome(img, rng, (w + 2) * 0.36, w * 0.7, h * 0.6, base)
		"slab":   # long and low, in layers
			_dome(img, rng, (w + 2) * 0.5, w * 1.0, h, base, 0.04)
			for y in range(base - h + 3, base - 1, 3):
				for x in img.get_width():
					if img.get_pixel(x, y).a > 0.0 and img.get_pixel(x, y - 1).a > 0.0 and rng.randf() < 0.8:
						px(img, x, y, "d")
		_:
			_dome(img, rng, (w + 2) * (0.42 if w > 13 else 0.5), w * (0.82 if w > 13 else 1.0), h, base)
			if w > 13:
				_dome(img, rng, w * 0.78, w * 0.42, h * 0.55, base)
	if style == "mossy":   # moss on the top surfaces
		for x in img.get_width():
			for y in img.get_height():
				if img.get_pixel(x, y).a > 0.0:
					var deep = 2 + rng.randi() % 3
					for k in deep:
						if y + k < base - 2:
							px(img, x + 0, y + k, "l" if k == 0 else ("G" if k < deep - 1 else "g"))
					break
	for i in 2:   # cracks
		var x = 3 + rng.randi() % maxi(1, w - 8)
		for t in 3:
			if img.get_pixel(x + t, h / 2 + t - 1).a > 0.0:
				px(img, x + t, h / 2 + t - 1, "d")
	soft_outline(img)
	# Grass over the foot of the stone, so it sits in the ground rather than on it.
	var foot = []
	for x in range(0, w + 2):
		if img.get_pixel(x, base).a > 0.0:
			foot.append(x)
	var spots = [foot[1], foot[foot.size() / 2 + rng.randi_range(-2, 2)], foot[foot.size() - 2]]
	for x in spots:
		# A little clump: dark blades either side, a light one up the middle.
		px(img, x - 1, base + 1, "g")
		px(img, x - 1, base, "G")
		px(img, x, base + 1, "G")
		px(img, x, base, "l")
		px(img, x, base - 1, "l")
		px(img, x + 1, base + 1, "g")
		px(img, x + 1, base, "G")
	return img


# A boulder of the wastes' muddy stone with veins of coal or iron ore running through it.
func _ore_rock(w: int, h: int, seed_n: int, kind: String, style: String) -> Image:
	var img = Image.create(w + 2, h + 4, false, Image.FORMAT_RGBA8)   # room above for the peak's outline
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_n
	var base = h + 2
	if style == "crag":
		_dome(img, rng, (w + 2) * 0.56, w * 0.8, h, base, 0.14)
		_dome(img, rng, (w + 2) * 0.34, w * 0.66, h * 0.6, base)
	else:
		_dome(img, rng, (w + 2) * (0.42 if w > 13 else 0.5), w * (0.82 if w > 13 else 1.0), h, base)
		if w > 13:
			_dome(img, rng, w * 0.78, w * 0.42, h * 0.55, base)
	# Grey stone to the wastes' browns, the damp foot darker still.
	var swap = {PAL["S"]: Color("cbbb98"), PAL["s"]: Color("ab9a7a"), PAL["d"]: Color("8a7a5f")}
	for y in img.get_height():
		for x in img.get_width():
			var c = img.get_pixel(x, y)
			if swap.has(c):
				img.set_pixel(x, y, swap[c])
	# Veins: short streaks wandering across the face, with a lit edge above.
	var main = "8" if kind == "coal" else "5"
	var lit = "9" if kind == "coal" else "6"
	var dark = "8" if kind == "coal" else "7"
	for v in (4 if w > 12 else 3):
		var x = rng.randi_range(2, w - 2)
		var y = rng.randi_range(base - h + 3, base - 2)
		var dir = 1 if rng.randf() < 0.5 else -1
		for t in rng.randi_range(4, 7):
			if x < 1 or x > w or y < 2:
				break
			if img.get_pixel(x, y).a > 0.0 and y < base - 1 and img.get_pixel(x, y - 1).a > 0.0:
				px(img, x, y, main if t % 3 != 2 else dark)
				if rng.randf() < 0.45 and img.get_pixel(x, y - 1) != PAL[main]:
					px(img, x, y - 1, lit)
			x += dir
			if rng.randf() < 0.55:
				y += 1 if rng.randf() < 0.6 else -1
	for i in 3:   # a few loose flecks
		var x = rng.randi_range(2, w - 1)
		var y = rng.randi_range(base - h + 2, base - 2)
		if img.get_pixel(x, y).a > 0.0 and img.get_pixel(x, y - 1).a > 0.0:
			px(img, x, y, lit if i == 0 else main)
	soft_outline(img)
	# It juts out of the ground: no outline along the foot, which fades into the ground's
	# browns, with a little rubble against it at either end.
	for x in img.get_width():
		for y in range(base, img.get_height()):
			if img.get_pixel(x, y) == PAL["k"]:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	var foot = []
	for x in img.get_width():
		if img.get_pixel(x, base).a > 0.0:
			foot.append(x)
			img.set_pixel(x, base, Color("7a6b53") if rng.randf() < 0.6 else PAL["2"])
	px(img, foot[0] - 1, base, "2")
	px(img, foot[0] - 2, base, "3")
	px(img, foot[foot.size() - 1] + 1, base, "2")
	px(img, foot[foot.size() - 1] + 2, base, "1")
	px(img, foot[foot.size() / 2 + rng.randi_range(-2, 2)], base, main)
	return img


# One lumpy dome of stone, centred at cx, standing on row `base`.
func _dome(img: Image, rng: RandomNumberGenerator, cx: float, w: float, h: float, base: int, lumpiness := 0.09) -> void:
	var phase = rng.randf() * TAU
	for y in range(maxi(0, base - int(ceil(h))), base + 1):
		for x in img.get_width():
			var dx = (x + 0.5 - cx) / (w / 2.0)
			var dy = (y + 0.5 - (base + 1)) / h
			var ang = atan2(dy, dx)
			var lump = 1.0 + lumpiness * sin(ang * 3.0 + phase) + 0.05 * sin(ang * 7.0 + phase * 2.0)
			if dx * dx + dy * dy > lump * lump:
				continue
			var shade = dx * 0.65 + dy * 0.75
			var ch = "S" if shade < -0.5 else ("s" if shade < 0.3 else "d")
			if y >= base - 1:
				ch = "d"   # damp, shaded foot
			elif rng.randf() < 0.07:
				ch = "d" if ch != "d" else "s"
			px(img, x, y, ch)


const FOLIAGE = {
	# All summer greens, a little darker or lighter per kind: dark, mid, light, highlight
	"fir": [Color("1f4d2c"), Color("2f6b34"), Color("4f9a45"), Color("6db85a")],
	"spruce": [Color("214637"), Color("2e6447"), Color("468a5e"), Color("6aa877")],
	"larch": [Color("2f5f2a"), Color("44843a"), Color("68ad4f"), Color("90cc6c")],
	"cypress": [Color("1b4026"), Color("2a5c33"), Color("427f40"), Color("5f9f52")],
	"oak": [Color("27562c"), Color("3a7d39"), Color("5ea64f"), Color("8fcf6e")],
	"birch": [Color("3d7a33"), Color("5a9a42"), Color("80bf58"), Color("aedb84")],
	"beech": [Color("2d5f2c"), Color("43843b"), Color("68ac52"), Color("97cf74")],
	"lime": [Color("234d28"), Color("336e35"), Color("4e9447"), Color("74b862")],
}
const BARK = Color("5b3a22")
const BIRCH_BARK = Color("e6e1d3")


# A tall conifer: `tiers` overlapping triangles of branches, widest at the bottom, on a short trunk.
func _conifer(w: int, h: int, tiers: int, pal: Array, trunk_h: int, outlined := true) -> Image:
	var img = Image.create(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	var cx = (w + 2) / 2.0
	var crown_h = h - trunk_h
	_trunk(img, cx, 1 + crown_h - 1, h, 2, BARK)
	var tier_h = crown_h * 1.7 / (tiers + 0.7)
	for i in tiers:
		var top = 1.0 + i * (crown_h - tier_h) / maxf(tiers - 1, 1)
		var half_bottom = (w / 2.0) * (0.45 + 0.55 * float(i + 1) / tiers)
		for y in range(int(top), int(top + tier_h)):
			var t = (y - top) / tier_h
			var half = 0.5 + t * (half_bottom - 0.5)
			for x in img.get_width():
				var dx = x + 0.5 - cx
				if absf(dx) > half:
					continue
				var s = dx / maxf(half, 1.0) * 0.8 + (t - 0.5) * 0.6 + (_hash(x * 3, y * 5) % 9 - 4) * 0.05
				var c = 0 if (t > 0.86 or s > 0.45) else (1 if s > -0.15 else (2 if s > -0.6 else 3))
				img.set_pixel(x, y, pal[c])
	if outlined:
		soft_outline(img)
	return img


# A slim columnar tree (cypress): a tall rounded spire.
func _column(w: int, h: int, pal: Array, trunk_h: int) -> Image:
	var img = Image.create(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	var cx = (w + 2) / 2.0
	var crown_h = h - trunk_h
	_trunk(img, cx, 1 + crown_h - 1, h, 2, BARK)
	for y in range(1, 1 + crown_h):
		var rel = (y - 0.5) / crown_h
		var half = (w / 2.0) * pow(sin(PI * clampf(rel * 0.92 + 0.04, 0.0, 1.0)), 0.55)
		for x in img.get_width():
			var dx = x + 0.5 - cx
			if absf(dx) > half:
				continue
			var s = dx / maxf(half, 1.0) * 0.9 + (rel - 0.5) * 0.5 + (_hash(x * 7, y * 3) % 7 - 3) * 0.07
			var c = 0 if s > 0.45 else (1 if s > -0.1 else (2 if s > -0.55 else 3))
			img.set_pixel(x, y, pal[c])
	soft_outline(img)
	return img


# A round-crowned tree: overlapping leaf clumps (circles: [x, y, radius] in crown pixels),
# lit from the top left, each clump darker on its lower right so the crown looks lumpy.
func _broadleaf(w: int, h: int, blobs: Array, pal: Array, birch: bool) -> Image:
	var img = Image.create(w + 2, h + 2, false, Image.FORMAT_RGBA8)
	var cx = (w + 2) / 2.0
	var crown_bottom = 0.0
	for bl in blobs:
		crown_bottom = maxf(crown_bottom, bl[1] + bl[2])
	_trunk(img, cx, int(crown_bottom) - 1, h, 3 if w >= 14 else 2, BIRCH_BARK if birch else BARK)
	if birch:   # dark marks on the white bark
		for y in range(int(crown_bottom), h + 1, 2):
			img.set_pixel(int(cx) - (1 if y % 4 == 0 else 0), y, Color("2a1d1a"))
	var crown_cy = crown_bottom / 2.0
	for y in range(1, int(crown_bottom) + 2):
		for x in range(1, w + 1):
			var inside = -1
			for i in blobs.size():
				var bl = blobs[i]
				if Vector2(x + 0.5 - (bl[0] + 1), y + 0.5 - (bl[1] + 1)).length() <= bl[2]:
					inside = i
			if inside < 0:
				continue
			var bl = blobs[inside]
			var lx = x + 0.5 - (bl[0] + 1)
			var ly = y + 0.5 - (bl[1] + 1)
			var s = (x + 0.5 - cx) / (w / 2.0) * 0.55 + (y + 0.5 - crown_cy) / (crown_bottom / 2.0) * 0.7
			s += (_hash(x * 5, y * 7) % 9 - 4) * 0.06
			var c = 0 if s > 0.55 else (1 if s > -0.05 else (2 if s > -0.55 else 3))
			# The lower-right rim of each clump is shaded.
			if Vector2(lx, ly).length() > bl[2] - 1.3 and lx + ly > 0.5:
				c = maxi(c - 1, 0)
			img.set_pixel(x, y, pal[c])
	soft_outline(img)
	return img


func _trunk(img: Image, cx: float, top: int, bottom: int, width: int, col: Color) -> void:
	var x0 = int(round(cx - width / 2.0))
	for y in range(top, bottom + 1):
		for x in range(x0, x0 + width):
			img.set_pixel(x, y, col.darkened(0.25) if x == x0 + width - 1 and width > 1 else col)
	img.set_pixel(x0 - 1, bottom, col)   # root flare
	img.set_pixel(x0 + width, bottom, col.darkened(0.25))


# A wheat field tile: 0 ploughed, 1 green shoots, 2 ripe.
func _field(stage: int) -> Image:
	var img = Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	for y in range(1, TILE - 1):
		for x in range(1, TILE - 1):
			var row = (y - 1) % 3
			img.set_pixel(x, y, Color("6e4b2a") if row == 2 else Color("8a6036"))
	if stage >= 1:
		for y in range(2, TILE - 1, 3):
			for x in range(2, TILE - 2, 2):
				var tall = 1 if stage == 1 else 3
				for t in tall:
					px(img, x, y - t, "l" if stage == 1 else ("z" if t < 2 else "Z"))
				if stage == 2:
					px(img, x + 1, y - 2, "Y")
	return img


# A building going up: a bare timber frame, each beam lit on its upper face and shaded below,
# with no outline, standing on its sill beam.
func _scaffold() -> Image:
	var img = Image.create(26, 23, false, Image.FORMAT_RGBA8)
	# Rafters up to the ridge, with a king post under it.
	for pass_n in 2:   # the underside first, then the lit top face over it
		for y in range(1, 10):
			var x_hi = 12 - int(round((y - 1) * 11.0 / 8.0))
			var x_lo = maxi(12 - int(round(y * 11.0 / 8.0)) + 1, 1)
			var row = y + (1 - pass_n)
			for x in range(x_lo, x_hi + 1):
				px(img, x, row, "W" if pass_n == 1 else "w")
				px(img, 25 - x, row, "w" if pass_n == 1 else "b")
	fill(img, 12, 2, 12, 8, "W")
	fill(img, 13, 2, 13, 8, "w")
	# Posts, the top plate and a rail across the middle.
	for x0 in [2, 12, 22]:
		fill(img, x0, 9, x0, 20, "W")
		fill(img, x0 + 1, 9, x0 + 1, 20, "w")
	fill(img, 1, 9, 24, 9, "W")
	fill(img, 1, 10, 24, 10, "w")
	for x0 in [4, 14]:
		fill(img, x0, 15, x0 + 7, 15, "W")
		fill(img, x0, 16, x0 + 7, 16, "w")
	# Knee braces in the top corners of each bay.
	for b in [[4, 1], [11, -1], [14, 1], [21, -1]]:
		for t in 3:
			px(img, b[0] + t * b[1], 13 - t, "W")
			px(img, b[0] + t * b[1], 14 - t, "w")
	# The sill beam it all stands on, and its soft shadow on the grass.
	fill(img, 1, 20, 24, 20, "W")
	fill(img, 1, 21, 24, 21, "w")
	for x in range(1, 25):
		img.set_pixel(x, 22, PAL["G"].lerp(PAL["g"], 0.6))
	return img


# Squares off a building's bottom corners (the outline rounds them) and grows grass clumps
# along its foot, skipping the doorway.
func _ground_building(img: Image, soft := false) -> void:
	var w = img.get_width()
	var base = -1
	for y in range(img.get_height() - 1, -1, -1):
		for x in w:
			if img.get_pixel(x, y).a > 0.0:
				base = y
				break
		if base >= 0:
			break
	if base < 2:
		return
	var x0 = -1
	var x1 = -1
	for x in w:
		if img.get_pixel(x, base - 1).a > 0.0:
			if x0 < 0:
				x0 = x
			x1 = x
	for x in range(x0, x1 + 1):
		if soft:   # a soft shadow on the grass, not a black line
			img.set_pixel(x, base, PAL["G"].lerp(PAL["g"], 0.45).lerp(_shade(img.get_pixel(x, base - 1)), 0.15))
		else:
			px(img, x, base, "k")
	var span = x1 - x0
	for x in ([x0, x0 + span / 4] if soft else [x0, x0 + span / 4, x1 - span / 4, x1]):
		var above = img.get_pixel(x, base - 2)
		if x != x0 and x != x1 and (above == PAL["w"] or above == PAL["b"] or above == PAL["k"]):
			continue   # doorway
		var in_shed = false   # no grass on the floor of an open shed
		for yy in range(maxi(base - 12, 0), base):
			for xx in range(x - 2, x + 3):
				if xx >= 0 and xx < w and img.get_pixel(xx, yy) == PAL["T"]:
					in_shed = true
		if in_shed or img.get_pixel(x, base - 1) in [PAL["j"], PAL["J"]]:
			continue   # nor in the water
		px(img, x - 1, base, "g")
		px(img, x - 1, base - 1, "G")
		px(img, x, base, "G")
		px(img, x, base - 1, "l")
		px(img, x, base - 2, "l")
		px(img, x + 1, base, "g")
		px(img, x + 1, base - 1, "G")
		px(img, x + 1, base - 2, "l")
		px(img, x - 2, base, "G")
		px(img, x + 2, base, "g")


func _shadow(w: int, h: int) -> Image:
	var img = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var c = Color(0.05, 0.12, 0.04, 0.35)
	for y in h:
		for x in w:
			var dx = (x + 0.5 - w / 2.0) / (w / 2.0)
			var dy = (y + 0.5 - h / 2.0) / (h / 2.0)
			if dx * dx + dy * dy <= 1.0:
				img.set_pixel(x, y, c)
	return img


func _cursor(ch: String) -> Image:
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for i in 5:
		for c in [Vector2i(i, 0), Vector2i(0, i), Vector2i(15 - i, 0), Vector2i(15, i),
				Vector2i(i, 15), Vector2i(0, 15 - i), Vector2i(15 - i, 15), Vector2i(15, 15 - i)]:
			img.set_pixel(c.x, c.y, PAL[ch])
	return img


# ---------------------------------------------------------------- toolbar icons (18x18)

func _thick(img: Image, a: Vector2, b: Vector2, ch: String, r := 0) -> void:
	var n = int(maxf(absf(b.x - a.x), absf(b.y - a.y)))
	for i in n + 1:
		var p = a.lerp(b, float(i) / maxf(n, 1))
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				px(img, int(round(p.x)) + dx, int(round(p.y)) + dy, ch)


# A dirt road winding across a patch of meadow.
func _road_icon() -> Image:   # a spade: a road is dug before it is laid
	var img = Image.create(18, 18, false, Image.FORMAT_RGBA8)
	var o = Vector2(14.0, 3.0)                   # top of the handle
	var d = Vector2(-1.0, 1.0).normalized()      # down the handle to the blade
	var n = Vector2(1.0, 1.0).normalized()       # across it; negative is the lit side
	for y in 18:
		for x in 18:
			var q = Vector2(x + 0.5, y + 0.5) - o
			var u = q.dot(d)
			var v = q.dot(n)
			var ch = ""
			var r = Vector2(u + 0.4, v).length()
			if u <= 1.6 and r >= 1.3 and r <= 2.6:
				ch = "W" if v + u < 0.5 else "w"       # the D of the grip
			elif u > 1.6 and u <= 9.0 and absf(v) <= 0.9:
				ch = "W" if v < 0.0 else "w"           # the handle
			elif u > 9.0 and u <= 10.6 and absf(v) <= 1.3:
				ch = "M"                               # the socket
			elif u > 10.6 and u <= 18.5:
				var t = u - 10.6
				var half = 3.2 if t < 4.0 else 3.2 * sqrt(maxf(0.0, 1.0 - pow((t - 4.0) / 3.9, 2.0)))
				if absf(v) <= half:
					ch = "m" if v < -0.8 else ("M" if v < 1.6 else "d")
			if ch != "":
				px(img, x, y, ch)
	soft_outline(img)
	return img


# A red banner waving on a wooden pole with a gold finial, set in a stone.
func _flag_icon() -> Image:
	var img = Image.create(18, 18, false, Image.FORMAT_RGBA8)
	fill(img, 4, 3, 4, 14, "W")
	fill(img, 5, 3, 5, 14, "w")
	fill(img, 4, 1, 5, 2, "y")
	for x in range(6, 16):
		var off = int(round(sin((x - 6) * 0.7) * 1.2))
		var y0 = 3 + off
		var y1 = 9 + off - (1 if x == 15 else 0)
		fill(img, x, y0, x, y1, "f")
		px(img, x, y0, "R")
		px(img, x, y1, "F")
		if cos((x - 6) * 0.7) < -0.4:
			fill(img, x, y0 + 1, x, y1 - 1, "F")
	fill(img, 2, 15, 7, 16, "s")
	fill(img, 3, 15, 6, 15, "S")
	soft_outline(img)
	return img


# A signpost for the distribution screen: a post with three arrow boards, one gold, pointing
# different ways, set in a stone.
func _dist_icon() -> Image:
	var img = Image.create(18, 18, false, Image.FORMAT_RGBA8)
	fill(img, 8, 2, 8, 15, "W")
	fill(img, 9, 2, 9, 15, "w")
	# boards: [left end, right end, top row, pointing right, light, shade]
	for bd in [[3, 15, 3, true, "Z", "z"], [2, 13, 7, false, "p", "P"], [5, 15, 11, true, "p", "P"]]:
		var x0: int = bd[0]
		var x1: int = bd[1]
		var y0: int = bd[2]
		fill(img, x0, y0, x1, y0 + 2, bd[5])
		fill(img, x0, y0, x1, y0, bd[4])
		if bd[3]:   # a point on the right
			px(img, x1 + 1, y0 + 1, bd[5])
			px(img, x1, y0, bd[5])
			px(img, x1, y0 + 2, "Y" if bd[4] == "Z" else "N")
		else:
			px(img, x0 - 1, y0 + 1, bd[5])
			px(img, x0, y0, bd[5])
			px(img, x0, y0 + 2, "N")
		fill(img, x0 + (0 if bd[3] else 1), y0 + 2, x1 - (1 if bd[3] else 0), y0 + 2, "Y" if bd[4] == "Z" else "N")
	px(img, 8, 2, "y")
	px(img, 9, 2, "y")
	fill(img, 5, 15, 12, 16, "s")
	fill(img, 6, 15, 11, 15, "S")
	soft_outline(img)
	return img


# A hammer: a wooden haft with an iron head, flat face on the right, claw on the left.
func _build_icon() -> Image:
	var img = Image.create(18, 18, false, Image.FORMAT_RGBA8)
	fill(img, 8, 7, 8, 16, "W")
	fill(img, 9, 7, 9, 16, "w")
	fill(img, 4, 3, 13, 6, "M")
	fill(img, 4, 3, 13, 3, "m")
	fill(img, 4, 6, 13, 6, "d")
	fill(img, 12, 2, 14, 7, "M")
	fill(img, 12, 2, 14, 2, "m")
	fill(img, 12, 7, 14, 7, "d")
	fill(img, 2, 5, 3, 6, "M")
	px(img, 1, 6, "M")
	px(img, 2, 7, "d")
	fill(img, 7, 7, 10, 7, "d")
	soft_outline(img)
	return img


# A chunky red cross, lit from the top left.
func _remove_icon() -> Image:
	var img = Image.create(18, 18, false, Image.FORMAT_RGBA8)
	for y in 18:
		for x in 18:
			var a = (x - y) / sqrt(2.0)          # across the bar running top left to bottom right
			var b = (x + y - 17.0) / sqrt(2.0)   # across the other bar
			var along_a = (x + y - 17.0) / sqrt(2.0)
			var along_b = (x - y) / sqrt(2.0)
			var ch = ""
			if absf(a) <= 1.9 and absf(along_a) <= 9.6:
				ch = "R" if a > 0.9 else ("F" if a < -0.9 else "f")
			if absf(b) <= 1.9 and absf(along_b) <= 9.6:
				ch = "R" if b < -0.9 else ("F" if b > 0.9 else "f")
			if ch != "":
				px(img, x, y, ch)
	soft_outline(img)
	return img


# A speaker with sound waves, or with a red cross when the sound is off.
func _speaker_icon(on: bool) -> Image:
	var img = Image.create(18, 16, false, Image.FORMAT_RGBA8)
	fill(img, 1, 6, 3, 9, "m")
	for x in range(4, 8):
		var h = x - 3
		fill(img, x, 6 - h, x, 9 + h, "M" if x > 4 else "m")
		px(img, x, 6 - h, "m")
	if on:
		for p in [Vector2i(10, 5), Vector2i(11, 6), Vector2i(11, 7), Vector2i(11, 8), Vector2i(11, 9), Vector2i(10, 10),
				Vector2i(13, 3), Vector2i(14, 4), Vector2i(15, 5), Vector2i(15, 6), Vector2i(15, 7), Vector2i(15, 8),
				Vector2i(15, 9), Vector2i(15, 10), Vector2i(14, 11), Vector2i(13, 12)]:
			px(img, p.x, p.y, "y")
	else:
		_cross(img, 10, 5, 6)
	soft_outline(img)
	amber_edges(img)
	return img


# Two quavers joined by a beam, or greyed with a red cross when the music is off.
func _note_icon(on: bool) -> Image:
	var img = Image.create(18, 16, false, Image.FORMAT_RGBA8)
	var c = "y" if on else "M"
	var lit = "Z" if on else "s"
	var dim = "Y" if on else "d"
	fill(img, 5, 2, 12, 3, c)
	fill(img, 5, 2, 12, 2, lit)       # the beam, lit along its top
	fill(img, 5, 2, 5, 11, c)
	fill(img, 12, 2, 12, 10, c)
	fill(img, 2, 10, 5, 12, c)
	fill(img, 9, 9, 12, 11, c)
	fill(img, 2, 10, 4, 10, lit)      # the heads, lit on top, shaded beneath
	fill(img, 9, 9, 11, 9, lit)
	fill(img, 3, 12, 5, 12, dim)
	fill(img, 10, 11, 12, 11, dim)
	if not on:
		_cross(img, 1, 1, 15)
	soft_outline(img)
	amber_edges(img)
	return img


# A chunky cream plus or minus for the zoom buttons, lit along its top.
func _zoom_icon(plus: bool) -> Image:
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	fill(img, 2, 6, 13, 9, "i")
	fill(img, 2, 6, 13, 6, "i")
	fill(img, 2, 9, 13, 9, "I")
	if plus:
		fill(img, 6, 2, 9, 13, "i")
		fill(img, 6, 13, 9, 13, "I")
		fill(img, 9, 2, 9, 5, "I")
		fill(img, 9, 10, 9, 12, "I")
	soft_outline(img)
	return img


# A folded parchment map with a dotted route to a red X, for starting a new map.
func _map_icon() -> Image:
	var img = Image.create(17, 13, false, Image.FORMAT_RGBA8)
	blit(img, grid([
		"ZZZZZzzzzzZZZZZ",
		"ZllZZzzzzzZZUUZ",
		"ZlllZzzzzzZUUUZ",
		"ZZlZZzzllzZZUZZ",
		"ZZZZZzlllzZZZZZ",
		"ZZZZZzzlzzZfZfZ",
		"ZZZZZzzzzzZZfZZ",
		"ZZZZZzzzzzZfZfZ",
		"ZfZfZfzfzfZZZZZ",
		"ZZZZZzzzzzZZZZZ",
		"YYYYYzzzzzYYYYY",
	]), 1, 1)
	soft_outline(img)
	return img


# The image with a pixel of room all round and a soft shaded edge.
func _framed(src: Image) -> Image:
	var img = Image.create(src.get_width() + 2, src.get_height() + 2, false, Image.FORMAT_RGBA8)
	blit(img, src, 1, 1)
	soft_outline(img)
	amber_edges(img)
	return img


# A red cross, two pixels thick, n pixels across with its top left at (x, y), lit on its
# upper edges.
func _cross(img: Image, x: int, y: int, n: int) -> void:
	for i in n:
		px(img, x + i, y + i, "R")
		px(img, x + i + 1, y + i, "F")
	for i in n:
		px(img, x + n - 1 - i, y + i, "R")
		px(img, x + n - i, y + i, "F")


# Gold arrows for the game speed: one, two or three of them.
func _speed_icon(n: int, size := 1.0) -> Image:   # size 0.5: one small arrow, for half speed
	var img = Image.create(18, 18, false, Image.FORMAT_RGBA8)
	var w = [9.0, 7.0, 5.0][n - 1] * (0.7 if size < 1.0 else 1.0)
	var h = [6.0, 6.0, 5.0][n - 1] * (0.7 if size < 1.0 else 1.0)
	var step = [0.0, 7.0, 5.0][n - 1]
	var x0 = roundf((18.0 - (w + step * (n - 1))) / 2.0)
	var rim = Color("7a4e1c")   # a warm dark amber edge, soft against the wood
	for k in n:
		var arrow = Image.create(18, 18, false, Image.FORMAT_RGBA8)
		var inside = func(x: int, y: int) -> bool:
			var t = (x + 0.5 - (x0 + k * step)) / w
			return t >= 0.0 and t < 1.0 and absf(y + 0.5 - 9.0) <= h * (1.0 - t) + 0.25
		for y in 18:
			for x in 18:
				if not inside.call(x, y):
					continue
				var c = PAL["y"]
				if not inside.call(x, y - 1):
					c = PAL["Z"]   # the lit top edge
				elif not inside.call(x, y + 1):
					c = PAL["Y"]   # the shaded underside
				elif y >= 10:
					c = PAL["y"].lerp(PAL["Y"], 0.35)
				arrow.set_pixel(x, y, c)
		for y in 18:
			for x in 18:
				if arrow.get_pixel(x, y).a > 0.0 or img.get_pixel(x, y).a > 0.0:
					continue
				for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q = Vector2i(x, y) + dd
					if q.x >= 0 and q.y >= 0 and q.x < 18 and q.y < 18 and inside.call(q.x, q.y):
						img.set_pixel(x, y, rim)
						break
		blit(img, arrow, 0, 0)
	return img


# ---------------------------------------------------------------- ground and roads

const GRASS = Color("5a9a48")
const GRASS_DARK = Color("4c8a3d")
const GRASS_DEEP = Color("3f7a35")
const GRASS_LIGHT = Color("6cad57")
const DIRT = Color("b48a58")
const DIRT_DARK = Color("9c764a")
const DIRT_LIGHT = Color("cba06b")
const DIRT_EDGE = Color("6f5a32")

const TILE = 16


func _hash(x: int, y: int) -> int:
	var h = x * 374761393 + y * 668265263
	h = (h ^ (h >> 13)) * 1274126177
	return absi(h ^ (h >> 16))


func grass_tile(variant: int) -> Image:
	var img = Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	img.fill(GRASS)
	var rng = RandomNumberGenerator.new()
	rng.seed = 1000 + variant
	for i in 14:
		img.set_pixel(rng.randi() % TILE, rng.randi() % TILE, GRASS_DARK)
	for i in 10:
		img.set_pixel(rng.randi() % TILE, rng.randi() % TILE, GRASS_LIGHT)
	for i in 3:   # tufts
		var x = 1 + rng.randi() % (TILE - 2)
		var y = 2 + rng.randi() % (TILE - 2)
		img.set_pixel(x, y, GRASS_DEEP)
		img.set_pixel(x - 1, y - 1, GRASS_DEEP)
		img.set_pixel(x + 1, y - 1, GRASS_DEEP)
		img.set_pixel(x, y - 2, GRASS_LIGHT)
	if variant >= 5:   # a few flowers
		var petal = Color("f4efe0") if variant == 5 else Color("f2c94c")
		for i in 2:
			var x = 2 + rng.randi() % (TILE - 4)
			var y = 2 + rng.randi() % (TILE - 4)
			img.set_pixel(x, y, Color("e08a3c") if variant == 5 else Color("b8433a"))
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				img.set_pixel(x + d.x, y + d.y, petal)
	return img


# The whole map's grass at 1x, from tile variants (flowers are rarer).
func ground(gw: int, gh: int) -> Image:
	var tiles = []
	for v in 7:
		tiles.append(grass_tile(v))
	var img = Image.create(gw * TILE, gh * TILE, false, Image.FORMAT_RGBA8)
	for y in gh:
		for x in gw:
			var r = _hash(x, y) % 40
			var v = r % 5 if r < 37 else 5 + (r % 2)
			img.blit_rect(tiles[v], Rect2i(0, 0, TILE, TILE), Vector2i(x * TILE, y * TILE))
	return img


# A shader for the ground texture that brings it gently to life, keeping to whole pixels:
# gusts of wind roll across the grass, brightening it a touch and leaning tuft tips and
# flowers one pixel over; glints drift slowly across open water and the shallows twinkle.
func ground_shader_code() -> String:
	var v = func(c: Color) -> String: return "vec3(%.5f, %.5f, %.5f)" % [c.r, c.g, c.b]
	return """shader_type canvas_item;
uniform float wind_t;
const vec3 G_BASE = %s;
const vec3 G_DARK = %s;
const vec3 G_DEEP = %s;
const vec3 G_LIGHT = %s;
const vec3 F_A = %s;
const vec3 F_B = %s;
const vec3 F_C = %s;
const vec3 F_D = %s;
const vec3 W_SHORE = %s;
const vec3 W_MID = %s;
const vec3 W_OPEN = %s;
const vec3 W_DEEP = %s;
const vec3 W_GLINT = %s;
const vec3 D_BASE = %s;
const vec3 D_DARK = %s;
const vec3 D_LIGHT = %s;
const vec3 D_DEEP = %s;
const vec3 R_LIGHT = %s;
const vec3 H_LOW = %s;
const vec3 H_HIGH = %s;
const vec3 H_TOP = %s;

bool same(vec3 a, vec3 b) { return all(lessThan(abs(a - b), vec3(0.006))); }
bool flower(vec3 c) { return same(c, F_A) || same(c, F_B) || same(c, F_C) || same(c, F_D); }
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// Gusts: two layers of smooth value noise blowing past at different speeds and slightly
// different angles, so patches grow, merge and fade instead of repeating. (Mirrored in
// game.gd's _gust, which the trees, leaves and wisps follow.)
float lattice(vec2 p) {
	vec3 p3 = fract(vec3(p.x, p.y, p.x) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vnoise(vec2 q) {
	vec2 i = floor(q);
	vec2 f = q - i;
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(lattice(i), lattice(i + vec2(1.0, 0.0)), u.x), mix(lattice(i + vec2(0.0, 1.0)), lattice(i + vec2(1.0, 1.0)), u.x), u.y);
}
float gust(vec2 t, float time) {
	float n = 0.62 * vnoise(t * 0.018 - vec2(0.27, 0.07) * time) + 0.38 * vnoise(t * 0.043 - vec2(0.9, -0.2) * time + vec2(17.0, 5.0));
	return (n - 0.5) * 4.0;
}
vec3 at(sampler2D tex, vec2 ps, vec2 t) { return texture(tex, (t + 0.5) * ps).rgb; }
bool tip(sampler2D tex, vec2 ps, vec2 t, vec3 c, vec3 light, vec3 deep) {
	return same(c, light) && same(at(tex, ps, t + vec2(-1.0, 1.0)), deep) && same(at(tex, ps, t + vec2(1.0, 1.0)), deep);
}
// The upper two rows of a tuft: its tip, or one of the two blades just below it.
bool blade(sampler2D tex, vec2 ps, vec2 t, vec3 c, vec3 light, vec3 deep) {
	if (tip(tex, ps, t, c, light, deep)) {
		return true;
	}
	if (!same(c, deep)) {
		return false;
	}
	vec2 l = t + vec2(1.0, -1.0);
	vec2 r = t + vec2(-1.0, -1.0);
	return tip(tex, ps, l, at(tex, ps, l), light, deep) || tip(tex, ps, r, at(tex, ps, r), light, deep);
}

void fragment() {
	vec2 ps = TEXTURE_PIXEL_SIZE;
	vec2 t = floor(UV / ps);
	vec4 src = texture(TEXTURE, (t + 0.5) * ps);
	vec3 c = src.rgb;
	bool rock = src.a > 0.99 && src.a < 0.999;
	if (rock) {
		// Bare rock on the wastes: the gusts pass over it as a faint lightening.
		float g = gust(t, wind_t);
		c = mix(c, R_LIGHT, g > 0.8 ? 0.3 : (g > 0.45 ? 0.15 : 0.0));
	} else if (same(c, W_OPEN) || same(c, W_DEEP) || same(c, W_GLINT)) {
		c = same(c, W_GLINT) ? W_OPEN : c;
		vec2 cell = vec2(floor((t.x - wind_t * 1.5) / 3.0), t.y);
		float h = hash(cell);
		if (h < 0.035 && sin(wind_t * 1.3 + h * 180.0) > 0.1) {
			c = W_GLINT;
		}
	} else if (same(c, W_MID)) {
		if (sin(wind_t * 1.7 + hash(t) * 6.2832) > 0.985) {
			c = W_SHORE;
		}
	} else if (same(c, D_BASE) || same(c, D_DARK) || same(c, D_LIGHT) || same(c, D_DEEP)) {
		// Dry grass by the wastes: its tufts lean and it pales in the gusts like the green.
		float g = gust(t, wind_t);
		if (gust((floor(t / 16.0) + 0.5) * 16.0, wind_t) > 0.6) {
			vec2 lt = t - vec2(1.0, 0.0);
			vec3 l = at(TEXTURE, ps, lt);
			if (blade(TEXTURE, ps, lt, l, D_LIGHT, D_DEEP)) {
				c = l;
			} else if (blade(TEXTURE, ps, t, c, D_LIGHT, D_DEEP)) {
				c = D_BASE;
			}
		}
		if (same(c, D_BASE) || same(c, D_DARK)) {
			c = mix(c, D_LIGHT, g > 0.8 ? 0.5 : (g > 0.45 ? 0.25 : 0.0));
		}
	} else {
		float g = gust(t, wind_t);
		// Each tile leans as one, so a flower or tuft is never split by a gust's edge.
		if (gust((floor(t / 16.0) + 0.5) * 16.0, wind_t) > 0.6) {
			vec2 lt = t - vec2(1.0, 0.0);
			vec3 l = at(TEXTURE, ps, lt);
			if (blade(TEXTURE, ps, lt, l, G_LIGHT, G_DEEP) || flower(l)) {
				c = l;
			} else if (blade(TEXTURE, ps, t, c, G_LIGHT, G_DEEP) || flower(c)) {
				c = G_BASE;
			}
		}
		if (same(c, G_BASE) || same(c, G_DARK)) {
			c = mix(c, G_LIGHT, g > 0.8 ? 0.55 : (g > 0.45 ? 0.3 : 0.0));
		} else if (same(c, H_LOW) || same(c, H_HIGH) || same(c, H_TOP)) {
			// The highland turf's own shades pale in the gusts too.
			c = mix(c, H_TOP, g > 0.8 ? 0.5 : (g > 0.45 ? 0.25 : 0.0));
		}
	}
	COLOR = vec4(c, rock ? 1.0 : src.a);
}
""" % [v.call(GRASS), v.call(GRASS_DARK), v.call(GRASS_DEEP), v.call(GRASS_LIGHT),
		v.call(Color("e08a3c")), v.call(Color("b8433a")), v.call(Color("f4efe0")), v.call(Color("f2c94c")),
		v.call(Color("86bde4")), v.call(Color("5f97cd")), v.call(Color("4b80ba")), v.call(Color("3c6ca6")), v.call(Color("7fb2dd")),
		v.call(DRY[0]), v.call(DRY[1]), v.call(DRY[2]), v.call(DRY_TUFT), v.call(Color("cdbe9b")),
		v.call(HILL[0]), v.call(HILL[3]), v.call(HILL[4])]


# Paints one road (a list of tile positions) as a dirt track into the road overlay.
func paint_road(img: Image, path: Array) -> void:
	var dirt = {}
	for i in path.size():
		var c = Vector2i(path[i].x * TILE + TILE / 2, path[i].y * TILE + TILE / 2)
		var r = 4 if i == 0 or i == path.size() - 1 else 3
		_mark(dirt, c.x - r, c.y - r, c.x + r - 1, c.y + r - 1)
		if i + 1 < path.size():
			var n = Vector2i(path[i + 1].x * TILE + TILE / 2, path[i + 1].y * TILE + TILE / 2)
			_mark(dirt, mini(c.x, n.x) - 3, mini(c.y, n.y) - 3, maxi(c.x, n.x) + 2, maxi(c.y, n.y) + 2)
	_paint_dirt(img, dirt)


# A narrow footpath from a building's door (at the foot of its tile) down to its flag below.
func paint_footpath(img: Image, building: Vector2i) -> void:
	var dirt = {}
	var c = Vector2i(building.x * TILE + TILE / 2, building.y * TILE + TILE / 2)
	_mark(dirt, c.x - 2, c.y + 5, c.x + 1, c.y + TILE)
	_mark(dirt, c.x - 1, c.y + 4, c.x, c.y + 4)
	_paint_dirt(img, dirt)


func _paint_dirt(img: Image, dirt: Dictionary) -> void:
	var w = img.get_width()
	var h = img.get_height()
	for p in dirt:
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h:
			continue
		var n = _hash(p.x, p.y) % 12
		img.set_pixel(p.x, p.y, DIRT_LIGHT if n == 0 else (DIRT_DARK if n < 3 else DIRT))
	for p in dirt:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q = p + d
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or dirt.has(q):
				continue
			var existing = img.get_pixel(q.x, q.y)
			if existing.a == 0.0 or existing == DIRT_EDGE:
				img.set_pixel(q.x, q.y, DIRT_EDGE)


# Paints ponds (a set of tile positions) into the ground image. The shoreline is a smooth
# blob around the water tiles (each tile adds a soft round "metaball"; a little ripple noise
# makes it wander), so ponds look natural while staying on their own tiles. Water is darker
# away from the shore, the bank is dark mud, and reeds grow in places along it.
func paint_water(img: Image, tiles: Dictionary) -> void:
	var w = img.get_width()
	var h = img.get_height()
	var sigma2 = 0.75 * 0.75 * TILE * TILE
	var area = {}   # tiles to evaluate: the water tiles and their neighbours
	for t in tiles:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				area[t + Vector2i(dx, dy)] = true
	var wet = {}
	for t in area:
		var near = []   # the centres of the water tiles round this one, looked up once per tile
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var n = t + Vector2i(dx, dy)
				if tiles.has(n):
					near.append(Vector2(n.x * TILE + TILE / 2.0, n.y * TILE + TILE / 2.0))
		for ly in TILE:
			for lx in TILE:
				var x = t.x * TILE + lx
				var y = t.y * TILE + ly
				if x < 0 or y < 0 or x >= w or y >= h:
					continue
				var f = 0.0
				for c in near:
					f += exp(-((x + 0.5 - c.x) ** 2 + (y + 0.5 - c.y) ** 2) / sigma2)
				f += 0.12 * sin(x * 0.31 + y * 0.07) * sin(y * 0.27 - x * 0.05)
				if f > 0.75:
					wet[Vector2i(x, y)] = true
	# Distance from the shore, for shallow and deep water.
	var depth = {}
	var queue = []
	for p in wet:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if not wet.has(p + d):
				depth[p] = 0
				queue.append(p)
				break
	var qi = 0
	while qi < queue.size():
		var p = queue[qi]
		qi += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q = p + d
			if wet.has(q) and not depth.has(q):
				depth[q] = depth[p] + 1
				queue.append(q)
	var shades = [Color("86bde4"), Color("5f97cd"), Color("5f97cd"), Color("4b80ba"), Color("4b80ba"), Color("4b80ba")]
	var deep = Color("3c6ca6")
	var ripple = Color("7fb2dd")
	for p in wet:
		var dp = depth.get(p, 9)
		var c = shades[dp] if dp < shades.size() else deep
		if dp >= 4 and _hash(p.x / 3, p.y) % 37 == 0:
			c = ripple   # short horizontal glints on open water
		img.set_pixel(p.x, p.y, c)
	var bank = Color("3d3020")
	var reeds = [Color("2f6b34"), Color("3f8a3c"), Color("6db85a")]
	for p in wet:
		if depth.get(p, 9) != 0:
			continue
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q = p + d
			if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h or wet.has(q):
				continue
			img.set_pixel(q.x, q.y, bank)
			if _hash(q.x, q.y * 3) % 19 == 0:
				for k in range(1, 4 + _hash(q.y, q.x) % 2):   # a reed growing up from the bank
					if q.y - k >= 0:
						img.set_pixel(q.x, q.y - k, reeds[mini(k - 1, 2)])


# Paints the dry wastes (a set of tile positions) into the ground image. The rocky ground
# covers the tiles themselves, with a smooth edge like the ponds; around it the grass dries
# out in two stages, from green to straw-coloured to the bare rock, each change dithered so it
# fades instead of stopping at a line. The rock is mottled, cracked and strewn with stones.
const DRY = [Color("a39d58"), Color("908a4b"), Color("b8ad68")]   # dry grass: base, dark, light
const DRY_TUFT = Color("7f7a3e")
const DUSTY = [Color("9a9062"), Color("918659"), Color("a59a6e")]   # dusty earth: between straw and rock

func paint_wastes(img: Image, tiles: Dictionary) -> void:
	if tiles.is_empty():
		return
	var w = img.get_width()
	var h = img.get_height()
	# Smooth fields from the tile mask: a little blurred for the rock's edge, more for the
	# dry grass around it, then scaled up to pixels (in native code, so it's quick).
	var rock_f = _tile_field(tiles, w / TILE, h / TILE, 1)
	var dry_f = _tile_field(tiles, w / TILE, h / TILE, 4)
	var area = {}   # only the tiles near the wastes need looking at
	for t in tiles:
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				area[t + Vector2i(dx, dy)] = true
	var field = {}   # pixel -> 0..1 dry grass, or 1 + depth for bare rock
	var dusty = {}   # pixels of dusty earth between the dry grass and the rock
	for t in area:
		if t.x < 0 or t.y < 0 or t.x * TILE >= w or t.y * TILE >= h:
			continue
		for ly in TILE:
			for lx in TILE:
				var x = t.x * TILE + lx
				var y = t.y * TILE + ly
				var wob = 0.08 * sin(x * 0.27 + y * 0.11) * sin(y * 0.33 - x * 0.07)
				var r = (_hash(x * 7 + 3, y * 5 + 1) % 1000) / 1000.0   # dither
				var fr = rock_f.get_pixel(x, y).r + wob
				var edge = 0.47 + 0.3 * (r - 0.5)   # a wide dither, so the rock frays at its edge
				if fr > edge:
					field[Vector2i(x, y)] = 1.0 + fr
					continue
				if fr > maxf(edge - 0.12, 0.26):   # then a band of dusty earth, mixed into both
					field[Vector2i(x, y)] = 0.99
					dusty[Vector2i(x, y)] = true
					continue
				var fd = dry_f.get_pixel(x, y).r + wob
				if fd > 0.08 + 0.2 * r:
					field[Vector2i(x, y)] = fd
	var rock = PAL["1"]
	var dark = PAL["2"]
	var light = PAL["3"]
	var mottle = [Color("857760"), rock, Color("998a6f")]
	var dry = DRY
	var dry_tuft = DRY_TUFT
	var meadow = [GRASS, GRASS_DARK, GRASS_LIGHT, GRASS_DEEP, Color("e08a3c"), Color("b8433a"), Color("f4efe0"), Color("f2c94c")]
	for p in field.keys():   # only the meadow turns to dry ground: ponds and their shores stay
		if not img.get_pixel(p.x, p.y) in meadow:
			field.erase(p)
			dusty.erase(p)
	for p in field:
		var f: float = field[p]
		var c: Color
		if dusty.has(p):
			c = DUSTY[_hash(p.x * 3, p.y * 5) % 3]
		elif f < 1.0:
			# Dry grass: straw-coloured, keeping the green grass's specks and tufts in dry tones.
			var old = img.get_pixel(p.x, p.y)
			c = dry[0]
			if old == GRASS_DARK:
				c = dry[1]
			elif old == GRASS_LIGHT:
				c = dry[2]
			elif old == GRASS_DEEP:
				c = dry_tuft
			elif old != GRASS:
				c = dry[2] if _hash(p.x, p.y) % 2 else dry[1]   # flowers wither
		else:
			c = mottle[clampi(int(_smooth_noise(p.x / 6.0, p.y / 5.0) * 3.0), 0, 2)]
			var n = _hash(p.x, p.y) % 29
			if n == 0:
				c = light
			elif n < 3:
				c = dark
		img.set_pixel(p.x, p.y, c)
	# Cracks in the bare rock: short wandering dark lines.
	for p in field:
		if field[p] < 1.75 or _hash(p.x * 11, p.y * 13) % 140 != 0:
			continue
		var q = p
		for i in 4 + _hash(p.y, p.x) % 5:
			if not field.has(q) or field[q] < 1.6:
				break
			img.set_pixel(q.x, q.y, dark)
			q += Vector2i(1, 0) if _hash(q.x, q.y * 3) % 3 else Vector2i(0, 1)
	# Loose stones: a light top over a dark base.
	for p in field:
		if field[p] > 1.7 and _hash(p.x * 3, p.y * 7) % 71 == 0 and field.get(p + Vector2i(1, 1), 0.0) > 1.7:
			img.set_pixel(p.x, p.y, light)
			img.set_pixel(p.x + 1, p.y, light)
			img.set_pixel(p.x, p.y + 1, dark)
			img.set_pixel(p.x + 1, p.y + 1, PAL["4"])
	# A few clumps of dry grass hanging on in the rock, thinning towards the middle.
	var clump = {}
	for p in field:
		var f: float = field[p]
		if f < 1.0 or _hash(p.x * 5 + 7, p.y * 9 + 2) % int(lerpf(200.0, 900.0, clampf((f - 1.5) * 2.5, 0.0, 1.0))) != 0:
			continue
		var ok = true
		for dy in range(-4, 3):
			for dx in range(-5, 6):
				if field.get(p + Vector2i(dx, dy), 0.0) < 1.0 or clump.has(p + Vector2i(dx, dy)):
					ok = false
		if not ok:
			continue
		var big = _hash(p.x * 3, p.y + 5) % 3 != 0
		for dy in range(-2, 3):   # a little patch of straw for it to stand in
			for dx in range(-5, 6):
				if absi(dx) + absi(dy) * 2 <= (5 if big else 3) and _hash(p.x + dx * 7, p.y + dy * 5) % 5 != 0:
					var q = p + Vector2i(dx, dy)
					img.set_pixel(q.x, q.y, dry[1] if _hash(q.x, q.y * 7) % 3 == 0 else dry[0])
					clump[q] = true
		var tufts = [p + Vector2i(-2, 0), p + Vector2i(2, 1), p + Vector2i(0, -1)] if big else [p]
		for t in tufts:   # the same shape as the meadow's tufts, so the gusts bend them
			for q in [t, t + Vector2i(-1, -1), t + Vector2i(1, -1)]:
				img.set_pixel(q.x, q.y, dry_tuft)
				clump[q] = true
			img.set_pixel(t.x, t.y - 2, dry[2])
			clump[t + Vector2i(0, -2)] = true
	# Mark the bare rock (alpha 254) so the ground shader can lighten it in the gusts too.
	for p in field:
		if (field[p] >= 1.0 or dusty.has(p)) and not clump.has(p):
			var c = img.get_pixel(p.x, p.y)
			c.a8 = 254
			img.set_pixel(p.x, p.y, c)


# Paints the highlands' rolling hills (a set of tile positions) into the ground image: the
# grass rises and falls in low swells, lit on the slopes that face the light (from the left)
# and darker on the far sides, with heather in place of the meadow's flowers and the odd grey
# stone. Its edge fades into the meadow like the wastes'. Round the mountains (`rocky`
# tiles) the grass wears through to scree.
const HILL = [Color("427a3b"), Color("4c8a3d"), Color("5a9a48"), Color("68a950"), Color("78b65a")]   # deep shade to crest
const HEATHER = [Color("7e5a8c"), Color("a27aae"), Color("5f4a6a")]
const SCREE = [Color("858b98"), Color("767c8b"), Color("9aa0ab"), Color("5f6473")]   # mid, dark, light, darkest

func paint_hills(img: Image, tiles: Dictionary, rocky := {}) -> void:
	if tiles.is_empty():
		return
	var w = img.get_width()
	var h = img.get_height()
	var hill_f = _tile_field(tiles, w / TILE, h / TILE, 2)
	var rock_f = _tile_field(rocky, w / TILE, h / TILE, 1) if not rocky.is_empty() else null
	var area = {}
	for t in tiles:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				area[t + Vector2i(dx, dy)] = true
	var meadow = [GRASS, GRASS_DARK, GRASS_LIGHT, GRASS_DEEP, Color("e08a3c"), Color("b8433a"), Color("f4efe0"), Color("f2c94c")]
	var scree = {}
	for t in area:
		if t.x < 0 or t.y < 0 or t.x * TILE >= w or t.y * TILE >= h:
			continue
		for ly in TILE:
			for lx in TILE:
				var x = t.x * TILE + lx
				var y = t.y * TILE + ly
				var wob = 0.08 * sin(x * 0.23 + y * 0.13) * sin(y * 0.29 - x * 0.09)
				var f = hill_f.get_pixel(x, y).r + wob
				if f < 0.28:
					continue   # still meadow, whatever the dither (the quick test first)
				var old = img.get_pixel(x, y)
				if not old in meadow:
					continue   # ponds and their banks stay as they are
				var r = (_hash(x * 5 + 2, y * 3 + 9) % 1000) / 1000.0
				if f < 0.28 + 0.36 * r:
					continue   # still meadow
				if rock_f != null and rock_f.get_pixel(x, y).r + wob > 0.62 + 0.3 * (r - 0.5):
					scree[Vector2i(x, y)] = true
					continue
				# Which way the ground slopes here: lit where it rises away from the light.
				# (The swells written out in place: this runs for every pixel of the hills.)
				var x1 = x + 2.0
				var y1 = y + 3.0
				var x0 = x - 2.0
				var y0 = y - 3.0
				var s1 = _smooth_noise(x1 / 30.0, y1 / 20.0) * 0.7 + _smooth_noise(x1 / 13.0 + 7.0, y1 / 9.0) * 0.3
				var s0 = _smooth_noise(x0 / 30.0, y0 / 20.0) * 0.7 + _smooth_noise(x0 / 13.0 + 7.0, y0 / 9.0) * 0.3
				var s = (s1 - s0) * 9.0 + (r - 0.5) * 0.35
				var tone = clampi(int(round(s * 2.0)) + 2, 0, 4)
				var c = HILL[tone]
				if old == GRASS_DARK:
					c = HILL[maxi(tone - 1, 0)]
				elif old == GRASS_LIGHT and y + 1 < h and x > 0 and x + 1 < w and img.get_pixel(x - 1, y + 1) == GRASS_DEEP \
						and img.get_pixel(x + 1, y + 1) == GRASS_DEEP:
					c = GRASS_LIGHT   # a tuft's tip, so the gusts bend it
				elif old == GRASS_LIGHT:
					c = HILL[mini(tone + 1, 4)]
				elif old == GRASS_DEEP:
					c = GRASS_DEEP   # tufts stay tufts, so the gusts still bend them
				elif old != GRASS:
					c = HEATHER[_hash(x, y) % 2]   # heather where the meadow had flowers
				img.set_pixel(x, y, c)
	# Heather in low clumps, and grey stones poking through the turf.
	for t in area:
		if not tiles.has(t):
			continue
		var hx = _hash(t.x * 13 + 5, t.y * 7 + 3)
		var cx = t.x * TILE + 2 + hx % 12
		var cy = t.y * TILE + 3 + (hx / 16) % 10
		if scree.has(Vector2i(cx, cy)) or not img.get_pixel(cx, cy) in HILL:
			continue
		if hx % 5 < 2:
			for q in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1), Vector2i(2, 1)]:
				var p = Vector2i(cx, cy) + q
				img.set_pixel(p.x, p.y, HEATHER[2] if q.y == 1 and q.x != 0 else HEATHER[(q.x + 2) % 2])
		elif hx % 5 == 2:
			img.set_pixel(cx, cy, SCREE[2])
			img.set_pixel(cx + 1, cy, SCREE[0])
			img.set_pixel(cx, cy + 1, SCREE[1])
			img.set_pixel(cx + 1, cy + 1, SCREE[3])
	# Scree round the mountains' feet: broken grey stone, mottled, with turf in its gaps.
	for p in scree:
		var n = _smooth_noise(p.x / 4.0, p.y / 3.0)
		var c = SCREE[0] if n > 0.45 else SCREE[1]
		var k = _hash(p.x * 3, p.y * 7) % 23
		if k == 0:
			c = SCREE[2]
		elif k == 1:
			c = SCREE[3]
		elif n < 0.4:
			c = HILL[1] if k % 3 else HILL[0]   # turf in the gaps
		img.set_pixel(p.x, p.y, c)
	for p in scree:   # loose stones: a light top over a dark base
		if _hash(p.x * 7, p.y * 5) % 37 == 0 and scree.has(p + Vector2i(1, 1)):
			img.set_pixel(p.x, p.y, SCREE[2])
			img.set_pixel(p.x + 1, p.y, SCREE[2])
			img.set_pixel(p.x, p.y + 1, SCREE[1])
			img.set_pixel(p.x + 1, p.y + 1, SCREE[3])


# Paints the river's banks into the ground image: clay on the near side, sand on the far.
# Each covers its tiles with a frayed, dithered edge like the wastes', and only over meadow
# (the water and its muddy rim stay). The clay is a mottled red-brown, streaked darker where
# it is wet and dotted with pebbles; the sand is pale, rippled by the wind, with a few shells.
const CLAY_C = [Color("a5674a"), Color("8e553c"), Color("b97a59"), Color("74432f")]   # base, dark, light, wet
const SAND_C = [Color("dcc792"), Color("c9b27c"), Color("ebdcae"), Color("b39b68")]   # base, dark, light, ripple

func paint_banks(img: Image, clay: Dictionary, sand: Dictionary) -> void:
	var w = img.get_width()
	var h = img.get_height()
	var meadow = [GRASS, GRASS_DARK, GRASS_LIGHT, GRASS_DEEP, Color("e08a3c"), Color("b8433a"), Color("f4efe0"), Color("f2c94c")]
	for kind in [clay, sand]:
		if kind.is_empty():
			continue
		var is_clay = kind == clay
		var f_img = _tile_field(kind, w / TILE, h / TILE, 1)
		var area = {}
		for t in kind:
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					area[t + Vector2i(dx, dy)] = true
		var pal = CLAY_C if is_clay else SAND_C
		var painted = {}
		for t in area:
			if t.x < 0 or t.y < 0 or t.x * TILE >= w or t.y * TILE >= h:
				continue
			for ly in TILE:
				for lx in TILE:
					var x = t.x * TILE + lx
					var y = t.y * TILE + ly
					var old = img.get_pixel(x, y)
					if not old in meadow:
						continue
					var r = (_hash(x * 7 + 5, y * 3 + 2) % 1000) / 1000.0
					var wob = 0.08 * sin(x * 0.29 + y * 0.12) * sin(y * 0.31 - x * 0.08)
					var f = f_img.get_pixel(x, y).r + wob
					if f < 0.4 + 0.3 * (r - 0.5):
						continue
					var c: Color
					if is_clay:
						var n = _smooth_noise(x / 7.0, y / 4.0)
						c = pal[1] if n < 0.35 else (pal[2] if n > 0.75 else pal[0])
						if _smooth_noise(x / 3.0 + 11.0, y / 9.0) > 0.82:
							c = pal[3]   # a wet streak
						var k = _hash(x, y) % 41
						if k == 0:
							c = pal[2]
						elif k == 1:
							c = pal[3]
					else:
						c = pal[0]
						# Ripples: wavy lines blown across the sand, a light crest over a dark trough.
						var wave = fmod(y + 3.0 * sin(x * 0.21) + 1.5 * sin(x * 0.07 + y * 0.05), 6.0)
						if wave < 1.0:
							c = pal[3] if _hash(x, y * 3) % 4 else pal[1]
						elif wave < 2.0:
							c = pal[2]
						var k = _hash(x * 3, y) % 53
						if k == 0:
							c = pal[1]
						elif k == 1:
							c = Color("f4ecd8")   # a shell
					if old == GRASS_DEEP and f < 0.62:
						c = GRASS_DEEP   # tufts at the edge stay, so the gusts still bend them
					img.set_pixel(x, y, c)
					painted[Vector2i(x, y)] = true
		if is_clay:   # pebbles: a light top over a dark base
			for p in painted:
				if _hash(p.x * 5, p.y * 11) % 97 == 0 and painted.has(p + Vector2i(1, 1)):
					img.set_pixel(p.x, p.y, Color("c9b9a4"))
					img.set_pixel(p.x + 1, p.y, Color("a8988a"))
					img.set_pixel(p.x, p.y + 1, Color("6f5a4a"))
					img.set_pixel(p.x + 1, p.y + 1, Color("5b4638"))


# A smooth 0..1 field over the whole map at pixel scale: 1 on the given tiles, blurred
# `passes` times at tile scale (each pass spreads it about half a tile), then scaled up.
func _tile_field(tiles: Dictionary, gw: int, gh: int, passes: int) -> Image:
	var v = PackedFloat32Array()
	v.resize(gw * gh)
	for t in tiles:
		v[t.y * gw + t.x] = 1.0
	for i in passes:
		var nv = PackedFloat32Array()
		nv.resize(gw * gh)
		for y in gh:
			for x in gw:
				var sum = 0.0
				var wsum = 0.0
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var xx = x + dx
						var yy = y + dy
						if xx < 0 or yy < 0 or xx >= gw or yy >= gh:
							continue
						var k = (2.0 if dx == 0 else 1.0) * (2.0 if dy == 0 else 1.0)
						sum += v[yy * gw + xx] * k
						wsum += k
				nv[y * gw + x] = sum / wsum
		v = nv
	var img = Image.create(gw, gh, false, Image.FORMAT_L8)
	for y in gh:
		for x in gw:
			var c = clampf(v[y * gw + x], 0.0, 1.0)
			img.set_pixel(x, y, Color(c, c, c))
	img.resize(gw * TILE, gh * TILE, Image.INTERPOLATE_CUBIC)
	return img


# Smooth value noise in 0..1 from the tile hash, for soft patches.
func _smooth_noise(x: float, y: float) -> float:
	var ix = int(floor(x))
	var iy = int(floor(y))
	var fx = x - ix
	var fy = y - iy
	var u = fx * fx * (3.0 - 2.0 * fx)
	var v = fy * fy * (3.0 - 2.0 * fy)
	# _hash() of the four corners, written out in place: the ground painters call this for
	# a great many pixels.
	var ax = ix * 374761393
	var bx = (ix + 1) * 374761393
	var ay = iy * 668265263
	var by = (iy + 1) * 668265263
	var h = ax + ay
	h = (h ^ (h >> 13)) * 1274126177
	var h00 = (absi(h ^ (h >> 16)) % 1000) / 1000.0
	h = bx + ay
	h = (h ^ (h >> 13)) * 1274126177
	var h10 = (absi(h ^ (h >> 16)) % 1000) / 1000.0
	h = ax + by
	h = (h ^ (h >> 13)) * 1274126177
	var h01 = (absi(h ^ (h >> 16)) % 1000) / 1000.0
	h = bx + by
	h = (h ^ (h >> 13)) * 1274126177
	var h11 = (absi(h ^ (h >> 16)) % 1000) / 1000.0
	return lerpf(lerpf(h00, h10, u), lerpf(h01, h11, u), v)


func _mark(set: Dictionary, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			set[Vector2i(x, y)] = true


# ---------------------------------------------------------------- interface

const UI_C = {
	"k": Color("2e1e14"),   # the dark between boards
	"H": Color("b07c48"),   # wood catching the light
	"W": Color("8a5c35"),   # wood
	"w": Color("6a4428"),   # wood in shade
	"b": Color("4b301c"),   # wood in deep shade
	"P": Color("46301f"),   # the panel's planks
	"p": Color("3d2919"),   # plank grain
	"q": Color("33221a"),   # the gaps between planks
	"F": Color("6e4a2d"),   # a card's face
	"f": Color("5c3d25"),   # a card's sunken middle
	"I": Color("c9c6bb"),   # iron in the light
	"i": Color("8f8c84"),   # iron
	"j": Color("63605b"),   # iron in shade
	"y": Color("f2c94c"),   # gold
	"Y": Color("c99a2e"),   # gold in shade
}


func _ui_px(img: Image, x: int, y: int, ch: String) -> void:
	if ch != "." and x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, UI_C[ch])


# A ring `d` pixels in from the edge: `tl` along the top and left, `br` along the bottom and right.
func _ui_ring(img: Image, d: int, tl: String, br: String) -> void:
	var w = img.get_width()
	var h = img.get_height()
	for x in range(d, w - d):
		_ui_px(img, x, d, tl)
		_ui_px(img, x, h - 1 - d, br)
	for y in range(d + 1, h - 1 - d):
		_ui_px(img, d, y, tl)
		_ui_px(img, w - 1 - d, y, br)


# Iron corner brackets: an L of strap iron in each corner, lit from the top left, with rivets.
func _ui_brackets(img: Image, top := true) -> void:
	var w = img.get_width()
	var h = img.get_height()
	var n = 13   # arm length
	var t = 5    # arm width
	var on = func(x: int, y: int) -> bool:
		var lx = x if x < w / 2 else w - 1 - x
		var ly = y if y < h / 2 else h - 1 - y
		return lx >= 0 and ly >= 0 and lx < n and ly < n and (lx < t or ly < t)
	for y in h:
		for x in w:
			if not on.call(x, y) or (not top and y < h / 2):
				continue
			var ch = "i"
			if not on.call(x, y - 1) or not on.call(x - 1, y) or y == 0 or x == 0:
				ch = "I"
			if not on.call(x, y + 1) or not on.call(x + 1, y) or y == h - 1 or x == w - 1:
				ch = "j"
			_ui_px(img, x, y, ch)
	for c in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		for r in [Vector2i(2, 2), Vector2i(9, 2), Vector2i(2, 9)]:
			var x = r.x if c.x == 0 else w - 2 - r.x
			var y = r.y if c.y == 0 else h - 2 - r.y
			if not top and c.y == 0:
				continue
			_ui_px(img, x, y, "I")
			_ui_px(img, x + 1, y, "i")
			_ui_px(img, x, y + 1, "i")
			_ui_px(img, x + 1, y + 1, "j")


# The build menu's frame: a bevelled wooden border with iron corners round a floor of
# dark planks. 46x46, cut 15 from each edge; the middle tiles every 16.
func _ui_panel() -> Image:
	var img = Image.create(46, 46, false, Image.FORMAT_RGBA8)
	for y in 46:
		for x in 46:
			var r = (y + 1) % 8
			var ch = "q" if r == 7 else ("p" if (x * 7 + y * 3) % 11 == 0 and r > 0 else "P")
			_ui_px(img, x, y, ch)
	_ui_ring(img, 0, "k", "k")
	_ui_ring(img, 1, "H", "w")
	_ui_ring(img, 2, "W", "w")
	_ui_ring(img, 3, "W", "b")
	_ui_ring(img, 4, "W", "b")
	_ui_ring(img, 5, "w", "b")
	_ui_ring(img, 6, "k", "k")
	_ui_ring(img, 7, "q", "w")
	_ui_brackets(img)
	return img


# A building card: a raised wooden board with a grain running across it, a sunken middle,
# and a nail in each top corner. 52x52, cut 10 from each edge; the middle tiles every 32.
func _ui_card(rim: String, rim_dark: String, face: String, middle: String, nails := true, seed_n := 5) -> Image:
	var img = Image.create(52, 52, false, Image.FORMAT_RGBA8)
	var base: Color = UI_C[middle]
	img.fill(base)
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_n
	for y in 52:   # just a hint of grain: a few faint streaks, wrapping so the tiles meet
		if rng.randf() > 0.22:
			continue
		var x = rng.randi_range(0, 31)
		var n = rng.randi_range(3, 8)
		var c = base.darkened(0.07)
		for i in n:
			var xx = (x + i) % 32
			img.set_pixel(xx, y, c)
			if xx + 32 < 52:
				img.set_pixel(xx + 32, y, c)
	_ui_ring(img, 0, "k", "k")
	_ui_ring(img, 1, rim, rim_dark)
	_ui_ring(img, 2, face, face)
	for c in ([Vector2i(4, 4), Vector2i(44, 4), Vector2i(4, 44), Vector2i(44, 44)] if nails else []):
		_ui_nail(img, c.x, c.y)
	return img


# A round nail head lit from the top left, with its shadow down and to the right.
const UI_NAIL = [
	".kk.",
	"kIjk",
	"kjjk",
	".kk.",
]


func _ui_nail(img: Image, x: int, y: int) -> void:
	for r in UI_NAIL.size():
		for c in UI_NAIL[r].length():
			_ui_px(img, x + c, y + r, UI_NAIL[r][c])


# The name plate over the menu: a board with iron caps at either end. 24x18, cut 8.
func _ui_plaque() -> Image:
	var img = Image.create(24, 18, false, Image.FORMAT_RGBA8)
	img.fill(UI_C["w"])
	for x in 24:
		_ui_px(img, x, 2, "W")
		_ui_px(img, x, 3, "W")
		_ui_px(img, x, 14, "b")
	_ui_ring(img, 0, "k", "k")
	_ui_ring(img, 1, "H", "b")
	for y in range(2, 16):
		for x in [2, 3, 4, 5, 18, 19, 20, 21]:
			_ui_px(img, x, y, "I" if x in [2, 18] else "i")
		_ui_px(img, 6, y, "j")
		_ui_px(img, 22, y, "j")
	for y in [4, 13]:
		_ui_px(img, 4, y, "I")
		_ui_px(img, 4, y + 1, "j")
		_ui_px(img, 20, y, "I")
		_ui_px(img, 20, y + 1, "j")
	return img


# A little shield for the defence tab: iron rim, red field, a gold boss.
func _shield_icon() -> Image:
	var rows = [
		".jIIIIIj.",
		"jIffffFIj",
		"jIffffFij",
		"jIffyfFij",
		"jIffffFij",
		".jIfffFj.",
		".jIffFij.",
		"..jIFij..",
		"...jij...",
	]
	var img = Image.create(9, 9, false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in 9:
			var ch = rows[y][x]
			if ch == "f":
				img.set_pixel(x, y, PAL["f"])
			elif ch == "F":
				img.set_pixel(x, y, PAL["F"])
			else:
				_ui_px(img, x, y, ch)
	return img


# The bar across the top: the same dark planks, with a wooden ledge along its foot and iron
# brackets at its lower corners. 46x46, cut 15 at the sides and foot.
func _ui_topbar() -> Image:
	var img = _ui_panel()
	for y in range(0, 32):
		for x in 46:
			var r = (y + 1) % 8
			_ui_px(img, x, y, "q" if r == 7 else ("p" if (x * 7 + y * 3) % 11 == 0 and r > 0 else "P"))
	for x in 46:   # the ledge, lit along its top
		var col = ["q", "k", "H", "W", "W", "w", "b", "k"]
		for i in col.size():
			_ui_px(img, x, 38 + i, col[i])
	_ui_brackets(img, false)
	return img


# The King, who tells the player what to do next: his portrait in a round gold frame.
const KING_PNG = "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"


func _king_portrait() -> Image:
	var king = Image.new()
	king.load_png_from_buffer(Marshalls.base64_to_raw(KING_PNG))
	king.convert(Image.FORMAT_RGBA8)
	var d = 52                      # across the frame
	var R = d / 2.0
	var img = Image.create(d, d, false, Image.FORMAT_RGBA8)
	var c = Vector2(R, R)
	var sky_top = Color("6f8fb8")
	var sky_low = Color("b9c9d8")
	for y in d:
		for x in d:
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= R:
				img.set_pixel(x, y, sky_top.lerp(sky_low, float(y) / d))   # a pale sky behind him
	blit(img, king.get_region(Rect2i(0, 0, 46, 46)), 2, 7)         # head and shoulders
	_gold_ring(img, c, R)
	soft_outline(img)
	return img


# A plain gold ring with a rounded profile round a round portrait, lit from the top left:
# the outer edge and the top of the band catch the light on that side, the inner lip on the
# far side, with a dark line where it meets the sky. Clears everything outside it.
func _gold_ring(img: Image, c: Vector2, R: float) -> void:
	var ramp = [PAL["N"], Color("8f6428"), PAL["Y"], Color("d4a843"), PAL["y"], PAL["Z"], Color("fff2c4")]
	var light = Vector2(-1, -1).normalized()
	for y in img.get_height():
		for x in img.get_width():
			var v = Vector2(x + 0.5, y + 0.5) - c
			var r = v.length()
			if r > R:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var face = v.normalized().dot(light)   # 1 on the lit side, -1 on the far side
			var k = -1
			if r > R - 1.5:      # outer edge, curving away
				k = 4 if face > 0.3 else (3 if face > -0.4 else 2)
			elif r > R - 3.0:    # the crown of the ring
				k = 6 if face > 0.6 else (5 if face > 0.0 else (4 if face > -0.6 else 3))
			elif r > R - 4.6:    # falling towards the inside
				k = 4 if face > 0.3 else (3 if face > -0.4 else 2)
			elif r > R - 5.8:    # inner lip, lit on the far side
				k = 5 if face < -0.4 else (3 if face < 0.3 else 2)
			elif r > R - 6.6:    # a dark line against the sky
				k = 0
			if k >= 0:
				img.set_pixel(x, y, ramp[k])


# The travelling merchant, for his card at the market: head and shoulders in the same gold
# ring as the King, against a pale green evening sky, with the brim of his broad hat
# overlapping the ring. From a picture of him, scaled down to the game's pixels.
const TRADER_PNG = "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"


func _trader_portrait() -> Image:
	var man = Image.new()
	man.load_png_from_buffer(Marshalls.base64_to_raw(TRADER_PNG))
	man.convert(Image.FORMAT_RGBA8)
	var d = 52
	var R = d / 2.0
	var img = Image.create(d, d, false, Image.FORMAT_RGBA8)
	var c = Vector2(R, R)
	var sky_top = Color("7aa7a3")
	var sky_low = Color("d3e3cf")
	for y in d:
		for x in d:
			if Vector2(x + 0.5, y + 0.5).distance_to(c) <= R:
				img.set_pixel(x, y, sky_top.lerp(sky_low, float(y) / d))
	var at = Vector2i(6, 7)   # his face in the middle of the ring
	blit(img, man.get_region(Rect2i(0, 0, 46, d - at.y)), at.x, at.y)
	_gold_ring(img, c, R)
	blit(img, man.get_region(Rect2i(0, 0, 46, 13)), at.x, at.y)   # the hat, over the ring
	soft_outline(img)
	return img


func _ui_parts() -> void:
	_add("king", _king_portrait())
	_add("trader", _trader_portrait())
	_add("ui_topbar", _ui_topbar())
	_add("ui_panel", _ui_panel())
	_add("ui_card", _ui_card("H", "b", "F", "F"))
	_add("ui_card_hover", _ui_card("y", "Y", "W", "F"))
	_add("ui_card_down", _ui_card("b", "H", "w", "b"))
	_add("ui_tab", _ui_card("W", "b", "w", "w", false))
	_add("ui_tab_on", _ui_card("y", "Y", "W", "F", false))
	_add("ui_plaque", _ui_plaque())
	_add("shield_icon", _shield_icon())
	_add("ui_btn_hover", _ui_card("H", "b", "W", "F", false))


# Recolours the leaf greens in a sprite's bottom rows to the map's grass greens.
func _meadow_tufts(img: Image) -> void:
	var swap = {PAL["g"]: GRASS_DEEP, PAL["G"]: GRASS_DARK, PAL["l"]: GRASS_LIGHT, PAL["L"]: GRASS_LIGHT,
		_shade(PAL["G"]): _shade(GRASS_DARK), _shade(PAL["l"]): _shade(GRASS_LIGHT), _shade(PAL["g"]): _shade(GRASS_DEEP)}
	var h = img.get_height()
	for y in range(maxi(h - 5, 0), h):
		for x in img.get_width():
			var c = img.get_pixel(x, y)
			if swap.has(c):
				img.set_pixel(x, y, swap[c])


# ---------------------------------------------------------------- the highlands

# The highlands' own colours, for text grids alongside PAL (see _hl_grid).
const HL_PAL = {
	"Q": Color("d8c7c1"), "V": Color("b6a29d"), "X": Color("8c7b78"),   # granite: lit, mid, shade
	"+": Color("4f4549"), "-": Color("dca294"),   # granite's black and pink flecks
	"*": Color("f6f1e5"), "~": Color("dfd6c4"), "^": Color("b6ab96"),   # wool: lit, mid, shade
	"#": Color("3f3538"), "@": Color("6a5c5a"),   # a sheep's dark face and legs, and their lit side
	"<": Color("7d4f91"), ">": Color("a87bba"), "!": Color("56366b"),   # cloth, dyed purple
	"%": Color("a8741f"), "&": Color("ebe7dc"),   # deep gold, white quartz
}
# Mountain rock, blue-grey from the deepest shade to the lit crags, and its snow.
const PEAK_ROCK = [Color("464a5e"), Color("5b6176"), Color("767d92"), Color("959cb0"), Color("b6bccb")]
const PEAK_SNOW = [Color("8ea2c2"), Color("c3cfe3"), Color("e9eef6"), Color("fbfcfe")]
const HILL_STONE = {"S": Color("b9bdc8"), "s": Color("9196a5"), "d": Color("6c7183")}   # the hills' cool grey stone


# A text grid in the highlands' colours (HL_PAL) as well as the usual palette.
func _hl_grid(rows: Array) -> Image:
	var w: int = rows[0].length()
	var img = Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var ch = rows[y][x]
			if ch != ".":
				img.set_pixel(x, y, HL_PAL[ch] if HL_PAL.has(ch) else PAL[ch])
	return img


# Goods of the highlands, 10 wide like the others.
const GRANITE = [   # a squared block of granite, flecked black and pink
	"..........",
	"...QQQQQQ.",
	"..Q+QQ-QQX",
	"..VV-VV+VX",
	"..V+VVV-VX",
	"..VV-+VVVX",
	"..........",
]
const WOOL = [   # a fleece, rolled up in a curly bundle
	"..........",
	"...**.*...",
	"..*~**~*..",
	".*~*~**~^.",
	".~*~^*~^^.",
	".^~~^~~^^.",
	"..^^.^^^..",
	"..........",
]
const CLOTH = [   # purple cloth, folded in a pile, a gold border woven along its edge
	"..........",
	"...>>>>>>.",
	"..>>>>>>><",
	"..<<<<<<<!",
	".>>>>>>>!.",
	".<yyyyyy<.",
	".<<<<<<<!.",
	"..!!!!!!..",
	"..........",
]
const GOLDORE = [   # white quartz with gold in it
	"..........",
	"...&yS....",
	"..&sZ&yS..",
	"..ys&dyss.",
	"..dYdd%dd.",
	"..........",
]
const COINS = [   # a stack of gold coins, and one stood on its edge
	"..........",
	"......yyy.",
	"..yyy.yZyY",
	".yZZZyZyyY",
	".YyyyYyyyY",
	".%%%%%.YY.",
	".yyyyy....",
	".%%%%%....",
	"..........",
]

# A sheep, side on and facing right: a round, lumpy fleece, a dark face and stubby legs. Two steps
# of walking, and grazing with its head down.
const SHEEP = [   # a round fleece, the dark face held up in front, with an ear and a bright eye
	".**.**.....",
	"*~**~**.#..",
	"*~~*~~*~#@#",
	"*^~~*~~~@*#",
	".^^~^^~^.#.",
	"..#@..#@...",
	"..#@..#@...",
]
const SHEEP_STEP = [".#@..#@....", "...#@..#@.."]   # legs mid-stride
const SHEEP_GRAZE = [   # head down to the grass
	".**.**.....",
	"*~**~**....",
	"*~~*~~*~*..",
	"*^~~*~~~#@.",
	".^^~^^~^#*#",
	"..#@..#@.##",
	"..#@..#@...",
]


# A sheep out on the hills, soft-edged like the pigs in their pen. `step` swaps in the legs
# mid-stride.
func _sheep(rows: Array, step: Array) -> Image:
	var r = rows.duplicate()
	if not step.is_empty():
		r[r.size() - 2] = step[0]
		r[r.size() - 1] = step[1]
	var img = Image.create(r[0].length() + 2, r.size() + 2, false, Image.FORMAT_RGBA8)
	blit(img, _hl_grid(r), 1, 1)
	soft_outline(img)
	return img


# A granite boulder: rounded, pinkish grey and flecked with black and pink, with a joint
# running across it. A "tor" is a big rounded block sat on a flatter one.
func _granite_rock(w: int, h: int, seed_n: int, style: String) -> Image:
	var img = Image.create(w + 2, h + 3, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_n
	var base = h + 1
	var swap = {PAL["S"]: HL_PAL["Q"], PAL["s"]: HL_PAL["V"], PAL["d"]: HL_PAL["X"]}
	if style == "tor":
		_dome(img, rng, (w + 2) * 0.5, w * 1.0, h * 0.5, base, 0.03)
		_recolour(img, swap)
		var top = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		_dome(top, rng, (w + 2) * 0.45, w * 0.7, h * 0.62, base - int(h * 0.42), 0.05)
		_recolour(top, swap)
		soft_outline(top)
		blit(img, top, 0, 0)
	else:
		_dome(img, rng, (w + 2) * 0.48, w * 0.95, h, base, 0.05)
		_recolour(img, swap)
	_flecks(img, rng)
	if style != "tor" and h > 9:   # a joint across the face
		var y = base - h / 2
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0 and img.get_pixel(x, y - 1).a > 0.0 and rng.randf() < 0.85:
				img.set_pixel(x, y, _shade(HL_PAL["X"]))
				if img.get_pixel(x, y + 1).a > 0.0 and y + 1 < base:
					img.set_pixel(x, y + 1, HL_PAL["Q"].lerp(img.get_pixel(x, y + 1), 0.4))
	soft_outline(img)
	_grass_foot(img, base, rng)
	return img


func _recolour(img: Image, swap: Dictionary) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c = img.get_pixel(x, y)
			if swap.has(c):
				img.set_pixel(x, y, swap[c])


# A boulder of the hills' grey stone, seamed with white quartz that glitters with gold.
func _gold_rock(w: int, h: int, seed_n: int, style: String) -> Image:
	var img = Image.create(w + 2, h + 4, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_n
	var base = h + 2
	if style == "crag":
		_dome(img, rng, (w + 2) * 0.56, w * 0.8, h, base, 0.14)
		_dome(img, rng, (w + 2) * 0.34, w * 0.66, h * 0.6, base)
	else:
		_dome(img, rng, (w + 2) * (0.42 if w > 13 else 0.5), w * (0.82 if w > 13 else 1.0), h, base)
		if w > 13:
			_dome(img, rng, w * 0.78, w * 0.42, h * 0.55, base)
	for y in img.get_height():
		for x in img.get_width():
			var c = img.get_pixel(x, y)
			for k in ["S", "s", "d"]:
				if c == PAL[k]:
					img.set_pixel(x, y, HILL_STONE[k])
	# Quartz veins: pale streaks wandering across the face, with gold glinting in them.
	for v in (3 if w > 12 else 2):
		var x = rng.randi_range(2, w - 3)
		var y = rng.randi_range(base - h + 3, base - 3)
		var dir = 1 if rng.randf() < 0.5 else -1
		for t in rng.randi_range(5, 8):
			if x < 1 or x > w or y < 2:
				break
			if img.get_pixel(x, y).a > 0.0 and y < base - 1 and img.get_pixel(x, y - 1).a > 0.0:
				var gold = t % 3 == 1
				img.set_pixel(x, y, PAL["y"] if gold else HL_PAL["&"])
				if gold and img.get_pixel(x, y + 1).a > 0.0 and y + 1 < base - 1:
					img.set_pixel(x, y + 1, HL_PAL["%"])
				if gold and rng.randf() < 0.5 and img.get_pixel(x, y - 1) != HL_PAL["&"]:
					img.set_pixel(x, y - 1, PAL["Z"])
			x += dir
			if rng.randf() < 0.5:
				y += 1 if rng.randf() < 0.6 else -1
	soft_outline(img)
	_grass_foot(img, base, rng)
	return img


# Grass growing up over a stone's foot, so it sits in the ground rather than on it.
func _grass_foot(img: Image, base: int, rng: RandomNumberGenerator) -> void:
	var foot = []
	for x in img.get_width():
		if img.get_pixel(x, base).a > 0.0:
			foot.append(x)
	if foot.size() < 3:
		return
	var spots = [foot[1], foot[foot.size() / 2 + rng.randi_range(-2, 2)], foot[foot.size() - 2]]
	for x in spots:
		px(img, x - 1, base + 1, "g")
		px(img, x - 1, base, "G")
		px(img, x, base + 1, "G")
		px(img, x, base, "l")
		px(img, x, base - 1, "l")
		px(img, x + 1, base + 1, "g")
		px(img, x + 1, base, "G")


# A mountain: rugged peaks of blue-grey rock with snow on their tops and grass round their
# feet. It is a little heightfield seen from the front and above, like the rest of the map:
# its footprint (w by d art pixels, a whole number of tiles) lies flat on the ground and the
# rock rises from it. `peaks` are [x, z, height, radius] in art pixels; light falls from the
# left, and the foot has no edge, so it fades into the ground.
func _mountain(w: int, d: int, peaks: Array, seed_n: int) -> Image:
	var tallest = 0.0
	for pk in peaks:
		tallest = maxf(tallest, pk[2])
	var top = int(tallest) + 3
	var img = Image.create(w, top + d, false, Image.FORMAT_RGBA8)
	var ph = float(seed_n) * 1.7
	# Each peak gets lower shoulders on its flanks, so it is a massif and not a cone.
	var rng = RandomNumberGenerator.new()
	rng.seed = seed_n
	var all = peaks.duplicate()
	for pk in peaks:
		for side in [-1, 1]:
			all.append([pk[0] + side * pk[3] * rng.randf_range(0.35, 0.55), pk[1] + rng.randf_range(-2.0, 3.0),
				pk[2] * rng.randf_range(0.45, 0.62), pk[3] * rng.randf_range(0.5, 0.62)])
	var height = func(x: float, z: float) -> float:
		var hh = 0.0
		for pk in all:
			var dx = (x - pk[0]) / pk[3]
			var dz = (z - pk[1]) / (pk[3] * 0.6)
			var t = sqrt(dx * dx + dz * dz)
			if t < 1.0:
				var ang = atan2(dz, dx)
				# Ridges running down from the summit, and gullies between them.
				var ridge = 0.84 + 0.16 * absf(sin(ang * 2.5 + ph + pk[0]))
				hh = maxf(hh, pk[2] * pow(1.0 - t, 1.45) * ridge)
		if hh <= 0.0:
			return 0.0
		var n = _smooth_noise(x / 5.0 + ph, z / 4.0) * 0.6 + _smooth_noise(x / 2.3, z / 2.1 + ph) * 0.4
		var crag = (_smooth_noise(x / 1.4 + ph, z / 1.3) - 0.5) * 2.4   # small crags along the ridges
		return hh * (0.8 + 0.34 * (1.0 - absf(n * 2.0 - 1.0))) + crag * clampf(hh / 8.0, 0.0, 1.0)
	var light = Vector3(-0.75, 0.35, 0.62).normalized()
	var grass = [GRASS_DEEP, GRASS_DARK, GRASS, GRASS_LIGHT]
	for x in w:
		var ybuf = img.get_height()
		var z = float(d) - 0.25
		while z >= 0.0:   # front to back, each column only drawn above what is in front
			var hh: float = height.call(x + 0.5, z)
			var foot = 2.5 + 2.5 * _smooth_noise(x / 2.5 + ph, z / 2.5)
			if hh > foot:
				var sy = int(round(top + z - hh))
				if ybuf == img.get_height():
					ybuf = int(round(top + z - foot)) + 1   # the foot: below it is open ground
				if sy < ybuf:
					var gx: float = height.call(x + 1.5, z) - height.call(x - 0.5, z)
					var gz: float = height.call(x + 0.5, z + 1.0) - height.call(x + 0.5, z - 1.0)
					var nrm = Vector3(-gx / 2.0, -gz / 2.0, 1.0).normalized()
					var lit = nrm.dot(light)
					var snow_at = tallest * 0.6 + 5.0 * (_smooth_noise(x / 3.0, z / 3.0 + ph) - 0.5)
					var c: Color
					if hh > snow_at and nrm.z > 0.3:
						c = PEAK_SNOW[clampi(int((lit + 0.1) * 4.2), 0, 3)]
					elif hh < foot + 2.0:
						c = grass[clampi(int((lit + 0.2) * 3.5), 0, 3)]
					else:
						c = PEAK_ROCK[clampi(int((lit + 0.25) * 4.4), 0, 4)]
					for yy in range(maxi(sy, 0), ybuf):
						img.set_pixel(x, yy, c)
					ybuf = sy
			z -= 0.25
	soft_outline(img)
	# No edge round the grassy foot: it goes straight into the ground.
	var edge = grass.map(func(c): return _shade(c))
	for y in img.get_height():
		for x in w:
			var c = img.get_pixel(x, y)
			if edge.any(func(e): return absf(e.r - c.r) + absf(e.g - c.g) + absf(e.b - c.b) < 0.02):
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return img


# The granite pit: a crag of rounded pink granite with its front cut away in clean steps,
# a timber cutter's shed with a stone-slab roof beside it, a block on the bench inside, and
# dressed blocks stacked ready at the front.
const GRANITE_SHED = [
	"......d......",
	".....dSd.....",
	"....dSSsd....",
	"...dSSSssd...",
	"..dSSSSsssd..",
	".dSSSSSssssd.",
	"ddddddddddddd",
	".WTTTTTTTTTw.",
	".WTTTTTTTTTw.",
	".WTTQQQQQTTw.",
	".WTTVV-VXTTw.",
	".WTpPPPPPpTw.",
	".WTP.....PTw.",
	".WaaaaaaaaaW.",
]


func _granitequarry() -> Image:
	var img = Image.create(34, 22, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 41
	var swap = {PAL["S"]: HL_PAL["Q"], PAL["s"]: HL_PAL["V"], PAL["d"]: HL_PAL["X"]}
	# The crag: a tall rounded hump of pink granite with a shoulder either side.
	var crag = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	for b in [[21.0, 23.0, 18.0, 19], [11.0, 10.0, 9.0, 19], [30.5, 7.0, 9.0, 19]]:
		var rock = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		_dome(rock, rng, b[0], b[1], b[2], b[3], 0.04)
		blit(crag, rock, 0, 0)
	_recolour(crag, swap)
	_flecks(crag, rng)
	# Benches cut down its face, each wider than the one above: a sawn face scored with
	# drill lines, its inner left wall in shadow, a lit ledge at its foot.
	var deep = _shade(HL_PAL["X"])
	for st in [[18, 25, 4, 8], [16, 27, 9, 13], [14, 29, 14, 19]]:
		var x0: int = st[0]
		var x1: int = st[1]
		for y in range(st[2], st[3] + 1):
			for x in range(x0, x1 + 1):
				if crag.get_pixel(x, y).a == 0.0:
					continue
				var c = HL_PAL["V"].lerp(HL_PAL["X"], 0.35)
				if y == st[2]:
					c = deep if st[2] == 4 else HL_PAL["Q"]   # lip shadow, or the ledge
				elif y == st[2] + 1 and st[2] != 4:
					c = HL_PAL["X"]                        # shadow under the ledge
				elif x <= x0 + 1:
					c = HL_PAL["X"] if x == x0 + 1 else deep
				elif x == x1:
					c = HL_PAL["Q"]
				elif (x - x0) % 3 == 0 and st[2] == 4:
					c = HL_PAL["X"]                        # drill lines
				crag.set_pixel(x, y, c)
	soft_outline(crag)
	blit(img, crag, 0, 0)
	# The cutter's shed.
	var shed = _hl_grid(GRANITE_SHED)
	soft_outline(shed)
	blit(img, shed, 0, 6)
	# Dressed blocks on a timber sledge in front of the cut, ready to haul away.
	var load = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
	fill(load, 22, 19, 32, 19, "P")
	fill(load, 22, 20, 32, 20, "p")
	for q in [[22, 16], [27, 16], [25, 13]]:
		blit(load, _hl_grid(["QQQQQ", "QVV-X", "V+VVX"]), q[0], q[1])
	soft_outline(load)
	blit(img, load, 0, 0)
	for t in [[14, false], [19, true], [34, false]]:
		var x = t[0]
		px(img, x - 1, 20, "G")
		px(img, x, 20, "l")
		px(img, x, 19, "l")
		px(img, x + 1, 20, "G")
		if t[1]:
			px(img, x + 1, 19, "l")
			px(img, x - 1, 19, "G")
	return img


# Flecks of black mica and pink feldspar over granite (all of it, or within `area`).
func _flecks(img: Image, rng: RandomNumberGenerator, area := Rect2i()) -> void:
	var r = area if area.has_area() else Rect2i(0, 0, img.get_width(), img.get_height())
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var c = img.get_pixel(x, y)
			if not c in [HL_PAL["Q"], HL_PAL["V"], HL_PAL["X"]] or y == 0 or img.get_pixel(x, y - 1).a == 0.0:
				continue
			var k = rng.randf()
			if k < 0.07:
				img.set_pixel(x, y, HL_PAL["+"].lerp(c, 0.3))
			elif k < 0.13:
				img.set_pixel(x, y, HL_PAL["-"].lerp(c, 0.35 if c != HL_PAL["X"] else 0.6))


# A gold mine: a heap of the hills' grey stone seamed with quartz and gold, a dressed stone
# arch over the way in, a lantern, and a cart of glittering ore on the rails.
func _goldmine() -> Image:
	var img = Image.create(33, 22, false, Image.FORMAT_RGBA8)
	var rng = RandomNumberGenerator.new()
	rng.seed = 47
	var crack = HILL_STONE["d"].lerp(PAL["x"], 0.3)
	_dome(img, rng, 16.5, 25.0, 16.0, 20, 0.05)
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				img.set_pixel(x, y, crack)
	for b in [[16.5, 12.0, 6.0, 9], [9.0, 9.0, 7.0, 14], [24.0, 9.0, 7.0, 14],
			[6.0, 8.0, 6.0, 20], [27.0, 8.0, 6.0, 20]]:
		var rock = Image.create(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8)
		_dome(rock, rng, b[0], b[1] - 1.0, b[2] - 1.0, b[3] - 1, 0.07)
		for y in rock.get_height():
			for x in rock.get_width():
				var c = rock.get_pixel(x, y)
				for k in ["S", "s", "d"]:
					if c == PAL[k]:
						rock.set_pixel(x, y, HILL_STONE["s"] if k == "d" and y < 17 else HILL_STONE[k])
		for v in 2:   # a quartz seam with gold in it
			var x = int(b[0]) + rng.randi_range(-int(b[1] / 3), int(b[1] / 3))
			var y = b[3] - 1 - rng.randi_range(2, int(b[2]) - 2)
			var dir = 1 if rng.randf() < 0.5 else -1
			for t in rng.randi_range(3, 5):
				if x >= 0 and x < 33 and y > 0 and rock.get_pixel(x, y).a > 0.0 and rock.get_pixel(x, y - 1).a > 0.0:
					rock.set_pixel(x, y, PAL["y"] if t % 2 == 1 else HL_PAL["&"])
				x += dir
				if rng.randf() < 0.5:
					y += 1 if rng.randf() < 0.6 else -1
		for y in rock.get_height():   # each boulder parted from the ones behind
			for x in rock.get_width():
				if rock.get_pixel(x, y).a == 0.0 and img.get_pixel(x, y).a > 0.0:
					for dd in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						var q = Vector2i(x, y) + dd
						if q.x >= 0 and q.y >= 0 and q.x < 33 and q.y < 22 and rock.get_pixel(q.x, q.y).a > 0.0:
							rock.set_pixel(x, y, crack)
							break
		blit(img, rock, 0, 0)
	# The way in, dark, under a round arch of dressed stone with a keystone.
	for y in range(10, 21):
		var c = _shade(PAL["x"]) if y < 13 else PAL["x"].lerp(_shade(PAL["x"]), float(20 - y) / 8.0)
		for x in range(13, 21):
			if y == 10 and (x == 13 or x == 20):
				continue
			img.set_pixel(x, y, c)
	var arch = [[12, 20], [12, 19], [12, 18], [12, 17], [12, 16], [12, 15], [12, 14], [12, 13], [12, 12],
		[13, 11], [13, 10], [14, 9], [15, 9], [16, 8], [17, 8], [18, 9], [19, 9], [20, 10], [20, 11],
		[21, 12], [21, 13], [21, 14], [21, 15], [21, 16], [21, 17], [21, 18], [21, 19], [21, 20]]
	for i in arch.size():
		var q = arch[i]
		var c = Color("d8d3c8") if q[0] < 17 else Color("b3ad9f")
		if i % 3 == 2:
			c = c.lerp(_shade(c), 0.5)   # the joints between the stones
		img.set_pixel(q[0], q[1], c)
	img.set_pixel(16, 7, Color("ece7dc")); img.set_pixel(17, 7, Color("d8d3c8"))   # keystone
	# Rails, and a cart heaped with gold-flecked ore.
	for y in [17, 19]:
		fill(img, 14, y, 19, y, "w")
	for y in range(16, 20):
		px(img, 14, y, "M")
		px(img, 19, y, "M")
	fill(img, 14, 14, 19, 16, "W")
	fill(img, 14, 16, 19, 16, "w")
	px(img, 14, 14, "p")
	for x in [15, 18]:
		px(img, x, 17, "H")
	for q in [[15, 13, "&"], [16, 13, "s"], [17, 13, "y"], [18, 13, "s"], [16, 12, "y"], [17, 12, "&"], [16, 11, "Z"]]:
		if q[2] == "&":
			img.set_pixel(q[0], q[1], HL_PAL["&"])
		else:
			px(img, q[0], q[1], q[2])
	px(img, 22, 12, "M")   # a lantern by the arch
	px(img, 22, 13, "o")
	px(img, 22, 14, "y")
	soft_outline(img)
	for t in [[4, true], [9, false], [25, false], [29, true]]:
		var x = t[0]
		px(img, x - 1, 21, "G")
		px(img, x, 21, "l")
		px(img, x, 20, "l")
		px(img, x + 1, 21, "G")
		if t[1]:
			px(img, x + 1, 20, "l")
			px(img, x - 1, 20, "G")
	return img


# Dressed stone in neat courses, each course offset by half a block, the odd block a little
# lighter or darker.
func _ashlar(img: Image, x0: int, y0: int, x1: int, y1: int, base: Color) -> void:
	for y in range(y0, y1 + 1):
		var course = (y - y0) / 3
		for x in range(x0, x1 + 1):
			var bx = (x - x0 + (course % 2) * 3) / 6
			var c = base
			var hv = _hash(bx * 5 + 1, course * 7 + 3) % 5
			if hv == 0:
				c = c.lerp(Color.WHITE, 0.15)
			elif hv == 1:
				c = c.lerp(_shade(c), 0.25)
			if (y - y0) % 3 == 2 or (x - x0 + (course % 2) * 3) % 6 == 5:
				c = c.lerp(_shade(base), 0.5)
			img.set_pixel(x, y, c)


# The mint: a strong house of dressed stone under a blue slate roof, an iron-bound door, a
# barred window glowing from the melting pot inside, a tall chimney, and a gold coin hung
# out on a bracket for a sign. A chest of coins waits by the door.
# The Guild Hall, the guild's crowning work: a long hall of dressed pink granite under a red
# roof, with a tall entrance tower in the middle crowned by a spire and a gold finial, the
# guild's gold crest above the great door, and purple banners hung either side.
func _guildhall() -> Image:
	var W = 46
	var img = Image.create(W, 43, false, Image.FORMAT_RGBA8)
	var Q = HL_PAL["Q"]
	var V = HL_PAL["V"]
	var X = HL_PAL["X"]
	var deep = _shade(X)
	var rect = func(x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				img.set_pixel(x, y, c)
	# Ashlar: rows of blocks three pixels high, the joints staggered, lit left to shaded right.
	var ashlar = func(x0: int, y0: int, x1: int, y1: int, shade_from: int) -> void:
		for y in range(y0, y1 + 1):
			var row = (y - y0) / 3
			for x in range(x0, x1 + 1):
				var c = Q if (x * 7 + row * 5) % 11 < 6 else V
				if (y - y0) % 3 == 2 or (x + row * 3) % 6 == 0:
					c = V.lerp(X, 0.5)
				if x >= shade_from:
					c = _shade(c).lerp(c, 0.45)
				img.set_pixel(x, y, c)
	ashlar.call(3, 21, 42, 38, 36)
	# The plinth, a course of darker granite along the ground.
	for x in range(2, 44):
		img.set_pixel(x, 39, V if x % 4 else V.lerp(X, 0.5))
		img.set_pixel(x, 40, X.lerp(V, 0.4))
	# The long red roof over both wings, row on row of tiles, gold trim along the eaves.
	for y in range(12, 21):
		var x0 = 9 - (y - 12)
		var x1 = W - 1 - x0
		for x in range(x0, x1 + 1):
			var ch = "r"
			if y == 12:
				ch = "R"
			elif y % 2 == 0:
				ch = "q" if (x + y) % 4 == 0 else "r"
			elif (x * 3 + y) % 7 == 0:
				ch = "R"
			var c = PAL[ch]
			if x <= x0 + 1:
				c = c.lerp(PAL["R"], 0.5)
			elif x >= x1 - 1:
				c = _shade(c).lerp(c, 0.5)
			img.set_pixel(x, y, c)
	for x in range(1, W - 1):
		img.set_pixel(x, 20, PAL["y"] if x % 2 == 0 else HL_PAL["%"])
	for x in range(3, 43):   # the eave shades the top of the wall
		img.set_pixel(x, 21, _shade(img.get_pixel(x, 21)))
	# Tall arched windows along both wings, lit within.
	for wx in [6, 36]:
		rect.call(wx, 24, wx + 3, 33, deep)
		rect.call(wx + 1, 23, wx + 2, 23, deep)
		fill(img, wx + 1, 25, wx + 2, 32, "o")
		px(img, wx + 1, 24, "o")
		px(img, wx + 2, 24, "o")
		fill(img, wx + 1, 28, wx + 2, 28, "N")   # the transom
		px(img, wx + 1, 25, "Z")
		fill(img, wx, 34, wx + 3, 34, "S")     # the sill
	# The entrance tower, standing proud of the hall.
	ashlar.call(16, 9, 29, 38, 27)
	for y in range(9, 39):   # its corners, quoins of the lighter stone
		img.set_pixel(16, y, Q if (y / 2) % 2 == 0 else V)
		img.set_pixel(29, y, _shade(V) if (y / 2) % 2 == 0 else _shade(Q).lerp(Q, 0.4))
	# Its spire, red tiles to a point, and a gold finial on top.
	for y in range(1, 9):
		var half = (y * 8) / 8 + 0
		var cx = 22.5
		for x in range(int(cx - half - 0.5), int(cx + half + 0.5) + 1):
			if x < 15 or x > 30:
				continue
			var ch = "r" if (x + y) % 3 else "q"
			var c = PAL[ch]
			if x < 22:
				c = c.lerp(PAL["R"], 0.45)
			else:
				c = _shade(c).lerp(c, 0.55)
			img.set_pixel(x, y + 1, c)
	for x in range(15, 31):
		img.set_pixel(x, 9, PAL["y"] if x % 2 == 0 else HL_PAL["%"])
	px(img, 22, 0, "y")
	px(img, 23, 0, "y")
	px(img, 22, 1, "y")
	px(img, 23, 1, "Y")
	# The guild's crest: a gold coin ringed in deep gold, high on the tower.
	for y in range(11, 19):
		for x in range(18, 28):
			var d = Vector2(x - 22.5, y - 14.5).length()
			if d <= 4.2:
				var c = HL_PAL["%"] if d > 3.1 else (PAL["y"] if x < 23 else PAL["Y"])
				img.set_pixel(x, y, c)
	px(img, 21, 13, "o")
	px(img, 20, 14, "o")
	fill(img, 22, 13, 23, 16, "N")   # the guild's cross struck into it
	fill(img, 21, 14, 24, 15, "N")
	# The great door: arched, in dark oak with iron bands, up two granite steps.
	rect.call(18, 27, 27, 38, deep)
	rect.call(19, 25, 26, 26, deep)
	rect.call(20, 24, 25, 24, deep)
	fill(img, 19, 27, 26, 38, "w")
	fill(img, 20, 26, 25, 26, "w")
	for x in [21, 24]:
		fill(img, x, 26, x, 38, "b")
	for y in [29, 34]:
		fill(img, 19, y, 26, y, "M")
	px(img, 22, 32, "y")
	px(img, 23, 32, "y")
	fill(img, 17, 39, 28, 39, "S")
	fill(img, 16, 40, 29, 40, "S")
	# Purple banners on gold rods either side of the tower, each with a gold coin and a
	# pointed tail.
	for bx in [11, 30]:
		fill(img, bx - 1, 22, bx + 5, 22, "y")
		for y in range(23, 33):
			for x in range(bx, bx + 5):
				var ch = "<"
				if x == bx:
					ch = ">"
				elif x == bx + 4:
					ch = "!"
				var tail = y - 30
				if tail > 0 and (x - bx < tail or bx + 4 - x < tail):
					continue
				img.set_pixel(x, y, HL_PAL[ch])
		fill(img, bx + 1, 26, bx + 3, 28, "y")
		px(img, bx + 3, 28, "Y")
		px(img, bx + 2, 27, "Y")
	soft_outline(img)
	# Grass along its foot instead of a dark edge, with tufts growing up over the plinth, so
	# it sits in the meadow like the other buildings.
	for x in W:
		if img.get_pixel(x, 41).a > 0.0:
			px(img, x, 41, "G" if (x * 5) % 7 < 4 else "g")
	_tufts(img, 41, [[2, true], [7, false], [12, true], [15, false], [31, false], [34, true], [39, false], [43, true]])
	return img


func _mint() -> Image:
	var img = Image.create(36, 32, false, Image.FORMAT_RGBA8)
	var stone = Color("c9c1b2")
	_ashlar(img, 3, 15, 28, 29, stone)
	for y in range(15, 30):
		img.set_pixel(3, y, img.get_pixel(3, y).lerp(Color.WHITE, 0.25))
		for x in [27, 28]:
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(_shade(img.get_pixel(x, y)), 0.35))
	for x in range(3, 29):   # a plinth of bigger, darker stones
		img.set_pixel(x, 29, stone.lerp(_shade(stone), 0.45 if x % 5 else 0.7))
	for x in range(3, 29):   # shadow under the eaves
		img.set_pixel(x, 15, _shade(img.get_pixel(x, 15)))
	# The door: heavy planks in a round-headed opening, with iron straps and studs.
	for y in range(20, 29):
		for x in range(7, 13):
			img.set_pixel(x, y, PAL["W"] if x % 2 else PAL["w"])
	fill(img, 8, 19, 11, 19, "w")
	for y in [22, 26]:
		fill(img, 7, y, 12, y, "M")
	px(img, 7, 22, "m"); px(img, 7, 26, "m")
	px(img, 11, 24, "y")   # the ring handle
	for q in [[6, 20], [6, 21], [6, 22], [7, 19], [8, 18], [9, 18], [10, 18], [11, 18], [12, 19], [13, 20], [13, 21], [13, 22]]:
		img.set_pixel(q[0], q[1], stone.lerp(Color.WHITE, 0.3) if q[0] < 10 else stone.lerp(_shade(stone), 0.3))
	for y in range(23, 29):
		img.set_pixel(6, y, stone.lerp(Color.WHITE, 0.3))
		img.set_pixel(13, y, stone.lerp(_shade(stone), 0.3))
	# A barred window, glowing from the melting pot inside.
	for y in range(19, 25):
		for x in range(17, 24):
			var dd = Vector2(x - 20, (y - 24) * 1.2).length()
			img.set_pixel(x, y, PAL["x"].lerp(PAL["K"], clampf(1.0 - dd / 6.0, 0.0, 1.0)))
	px(img, 19, 23, "o"); px(img, 20, 23, "y"); px(img, 21, 23, "o"); px(img, 20, 22, "K")
	for x in [18, 20, 22]:
		fill(img, x, 19, x, 24, "M")
	fill(img, 17, 19, 23, 19, "M")
	fill(img, 16, 25, 24, 25, "S")   # the sill
	fill(img, 16, 18, 24, 18, "d")   # the lintel
	# The coin sign on an iron bracket.
	fill(img, 27, 17, 32, 17, "M")
	px(img, 27, 16, "M")
	px(img, 30, 18, "M")
	blit(img, _hl_grid([".yyy.", "yZZyY", "yZyyY", "yyyYY", ".YYY."]), 28, 19)
	# A blue slate roof, hipped, overhanging the walls.
	for y in range(6, 16):
		var x0 = 9 - (y - 6) * 8 / 9
		var x1 = 22 + (y - 6) * 8 / 9
		for x in range(x0, x1 + 1):
			var ch = "u"
			if y == 6:
				ch = "U"
			elif y == 15:
				ch = "v"
			elif y % 2 == 0:
				ch = ["u", "U", "u", "v"][(x + y * 2) % 4]
			var c = PAL[ch]
			if x <= x0 + 1:
				c = c.lerp(PAL["U"], 0.5)
			elif x >= x1 - 1:
				c = _shade(c).lerp(c, 0.5)
			img.set_pixel(x, y, c)
	# The chimney from the melting pot, tall, with smoke.
	_ashlar(img, 21, 1, 24, 10, stone)
	fill(img, 20, 1, 25, 1, "S")
	for y in range(2, 11):
		img.set_pixel(24, y, img.get_pixel(24, y).lerp(_shade(img.get_pixel(24, y)), 0.4))
	# A chest of coins by the door, lid up.
	fill(img, 15, 26, 20, 29, "w")
	fill(img, 15, 26, 20, 26, "W")
	fill(img, 15, 28, 20, 28, "M")
	px(img, 17, 27, "y")
	fill(img, 15, 24, 20, 24, "W")   # the lid, open behind
	fill(img, 16, 25, 19, 25, "y")
	px(img, 17, 25, "Z"); px(img, 19, 25, "Y")
	soft_outline(img)
	var out = Image.create(36, 35, false, Image.FORMAT_RGBA8)
	blit(out, img, 0, 3)
	img = out
	for q in [[22, 3, "S"], [23, 3, "m"], [24, 1, "S"], [25, 1, "m"], [26, 0, "m"], [25, 0, "S"]]:
		px(img, q[0], q[1], q[2])
	for t in [[3, true], [15, false], [26, true], [33, false]]:
		var x = t[0]
		px(img, x - 1, 33, "G")
		px(img, x, 33, "l")
		px(img, x, 32, "l")
		if x + 1 < 36:
			px(img, x + 1, 33, "G")
		if t[1]:
			px(img, x + 1, 32, "l")
			px(img, x - 1, 32, "G")
	return img


# The sheep farm: a shepherd's hut of rough stone under a thatched roof, and beside it a
# fold of woven hurdles on the grass with a hay rack, a ewe lying down and her lamb, and
# fleeces piled by the gate. The flock grazes out on the hills.
func _sheepfarm() -> Image:
	var img = Image.create(40, 31, false, Image.FORMAT_RGBA8)
	# The fold's grass, in the meadow's own greens.
	for y in range(14, 30):
		for x in range(17, 39):
			var h = _hash(x * 3 + 1, y * 5 + 2) % 11
			var c = GRASS
			if h < 2:
				c = GRASS_DARK
			elif h == 2:
				c = GRASS_LIGHT
			img.set_pixel(x, y, c)
	for q in [[22, 25], [30, 27], [35, 22], [27, 20]]:   # tufts
		img.set_pixel(q[0], q[1], GRASS_DEEP)
		img.set_pixel(q[0] - 1, q[1] - 1, GRASS_DEEP)
		img.set_pixel(q[0] + 1, q[1] - 1, GRASS_DEEP)
		img.set_pixel(q[0], q[1] - 2, GRASS_LIGHT)
	# Back hurdles: stakes with hazel woven between them.
	for x in range(17, 39):
		for y in range(11, 16):
			var c = PAL["W"] if (x + y) % 2 == 0 else PAL["b"]
			if y == 11:
				c = PAL["P"] if x % 2 else PAL["W"]
			img.set_pixel(x, y, c)
	for x in [17, 24, 31, 38]:
		fill(img, x, 10, x, 16, "w")
		px(img, x, 10, "W")
	for y in range(14, 29):   # the far side
		px(img, 38, y, "W" if y % 2 else "b")
	# A hay rack against the back hurdles.
	fill(img, 19, 13, 23, 16, "w")
	for x in [19, 21, 23]:
		fill(img, x, 13, x, 16, "W")
	fill(img, 19, 12, 23, 12, "z")
	px(img, 20, 11, "Z"); px(img, 22, 11, "z")
	# A ewe lying down, and her lamb standing by her.
	blit(img, _hl_grid(["..*.**...", ".******.#", "*~**~*~@#", "~~^~~^^##", ".^^^^^^.."]), 27, 18)
	blit(img, _hl_grid([".**.#", "*~*@#", "^~^#.", ".#.#."]), 33, 22)
	# Fleeces piled by the gate.
	blit(img, _hl_grid(["..**..", ".*~*~.", "*~^~*^", "^^^^^^"]), 18, 23)
	# The hut: rough stone, lit on the left, shaded at the fold end.
	_stones(img, 3, 16, 16, 29, 0.0)
	for y in range(16, 30):
		img.set_pixel(3, y, img.get_pixel(3, y).lerp(PAL["S"], 0.4))
		for x in [15, 16]:
			img.set_pixel(x, y, img.get_pixel(x, y).lerp(_shade(img.get_pixel(x, y)), 0.35))
	for x in range(3, 17):
		img.set_pixel(x, 16, _shade(img.get_pixel(x, 16)))
	# A plank door and a small window.
	fill(img, 6, 21, 10, 28, "w")
	for x in [7, 9]:
		fill(img, x, 21, x, 28, "W")
	fill(img, 5, 20, 11, 20, "b")
	px(img, 9, 25, "M")
	fill(img, 12, 21, 14, 23, "x")
	px(img, 13, 22, "o")
	fill(img, 12, 24, 14, 24, "S")
	# A crook leaning by the door.
	fill(img, 4, 19, 4, 28, "W")
	px(img, 5, 18, "W"); px(img, 6, 18, "W"); px(img, 6, 19, "W")
	# Thatched roof, steep and overhanging.
	for y in range(5, 17):
		var x0 = 9 - (y - 5) * 7 / 11
		var x1 = 10 + (y - 5) * 7 / 11
		for x in range(x0, x1 + 1):
			var ch = "z"
			if y == 16:
				ch = "Y"
			elif (x * 3 + y) % 5 == 0:
				ch = "Y"
			elif (x + y * 2) % 4 == 1:
				ch = "Z"
			var c = PAL[ch]
			if x <= x0:
				c = c.lerp(PAL["Z"], 0.5)
			elif x >= x1 - 1:
				c = _shade(c).lerp(c, 0.45)
			img.set_pixel(x, y, c)
	for x in range(8, 12):   # the ridge, bound with cord
		px(img, x, 4, "N" if x % 2 else "Y")
	soft_outline(img, [Rect2i(17, 8, 22, 2)])
	# Front hurdles over the fold, low enough to see the sheep over.
	for x in range(17, 39):
		for y in range(26, 29):
			img.set_pixel(x, y, PAL["W"] if (x + y) % 2 == 0 else PAL["b"])
		img.set_pixel(x, 26, PAL["P"] if x % 2 else PAL["W"])
	for x in [17, 24, 31, 38]:
		fill(img, x, 25, x, 29, "w")
		px(img, x, 25, "W")
	for x in range(17, 39):
		img.set_pixel(x, 29, _shade(PAL["w"]))
	for t in [[21, false], [28, true], [35, false]]:   # grass at the foot of the hurdles
		var x = t[0]
		px(img, x - 1, 29, "G")
		px(img, x, 29, "l")
		px(img, x + 1, 29, "G")
		if t[1]:
			px(img, x, 28, "l")
	return img


# The weaver's: a plastered, timber-framed cottage under a teal tiled roof, its wide front
# open on a loom with purple cloth half woven, skeins of yarn hung up to dry under the eaves,
# and bolts of cloth on a bench outside.
func _weaver() -> Image:
	var img = Image.create(34, 28, false, Image.FORMAT_RGBA8)
	fill(img, 3, 13, 25, 26, "i")
	fill(img, 19, 13, 25, 26, "I")
	for x in [3, 18, 25]:
		fill(img, x, 13, x, 26, "w")
	fill(img, 3, 13, 25, 13, "w")
	for x in range(3, 26):   # stone footing
		px(img, x, 26, ["s", "S", "s", "d"][x % 4])
	px(img, 4, 18, "w"); px(img, 5, 17, "w"); px(img, 6, 16, "w")   # a brace
	# The open front, the loom inside: its frame, the warp threads, the cloth on the beam.
	for y in range(16, 25):
		for x in range(6, 17):
			img.set_pixel(x, y, _shade(PAL["T"]) if y < 18 else PAL["T"])
	fill(img, 7, 17, 15, 17, "W")   # the top beam
	for x in range(8, 15):
		for y in range(18, 21):
			img.set_pixel(x, y, HL_PAL["~"] if x % 2 == 0 else HL_PAL["^"])   # warp
	for y in range(21, 24):
		for x in range(8, 15):
			img.set_pixel(x, y, HL_PAL["<"] if (x + y) % 3 else HL_PAL[">"])   # the cloth so far
	fill(img, 7, 24, 15, 24, "W")   # the breast beam
	fill(img, 7, 17, 7, 24, "W")
	fill(img, 15, 17, 15, 24, "w")
	fill(img, 9, 20, 13, 20, "P")   # the shuttle's line
	px(img, 11, 20, "p")
	fill(img, 5, 15, 17, 15, "b")   # lintel
	# The door.
	fill(img, 20, 17, 23, 25, "w")
	for x in [21, 23]:
		fill(img, x, 17, x, 25, "W")
	fill(img, 20, 16, 23, 16, "b")
	px(img, 22, 21, "y")
	# Teal tiled roof.
	for y in range(3, 13):
		var x0 = 8 - (y - 3) * 7 / 9
		var x1 = 20 + (y - 3) * 7 / 9
		for x in range(x0, x1 + 1):
			var ch = "e"
			if y == 3:
				ch = "E"
			elif y == 12:
				ch = "t"
			elif y % 2 == 1:
				ch = "t" if (x + y) % 3 == 0 else "e"
			elif (x + y) % 4 == 1:
				ch = "E"
			var c = PAL[ch]
			if x <= x0:
				c = c.lerp(PAL["E"], 0.5)
			elif x >= x1 - 1:
				c = _shade(c).lerp(c, 0.5)
			img.set_pixel(x, y, c)
	# Skeins of yarn on a pole out from the gable end: cream, purple, cream.
	fill(img, 26, 13, 31, 13, "w")
	for q in [[27, "~"], [29, "<"], [31, "*"]]:
		var c1 = HL_PAL[q[1]]
		for y in range(14, 18):
			img.set_pixel(q[0], y, c1 if y % 2 else _shade(c1).lerp(c1, 0.5))
		img.set_pixel(q[0], 18, _shade(c1))
	# A bench with bolts of cloth on it.
	fill(img, 26, 22, 32, 22, "p")
	fill(img, 26, 23, 32, 23, "W")
	fill(img, 27, 24, 27, 26, "w")
	fill(img, 31, 24, 31, 26, "w")
	blit(img, _hl_grid([".>>>>.", "><<<<!", "<!<<!!"]), 26, 19)
	blit(img, _hl_grid(["~~~~", "^^^^"]), 28, 17)
	soft_outline(img, [Rect2i(26, 14, 6, 5)])
	for t in [[3, true], [18, false], [29, true]]:
		var x = t[0]
		px(img, x - 1, 27, "G")
		px(img, x, 27, "l")
		px(img, x + 1, 27, "G")
		if t[1]:
			px(img, x, 26, "l")
	return img


# ---------------------------------------------------------------- the river

# The river's own colours, for text grids alongside PAL (see _rv_grid).
const RV_PAL = {
	"(": Color("c4876a"), ")": Color("a5674a"), "[": Color("84503a"), "]": Color("5e3424"),   # clay: lit, mid, shade, dark
	"{": Color("d6785a"), "}": Color("b4553d"), "=": Color("7e3527"), ":": Color("dccbb0"),   # brick: lit, mid, dark, mortar
	"$": Color("efe1b6"), "_": Color("dcc792"), "`": Color("bba46f"), "'": Color("94794b"),   # sand: lit, mid, shade, dark
	"|": Color("6f7783"), ";": Color("a9dbe8"), "?": Color("f2fbfd"), ",": Color("79b5c9"),   # glass: lead, pane, glint, shade
}


func _rv_grid(rows: Array) -> Image:
	var w: int = rows[0].length()
	var img = Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		for x in w:
			var ch = rows[y][x]
			if ch != ".":
				img.set_pixel(x, y, RV_PAL[ch] if RV_PAL.has(ch) else PAL[ch])
	return img


# Goods of the river, 10 wide like the others.
const CLAY = [   # a lump of wet clay, a thumb's dent in its top
	"..........",
	"....((....",
	"..(()()...",
	".()))[))).",
	".)))[[))[.",
	"..[[[[[]..",
	"..........",
]
const BRICK = [   # three fired bricks, one laid on two
	"..........",
	"...{{{{...",
	"...}}}}=..",
	".{{{:{{{=.",
	".}}}=}}}=.",
	".========.",
	"..........",
]
const SAND = [   # a little heap of sand
	"..........",
	"....$$....",
	"...$$__...",
	"..$$___`..",
	".$__$__``.",
	".``````''.",
	"..........",
]
const GLASS = [   # a leaded window pane, catching the light
	"..........",
	"..||||||..",
	"..|?;;;|..",
	"..|;?;,|..",
	"..||||||..",
	"..|;;?,|..",
	"..|,,,,|..",
	"..||||||..",
]


func build_river() -> void:
	for name in ["clay", "brick", "sand", "glass"]:
		var g = _rv_grid({"clay": CLAY, "brick": BRICK, "sand": SAND, "glass": GLASS}[name])
		_add(name + "_c", _carried(g))
		outline(g)
		_add(name, g)
	_add("clay_bank", _bank_icon(true))
	_add("sand_bank", _bank_icon(false))
	_add("bridge_h", _bridge_deck(true, true))
	_add("bridge_v", _bridge_deck(false, true))
	_add("bridge_posts_h", _bridge_deck(true, false))
	_add("bridge_posts_v", _bridge_deck(false, false))
	_add("bridge_deck", _bridge_deck_icon())
	_add("bridge", _bridge_icon())
	_add("claypit", _claypit())
	_add("kiln", _kiln())
	_add("sandpit", _sandpit())
	_add("glassworks", _glassworks())
	for n in ["claypit", "kiln", "sandpit", "glassworks"]:
		_ground_building(imgs[n], true)
		_meadow_tufts(imgs[n])
		tex[n] = ImageTexture.create_from_image(imgs[n])


# A strip of bank by the water, for the clay and sand pits' build buttons (like the pond's).
func _bank_icon(is_clay: bool) -> Image:
	var rows = [
		"..........",
		"..l.......",
		".lGBBB....",
		".BBBBBBB..",
		".UuuUuuuU.",
		".uuuuuuuu.",
		"..uuuuuu..",
		"..........",
	]
	var img = grid(rows)
	var top = RV_PAL["("] if is_clay else RV_PAL["$"]
	var mid = RV_PAL[")"] if is_clay else RV_PAL["_"]
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y) == PAL["B"]:
				img.set_pixel(x, y, top if y == 2 or (x + y) % 3 == 0 else mid)
	outline(img)
	return img


# One tile of bridge (16 by 16): planks laid across the way, between two side beams, on posts
# standing in the water. `across`: the way runs left to right. Without `deck`, just the posts.
func _bridge_deck(across: bool, deck: bool) -> Image:
	var img = Image.create(TILE, TILE, false, Image.FORMAT_RGBA8)
	var post_lit = PAL["W"]
	var post_dark = PAL["w"]
	var wet = Color("2c4f7c")
	# Posts: two pairs, at the deck's edges, with a dark ring where they stand in the water.
	var posts = [Vector2i(3, 13), Vector2i(11, 13)] if across else [Vector2i(1, 4), Vector2i(1, 12), Vector2i(13, 4), Vector2i(13, 12)]
	if across:
		posts = [Vector2i(3, 3), Vector2i(11, 3), Vector2i(3, 14), Vector2i(11, 14)]
	for p in posts:
		var top = maxi(p.y - (3 if deck else 5), 0)
		for y in range(top, p.y + 1):
			img.set_pixel(p.x, y, post_lit)
			img.set_pixel(p.x + 1, y, post_dark)
		img.set_pixel(p.x - 1, p.y + 1, wet.lerp(Color("86bde4"), 0.4))
		img.set_pixel(p.x, p.y + 1, wet)
		img.set_pixel(p.x + 1, p.y + 1, wet)
		img.set_pixel(p.x + 2, p.y + 1, wet.lerp(Color("86bde4"), 0.4))
	if not deck:
		return img
	var plank = [PAL["p"], PAL["P"], PAL["p"].lerp(PAL["P"], 0.5)]
	if across:
		# The way runs left to right: boards stand top to bottom, side by side.
		for x in TILE:
			var c: Color = plank[(x / 2) % 3]
			for y in range(4, 13):
				var cc = c
				if x % 2 == 1:
					cc = _shade(c).lerp(c, 0.55)   # the gap between boards
				if y == 12:
					cc = _shade(c)
				img.set_pixel(x, y, cc)
		for x in TILE:   # side beams with a rail along the top one
			img.set_pixel(x, 3, PAL["w"])
			img.set_pixel(x, 13, PAL["w"])
			img.set_pixel(x, 14, _shade(PAL["w"]))
			img.set_pixel(x, 1, PAL["W"])
		for x in [3, 11]:   # rail posts
			img.set_pixel(x, 2, PAL["w"])
			img.set_pixel(x, 1, PAL["W"])
		if true:
			for x in [4, 12]:   # nails
				img.set_pixel(x, 6, PAL["M"])
				img.set_pixel(x, 10, PAL["M"])
	else:
		# The way runs top to bottom: boards lie left to right, one above the other.
		for y in TILE:
			var c: Color = plank[(y / 2) % 3]
			for x in range(3, 13):
				var cc = c
				if y % 2 == 1:
					cc = _shade(c).lerp(c, 0.55)
				if x == 12:
					cc = _shade(c)
				img.set_pixel(x, y, cc)
		for y in TILE:   # side beams, the right one in shade
			img.set_pixel(2, y, PAL["W"])
			img.set_pixel(13, y, PAL["w"])
			img.set_pixel(14, y, _shade(PAL["w"]))
		for y in [3, 11]:
			img.set_pixel(1, y, PAL["w"])
			img.set_pixel(14, y, PAL["w"])
		for y in [4, 12]:
			img.set_pixel(5, y, PAL["M"])
			img.set_pixel(10, y, PAL["M"])
	return img


# A small piece of deck, for the bridge's build button.
func _bridge_deck_icon() -> Image:
	var img = Image.create(10, 8, false, Image.FORMAT_RGBA8)
	for x in 10:
		for y in range(2, 6):
			img.set_pixel(x, y, PAL["p"] if (x / 2) % 2 == 0 else PAL["P"])
		img.set_pixel(x, 1, PAL["W"])
		img.set_pixel(x, 6, PAL["w"])
	for x in [1, 8]:
		img.set_pixel(x, 7, PAL["w"])
		img.set_pixel(x, 0, PAL["w"])
	outline(img)
	return img


# The bridge's picture for its button and card: a timber bridge on posts over a stretch of
# river, rails along both sides.
func _bridge_icon() -> Image:
	var img = Image.create(34, 20, false, Image.FORMAT_RGBA8)
	var shades = [Color("86bde4"), Color("5f97cd"), Color("4b80ba")]
	for y in range(9, 20):   # the water, deeper towards the middle
		for x in range(1, 33):
			var d = mini(y - 9, 19 - y)
			var c = shades[mini(d, 2)]
			if d >= 2 and (x * 7 + y * 3) % 23 == 0:
				c = Color("7fb2dd")
			img.set_pixel(x, y, c)
	for x in [0, 33]:   # the banks at either end
		for y in range(7, 20):
			img.set_pixel(x, y, RV_PAL[")"] if x == 0 else RV_PAL["_"])
	# Posts in the water.
	for x in [4, 12, 20, 28]:
		for y in range(12, 18):
			img.set_pixel(x, y, PAL["W"])
			img.set_pixel(x + 1, y, PAL["w"])
		img.set_pixel(x, 18, Color("2c4f7c"))
		img.set_pixel(x + 1, 18, Color("2c4f7c"))
	# The deck, seen from the side: its boards' ends, a beam under them.
	for x in range(1, 33):
		img.set_pixel(x, 9, PAL["p"] if x % 2 else PAL["P"])
		img.set_pixel(x, 10, PAL["P"])
		img.set_pixel(x, 11, PAL["w"])
	# Rails: posts and a top bar, the near one darker.
	for x in range(2, 32):
		img.set_pixel(x, 4, PAL["W"])
	for x in [2, 9, 16, 23, 30]:
		for y in range(5, 9):
			img.set_pixel(x, y, PAL["w"])
	for x in range(3, 31, 2):   # the far rail's posts peep over the deck
		img.set_pixel(x, 8, PAL["T"])
	soft_outline(img)
	return img


# A clay pit: a hole dug into the red bank, wet at the bottom, shored with planks, a heap of
# dug clay with a spade in it, and a shed with a barrow of clay at its door.
func _claypit() -> Image:
	var img = Image.create(34, 24, false, Image.FORMAT_RGBA8)
	var lit = RV_PAL["("]
	var mid = RV_PAL[")"]
	var shade = RV_PAL["["]
	var dark = RV_PAL["]"]
	# The pit, seen from above: a lit rim of dug clay, the far wall in shadow, and muddy water
	# lying in the bottom.
	var c = Vector2(22.5, 17.0)
	for y in range(10, 24):
		for x in range(11, 34):
			var d = Vector2((x + 0.5 - c.x) / 10.5, (y + 0.5 - c.y) / 5.8)
			var r = d.length()
			if r > 1.0:
				continue
			var col = mid
			if r > 0.8:
				col = lit if d.y < 0.2 else mid   # the rim
			elif d.y < -0.1:
				col = dark if r > 0.55 else shade   # the far wall, in shadow
			else:
				var w = Vector2(d.x * 1.2, (d.y - 0.35) * 1.8).length()
				col = Color("5f8fb8") if w < 0.45 else (Color("3f6a8f") if w < 0.62 else shade)
				if w < 0.45 and (x + y * 3) % 11 == 0:
					col = Color("9cc7e6")   # a glint on the water
			img.set_pixel(x, y, col)
	# Planks shoring the far wall.
	for x in range(16, 30):
		img.set_pixel(x, 13, PAL["W"] if x % 3 else PAL["w"])
	for x in [17, 23, 29]:
		img.set_pixel(x, 14, PAL["w"])
	# The shed: posts, plank walls, a shingled roof sloping down to the right.
	fill(img, 1, 10, 11, 21, "w")
	for x in range(1, 12):
		for y in range(10, 22):
			img.set_pixel(x, y, PAL["W"] if x % 3 == 1 else (PAL["w"] if x % 3 == 0 else PAL["W"].lerp(PAL["w"], 0.5)))
	fill(img, 4, 14, 8, 21, "x")   # open door
	fill(img, 4, 14, 8, 14, "T")
	for y in range(3, 10):
		var x0 = 0
		var x1 = 13
		for x in range(x0, x1):
			var t = PAL["B"] if (x + y) % 3 else PAL["N"]
			if y == 3:
				t = PAL["O"]
			if y == 9:
				t = PAL["N"]
			img.set_pixel(x, y, t)
	fill(img, 0, 3, 12, 3, "O")
	# The barrow at the door, heaped with clay.
	for x in range(6, 12):
		img.set_pixel(x, 19, PAL["w"])
	for x in range(7, 11):
		img.set_pixel(x, 18, mid)
	img.set_pixel(8, 17, lit)
	img.set_pixel(9, 17, mid)
	img.set_pixel(11, 20, PAL["M"])
	img.set_pixel(11, 21, PAL["d"])
	# Dug clay heaped beside the pit, a spade stood in it.
	for y in range(5, 12):
		var half = (y - 5) * 6 / 6
		for x in range(27 - half, 28 + half):
			if x < 34:
				img.set_pixel(x, y, lit if x < 27 else (mid if (x + y) % 4 else shade))
	for y in range(1, 8):
		img.set_pixel(29, y, PAL["W"])
	img.set_pixel(28, 1, PAL["W"])
	img.set_pixel(30, 1, PAL["W"])
	fill(img, 28, 8, 30, 9, "M")
	img.set_pixel(30, 9, PAL["m"])
	soft_outline(img)
	return img


# A brick kiln: a round, domed kiln of bricks with a glowing fire mouth and a short chimney,
# green bricks drying in rows under a little roof beside it, and a stack of fired ones.
func _kiln() -> Image:
	var img = Image.create(36, 30, false, Image.FORMAT_RGBA8)
	var lit = RV_PAL["{"]
	var mid = RV_PAL["}"]
	var dark = RV_PAL["="]
	var mortar = RV_PAL[":"].lerp(mid, 0.4)
	# The dome, lit from the left, in courses of brick.
	var c = Vector2(13.0, 28.0)
	for y in range(6, 29):
		for x in range(0, 27):
			var d = Vector2((x + 0.5 - c.x) / 12.5, (y + 0.5 - c.y) / 21.0)
			if d.length() > 1.0:
				continue
			var col = mid
			if d.x < -0.45:
				col = lit
			elif d.x > 0.5:
				col = dark.lerp(mid, 0.4)
			var course = y % 3
			if course == 0:
				col = mortar.lerp(col, 0.5)
			elif ((x + (y / 3) * 2) % 5) == 0:
				col = mortar.lerp(col, 0.5)
			img.set_pixel(x, y, col)
	# The chimney on its crown, a wisp of smoke above.
	fill(img, 11, 2, 15, 7, "B")
	for y in range(2, 8):
		img.set_pixel(11, y, lit)
		img.set_pixel(15, y, dark)
	fill(img, 10, 2, 16, 2, "N")
	img.set_pixel(13, 0, Color("cfc8bf"))
	img.set_pixel(14, 1, Color("b9b2aa"))
	# The fire mouth: an arch, glowing.
	for y in range(19, 28):
		for x in range(9, 18):
			var d = Vector2((x + 0.5 - 13.5) / 4.6, (y + 0.5 - 23.5) / 4.6)
			if y >= 23 and absf(x + 0.5 - 13.5) < 4.6 or d.length() < 1.0:
				var glow = PAL["K"] if y > 24 else PAL["x"]
				if y > 25 and (x + y) % 3 != 0:
					glow = PAL["y"]
				img.set_pixel(x, y, glow)
	for x in range(9, 18):
		img.set_pixel(x, 18 if absf(x - 13) < 3 else 19, lit)
	# The drying shed: a small lean-to roof on posts, green bricks in rows beneath.
	fill(img, 26, 13, 26, 28, "w")
	fill(img, 34, 15, 34, 28, "w")
	for y in range(11, 16):
		for x in range(24, 36):
			var t = PAL["B"] if (x + y) % 3 else PAL["N"]
			if y == 11 + (x - 24) / 5:
				img.set_pixel(x, y, PAL["O"])
			elif y > 11 + (x - 24) / 5:
				img.set_pixel(x, y, t)
	var green = RV_PAL[")"].lerp(RV_PAL["("], 0.3)
	for row in [19, 23]:
		for x in range(27, 34):
			img.set_pixel(x, row, green if x % 3 else RV_PAL["["])
			img.set_pixel(x, row + 1, RV_PAL["["])
	for x in range(26, 35):
		img.set_pixel(x, 21, PAL["W"])
		img.set_pixel(x, 25, PAL["W"])
	# Fired bricks stacked in front.
	for y in range(25, 29):
		for x in range(20, 27):
			var col = lit if y % 2 == 1 else mid
			if (x + (y % 2) * 2) % 4 == 0:
				col = dark
			img.set_pixel(x, y, col)
	soft_outline(img)
	return img


# A sand pit: a heap of sand by a dug face, a sieve on legs with a sifted pile under it, a
# shovel, and a little thatched shed.
func _sandpit() -> Image:
	var img = Image.create(34, 24, false, Image.FORMAT_RGBA8)
	var lit = RV_PAL["$"]
	var mid = RV_PAL["_"]
	var shade = RV_PAL["`"]
	var dark = RV_PAL["'"]
	# The dug face behind, in shade, and the big heap before it.
	for y in range(8, 23):
		for x in range(12, 34):
			var d = Vector2((x + 0.5 - 23.0) / 11.0, (y + 0.5 - 22.0) / 13.0)
			if d.length() > 1.0:
				continue
			var col = mid
			if d.x < -0.35:
				col = lit
			elif d.x > 0.45:
				col = shade
			var wave = fmod(y + 2.0 * sin(x * 0.6), 4.0)
			if wave < 1.0:
				col = shade if col != lit else mid
			img.set_pixel(x, y, col)
	for x in range(17, 30):   # the dark foot of the face
		img.set_pixel(x, 21, dark if x % 3 else shade)
	# The sieve: a framed mesh leaning on two legs, a sifted cone beneath.
	for y in range(9, 18):
		img.set_pixel(14 + (17 - y) / 3, y, PAL["W"])
	for y in range(9, 18):
		img.set_pixel(23 + (17 - y) / 3, y, PAL["w"])
	for x in range(16, 26):
		img.set_pixel(x, 9, PAL["W"])
		img.set_pixel(x, 13, PAL["w"])
	for y in range(10, 13):
		for x in range(17, 26):
			img.set_pixel(x, y, PAL["M"] if (x + y) % 2 == 0 else PAL["d"])
	# The shed: thatched roof, plank walls, a dark doorway.
	for y in range(12, 22):
		for x in range(1, 12):
			img.set_pixel(x, y, PAL["W"] if x % 3 == 1 else PAL["W"].lerp(PAL["w"], 0.5))
	fill(img, 4, 15, 7, 21, "x")
	fill(img, 4, 15, 7, 15, "T")
	for y in range(4, 12):
		var x0 = 6 - (y - 4) * 6 / 7
		var x1 = 6 + (y - 4) * 6 / 7
		for x in range(maxi(x0 - 1, 0), x1 + 2):
			var col = PAL["z"]
			if (x + y * 2) % 4 == 0:
				col = PAL["Y"]
			elif (x * 3 + y) % 5 == 0:
				col = PAL["Z"]
			if y == 11:
				col = PAL["Y"]
			img.set_pixel(x, y, col)
	# A shovel stuck in the heap.
	for y in range(5, 13):
		img.set_pixel(31, y, PAL["W"])
	img.set_pixel(30, 5, PAL["W"])
	img.set_pixel(32, 5, PAL["W"])
	fill(img, 30, 13, 32, 14, "M")
	img.set_pixel(30, 13, PAL["m"])
	soft_outline(img)
	return img


# A glassworks: a stone workshop under a blue roof with glass windows shining, and the tall
# brick cone of its furnace, the fire glowing in its mouth.
func _glassworks() -> Image:
	var img = Image.create(36, 34, false, Image.FORMAT_RGBA8)
	var b_lit = RV_PAL["{"]
	var b_mid = RV_PAL["}"]
	var b_dark = RV_PAL["="]
	# The cone: wide at the foot, narrowing to a lip, in courses of brick.
	for y in range(2, 33):
		var half = 3.0 + (y - 2) * 0.33
		for x in range(0, 36):
			var dx = x + 0.5 - 26.0
			if absf(dx) > half:
				continue
			var col = b_mid
			if dx < -half * 0.45:
				col = b_lit
			elif dx > half * 0.5:
				col = b_dark.lerp(b_mid, 0.4)
			if y % 3 == 0 or (x + (y / 3) * 3) % 6 == 0:
				col = col.lerp(RV_PAL[":"], 0.35)
			img.set_pixel(x, y, col)
	fill(img, 22, 1, 30, 2, "N")
	img.set_pixel(25, 0, Color("cfc8bf"))
	# Its glowing mouth.
	for y in range(26, 33):
		for x in range(23, 30):
			var d = Vector2((x + 0.5 - 26.5) / 3.6, (y + 0.5 - 29.5) / 3.6)
			if (y >= 29 and absf(x + 0.5 - 26.5) < 3.6) or d.length() < 1.0:
				img.set_pixel(x, y, PAL["K"] if y < 31 else PAL["y"])
	# The workshop: stone walls.
	for y in range(19, 33):
		for x in range(1, 20):
			var col = PAL["s"]
			var row = (y - 19) / 3
			if (y - 19) % 3 == 2 or (x + row * 4) % 6 == 0:
				col = PAL["d"]
			elif (y - 19) % 3 == 0:
				col = PAL["S"]
			if x <= 2:
				col = col.lerp(PAL["m"], 0.3)
			elif x >= 18:
				col = _shade(col).lerp(col, 0.5)
			img.set_pixel(x, y, col)
	# Two windows of clear glass, glinting.
	for wx in [3, 13]:
		for y in range(22, 27):
			for x in range(wx, wx + 4):
				var col = RV_PAL[";"]
				if x == wx + 1 and y == 23 or x == wx + 2 and y == 24:
					col = RV_PAL["?"]
				elif y == 26 or x == wx + 3:
					col = RV_PAL[","]
				img.set_pixel(x, y, col)
		fill(img, wx, 24, wx + 3, 24, "M")
		img.set_pixel(wx + 1, 24, RV_PAL["?"])
	# The door.
	fill(img, 8, 25, 11, 32, "w")
	for x in [9, 11]:
		fill(img, x, 25, x, 32, "W")
	fill(img, 8, 24, 11, 24, "b")
	img.set_pixel(10, 28, PAL["y"])
	# Blue slate roof, from a ridge down to the eaves.
	for y in range(10, 19):
		var x0 = 9 - (y - 10) * 9 / 8
		var x1 = 11 + (y - 10) * 9 / 8
		for x in range(maxi(x0, 0), mini(x1 + 1, 21)):
			var ch = "u"
			if y == 10:
				ch = "U"
			elif y == 18:
				ch = "v"
			elif y % 2 == 1:
				ch = "v" if (x + y) % 3 == 0 else "u"
			elif (x + y) % 4 == 1:
				ch = "U"
			var col = PAL[ch]
			if x <= x0:
				col = col.lerp(PAL["U"], 0.5)
			elif x >= x1 - 1:
				col = _shade(col).lerp(col, 0.5)
			img.set_pixel(x, y, col)
	soft_outline(img)
	return img
