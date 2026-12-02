extends RefCounted
# Pixel art for The Borderland Guild, drawn in code at 1x and shown at 2x (or more) with
# nearest-neighbour filtering. Small sprites are text grids (one character per pixel, "."
# is transparent); buildings and the ground are painted by functions below.

const PAL = {
	"k": Color("2a1d1a"),  # outline
	"x": Color("2b2b3a"),  # dark opening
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

const CARRIER = [
	[
		"..kkk..",
		".knnnk.",
		".khhhk.",
		"..khk..",
		".kcCck.",
		"kccCcck",
		"khcCchk",
		".kcCck.",
		".kCkCk.",
		".kC.Ck.",
		"kk...kk",
	],
	[
		"..kkk..",
		".knnnk.",
		".khhhk.",
		"..khk..",
		".kcCck.",
		"kccCcck",
		"khcCchk",
		".kcCck.",
		"..kCk..",
		"..kCk..",
		"..kkk..",
	],
]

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
		"kk.....",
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
		"kk.....",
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

const SAW_BLADE = [
	"..kMk..",
	".kmmmk.",
	"kmmMmmk",
	"MmMkMmM",
	"kmmMmmk",
	".kmmmk.",
	"..kMk..",
]

const PLANK_STACK = [
	"kkkkkkk",
	"kppppPk",
	"kkkkkkk",
	"kppppPk",
	"kkkkkkk",
]

const HOURGLASS = [
	"kkkkkkk",
	".kpppk.",
	"..kyk..",
	"...k...",
	"..kak..",
	".kaaak.",
	"kkkkkkk",
]

var tex = {}      # name -> ImageTexture at 1x
var imgs = {}     # name -> Image at 1x


func build() -> void:
	_add("tree_round", grid(TREE_ROUND))
	_add("tree_pine", grid(TREE_PINE))
	for i in SAPLING.size():
		_add("sapling%d" % i, grid(SAPLING[i]))
	for i in CARRIER.size():
		_add("carrier%d" % i, grid(CARRIER[i]))
	for i in FLAG.size():
		_add("flag%d" % i, grid(FLAG[i]))
	_add("log", grid(LOG))
	_add("plank", grid(PLANK))
	_add("hourglass", grid(HOURGLASS))
	_add("hq", _hq())
	_add("woodcutter", _house("r", "R", "q", true, func(img): blit(img, grid(LOG_PILE), 17, 17)))
	_add("forester", _house("e", "E", "t", false, func(img): blit(img, grid(FENCED_SPROUT), 17, 16)))
	_add("sawmill", _sawmill())
	_add("scaffold", _scaffold())
	_add("shadow_s", _shadow(14, 5))
	_add("shadow_l", _shadow(24, 7))
	_add("cursor", _cursor())
	_add("road_icon", _road_icon())


func _add(name: String, img: Image) -> void:
	imgs[name] = img
	tex[name] = ImageTexture.create_from_image(img)


# A copy of a sprite scaled up by a whole number, for UI icons.
func scaled(name: String, s: int) -> ImageTexture:
	var img: Image = imgs[name].duplicate()
	img.resize(img.get_width() * s, img.get_height() * s, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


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


func _sawmill() -> Image:
	var img = Image.create(30, 23, false, Image.FORMAT_RGBA8)
	timber_walls(img, 5, 12, 24, 21)
	roof(img, 15.0, 3, 12, 12, "u", "U", "v")
	fill(img, 13, 1, 16, 4, "W")    # vent on the ridge
	fill(img, 12, 1, 17, 1, "w")
	outline(img)
	door(img, 13, 21, 4, 6)
	window(img, 19, 14)
	blit(img, grid(SAW_BLADE), 0, 13)
	blit(img, grid(PLANK_STACK), 23, 17)
	return img


func _hq() -> Image:
	var img = Image.create(32, 35, false, Image.FORMAT_RGBA8)
	# Stone keep with brick courses.
	fill(img, 4, 12, 27, 33, "s")
	for y in range(12, 34):
		var course = (y - 12) / 3
		if (y - 12) % 3 == 2:
			for x in range(4, 28):
				px(img, x, y, "d")
		else:
			for x in range(4, 28):
				if (x + course * 2) % 5 == 0:
					px(img, x, y, "d")
				elif (y - 12) % 3 == 0 and (x + course * 2) % 5 == 1:
					px(img, x, y, "S")
	# Battlements.
	for x in range(3, 29):
		var m = (x - 3) % 5
		if m < 3:
			fill(img, x, 8, x, 11, "s")
			if m == 0:
				fill(img, x, 8, x, 11, "S")
		else:
			px(img, x, 11, "s")
	for x in range(3, 29):
		px(img, x, 11, "S")
	# Flag on the roof.
	fill(img, 15, 1, 15, 8, "w")
	outline(img)
	fill(img, 16, 1, 21, 3, "f")
	fill(img, 16, 3, 21, 3, "F")
	px(img, 18, 2, "y")
	# Banner, gate and arrow slits.
	fill(img, 13, 13, 18, 21, "f")
	fill(img, 13, 13, 18, 13, "F")
	fill(img, 14, 22, 17, 22, "f")   # swallowtail point
	fill(img, 15, 23, 16, 23, "F")
	fill(img, 15, 15, 16, 18, "y")
	px(img, 14, 16, "y")
	px(img, 17, 16, "y")
	fill(img, 12, 25, 19, 33, "k")
	fill(img, 13, 26, 18, 33, "w")
	fill(img, 14, 25, 17, 25, "k")
	for y in range(26, 34):
		px(img, 15, y, "b")
	px(img, 13, 26, "k")
	px(img, 18, 26, "k")
	px(img, 17, 30, "y")
	for x in [7, 23]:
		fill(img, x - 1, 15, x + 1, 20, "k")
		fill(img, x, 16, x, 19, "o")
	return img


func _scaffold() -> Image:
	var img = Image.create(25, 23, false, Image.FORMAT_RGBA8)
	for x in [4, 12, 19]:
		fill(img, x, 6, x, 21, "W")
	for y in [7, 14]:
		fill(img, 3, y, 20, y, "W")
	for i in 7:
		px(img, 5 + i, 13 - i, "w")
		px(img, 13 + i, 7 + i, "w")
	fill(img, 2, 20, 22, 21, "s")
	for x in range(2, 23, 3):
		px(img, x, 20, "S")
	outline(img)
	return img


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


func _cursor() -> Image:
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for i in 5:
		for c in [Vector2i(i, 0), Vector2i(0, i), Vector2i(15 - i, 0), Vector2i(15, i),
				Vector2i(i, 15), Vector2i(0, 15 - i), Vector2i(15 - i, 15), Vector2i(15, 15 - i)]:
			img.set_pixel(c.x, c.y, PAL["y"])
	return img


func _road_icon() -> Image:
	var img = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		var cx = 8 + int(round(sin(y * 0.45) * 3.0))
		for x in range(cx - 3, cx + 3):
			img.set_pixel(x, y, PAL["a"] if (x + y) % 5 else PAL["p"])
	outline(img)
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


func _mark(set: Dictionary, x0: int, y0: int, x1: int, y1: int) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			set[Vector2i(x, y)] = true
