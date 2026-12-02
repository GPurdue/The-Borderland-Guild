extends Node2D
# The Borderland Guild prototype: flags, roads, carriers, a woodcutter -> sawmill chain,
# and foresters that plant new trees. Drag to pan, pinch or scroll to zoom.
# Everything is drawn in code (no art assets). Written for Godot 4.x.

const GW = 30
const GH = 40
const CELL = 34.0
const ORIGIN = Vector2(17, 17)   # world position of node (0, 0)
const HQ_POS = Vector2i(15, 17)
const CARRIER_SPEED = 3.0
const FLAG_CAP = 6
const DIRS = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

const BUILD_TIME = 6.0
const CHOP_TIME = 6.0
const SAW_TIME = 5.0
# The woodcutter reaches further than the forester plants, so a woodcutter within two tiles of a
# forester can reach every tree it plants (otherwise the forester can fill up its far side and stop).
const WOOD_RADIUS = 5
const FOREST_RADIUS = 3
const FOREST_MAX = 10      # a forester stops planting when this many trees and saplings are in range
const PLANT_TIME = 7.0
const GROW_TIME = 30.0

const TOP_BAR = 64.0
const BOTTOM_BAR = 88.0
const ZOOM_MIN = 0.5
const ZOOM_MAX = 2.0
const DRAG_START = 10.0    # pixels a finger must move before a touch counts as a drag, not a tap

const COSTS = {
	"woodcutter": {"plank": 2},
	"forester": {"plank": 2},
	"sawmill": {"plank": 2, "log": 1},
}
const NAMES = {"hq": "HQ", "woodcutter": "W", "forester": "F", "sawmill": "S"}
const COLORS = {
	"hq": Color(0.75, 0.2, 0.2),
	"woodcutter": Color(0.55, 0.4, 0.2),
	"forester": Color(0.16, 0.45, 0.4),
	"sawmill": Color(0.3, 0.45, 0.75),
}
const GOOD_COLORS = {"log": Color(0.4, 0.25, 0.1), "plank": Color(0.95, 0.82, 0.5)}
const HINTS = {
	"road": "Road: tap a flag or road, then another",
	"flag": "Flag: tap an empty spot, or a road to split it",
	"woodcutter": "Woodcutter: tap an empty spot near trees",
	"forester": "Forester: tap an empty spot; plants trees nearby",
	"sawmill": "Sawmill: tap an empty spot",
}

var occ = {}        # Vector2i -> "tree" | "sapling" | "building" | "flag" | "road"
var trees = []      # Array of Vector2i (fully grown)
var saplings = {}   # Vector2i -> age in seconds
var flags = {}      # Vector2i -> {pos, goods:[], roads:[road ids]}
var roads = []      # Array of road dictionaries (index == road id)
var buildings = {}  # int -> building dictionary
var next_id = 1
var hq_id = 0
var mode = "road"
var sel_flag = null
var msg = ""
var msg_time = 0.0
var buttons = {}
var speed_btn = null
var dispatch_timer = 0.0
var fixed_seed = -1   # set before adding to the tree for a repeatable map (tests)

var cam: Camera2D
var top_panel: ColorRect
var bottom_bar: HBoxContainer
var stock_label: Label
var msg_label: Label

# Touch and mouse state for tap / pan / pinch.
var touches = {}        # touch index -> screen position
var press_pos = Vector2.ZERO
var drag_moved = false
var multi_touch = false
var pinch_dist = 0.0
var pinch_mid = Vector2.ZERO
var mouse_down = false


func _ready() -> void:
	if fixed_seed >= 0:
		seed(fixed_seed)
	else:
		randomize()
	RenderingServer.set_default_clear_color(Color(0.1, 0.13, 0.1))
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	_build_ui()
	_make_trees()
	var hq = _add_building("hq", HQ_POS, true)
	hq.stock = {"log": 4, "plank": 12}
	hq_id = hq.id
	cam.position = _node_pos(HQ_POS + Vector2i(0, 4))
	_clamp_cam()
	_set_mode("road")
	_toast("Drag to move the map, pinch to zoom. Build a woodcutter!")


# ---------------------------------------------------------------- setup

func _build_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)

	top_panel = ColorRect.new()
	top_panel.color = Color(0.1, 0.13, 0.1, 0.92)
	top_panel.anchor_right = 1.0
	top_panel.offset_bottom = TOP_BAR
	layer.add_child(top_panel)
	stock_label = Label.new()
	stock_label.position = Vector2(16, 6)
	stock_label.add_theme_font_size_override("font_size", 20)
	top_panel.add_child(stock_label)
	msg_label = Label.new()
	msg_label.position = Vector2(16, 36)
	msg_label.add_theme_font_size_override("font_size", 15)
	msg_label.add_theme_color_override("font_color", Color(1, 1, 0.7))
	top_panel.add_child(msg_label)

	var bar_bg = ColorRect.new()
	bar_bg.color = Color(0.1, 0.13, 0.1)
	bar_bg.anchor_right = 1.0
	bar_bg.anchor_top = 1.0
	bar_bg.anchor_bottom = 1.0
	bar_bg.offset_top = -BOTTOM_BAR
	layer.add_child(bar_bg)

	bottom_bar = HBoxContainer.new()
	layer.add_child(bottom_bar)
	# Pin the bar to the bottom edge (a preset here would use a zero height and push it off-screen).
	bottom_bar.anchor_left = 0.0
	bottom_bar.anchor_right = 1.0
	bottom_bar.anchor_top = 1.0
	bottom_bar.anchor_bottom = 1.0
	bottom_bar.offset_top = -BOTTOM_BAR
	bottom_bar.offset_bottom = 0.0
	bottom_bar.add_theme_constant_override("separation", 3)
	var defs = [
		["road", "Road"],
		["flag", "Flag"],
		["woodcutter", "Wood\n2 pl"],
		["forester", "Forest\n2 pl"],
		["sawmill", "Saw\n2pl 1log"],
		["speed", "Speed\nx1"],
	]
	for d in defs:
		var btn = Button.new()
		btn.text = d[1]
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 15)
		btn.pressed.connect(_on_btn.bind(d[0]))
		bottom_bar.add_child(btn)
		if d[0] == "speed":
			speed_btn = btn
		else:
			buttons[d[0]] = btn


# Forests grow in clumps; one clump is always close to the HQ so the first woodcutter has work.
func _make_trees() -> void:
	var centers = [Vector2(HQ_POS) + Vector2(randf_range(-4, 4), 7)]
	for i in 9:
		centers.append(Vector2(randf_range(2, GW - 3), randf_range(2, GH - 3)))
	for c in centers:
		var n = randi_range(12, 20)
		for k in n * 3:
			if n <= 0:
				break
			var p = Vector2i(roundi(c.x + randfn(0.0, 2.2)), roundi(c.y + randfn(0.0, 2.2)))
			if not _in_bounds(p) or occ.has(p):
				continue
			if Vector2(p).distance_to(Vector2(HQ_POS)) < 4.5:
				continue
			occ[p] = "tree"
			trees.append(p)
			n -= 1


func _on_btn(key: String) -> void:
	if key == "speed":
		if Engine.time_scale < 2.0:
			Engine.time_scale = 3.0
		elif Engine.time_scale < 4.0:
			Engine.time_scale = 6.0
		else:
			Engine.time_scale = 1.0
		speed_btn.text = "Speed\nx%d" % int(Engine.time_scale)
	else:
		_set_mode(key)


func _set_mode(key: String) -> void:
	mode = key
	sel_flag = null
	for k in buttons:
		buttons[k].modulate = Color(1, 1, 0.5) if k == key else Color.WHITE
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


func _add_building(type: String, pos: Vector2i, built: bool) -> Dictionary:
	var fpos = pos + Vector2i(0, 1)
	var b = {
		"id": next_id, "type": type, "pos": pos, "flag": fpos,
		"hq": type == "hq", "built": built, "constructing": false, "timer": 0.0,
		"have": {}, "req": {}, "incoming": {}, "stock": {}, "out": [], "status": "",
	}
	next_id += 1
	if not built:
		for t in COSTS[type]:
			b.req[t] = COSTS[type][t]
	occ[pos] = "building"
	if not flags.has(fpos):
		_add_flag(fpos)
	buildings[b.id] = b
	return b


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
			if not _in_bounds(n) or prev.has(n):
				continue
			if n != b and occ.has(n):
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
	roads.append(r)
	flags[r.a].roads.append(r.id)
	flags[r.b].roads.append(r.id)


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
		for g in flags[fpos].goods:
			g.road = _first_road(fpos, buildings[g.dest].flag)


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


func _reachable(a: Vector2i, b: Vector2i) -> bool:
	return a == b or _first_road(a, b) != -1


func _nearest_tree(pos: Vector2i, radius: int) -> Variant:
	var best = null
	var best_d = 999
	for t in trees:
		var d = _dist(t, pos)
		if d <= radius and d < best_d:
			best = t
			best_d = d
	return best


# ---------------------------------------------------------------- camera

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
	cam.position = anchor - (sp - _view_size() / 2.0) / cam.zoom
	_clamp_cam()


# Keeps the map on screen, allowing for the bars at the top and bottom.
func _clamp_cam() -> void:
	var vs = _view_size() / cam.zoom
	var world = Rect2(ORIGIN - Vector2(CELL, CELL), Vector2(GW + 1, GH + 1) * CELL)
	var top_pad = TOP_BAR / cam.zoom.y
	var bottom_pad = BOTTOM_BAR / cam.zoom.y
	var min_x = world.position.x + vs.x / 2.0
	var max_x = world.end.x - vs.x / 2.0
	var min_y = world.position.y - top_pad + vs.y / 2.0
	var max_y = world.end.y + bottom_pad - vs.y / 2.0
	cam.position.x = (min_x + max_x) / 2.0 if min_x > max_x else clampf(cam.position.x, min_x, max_x)
	cam.position.y = (min_y + max_y) / 2.0 if min_y > max_y else clampf(cam.position.y, min_y, max_y)


# ---------------------------------------------------------------- input

func _over_ui(sp: Vector2) -> bool:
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
			_zoom_at(1.1, event.position)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_zoom_at(1.0 / 1.1, event.position)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				mouse_down = true
				press_pos = event.position
				drag_moved = false
			elif mouse_down:
				mouse_down = false
				if not drag_moved:
					_tap_screen(event.position)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if mouse_down and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			if not drag_moved and event.position.distance_to(press_pos) > DRAG_START:
				drag_moved = true
			if drag_moved:
				_pan(event.relative)


func _tap_screen(sp: Vector2) -> void:
	if _over_ui(sp):
		return
	var p = _to_node(_screen_to_world(sp))
	if _in_bounds(p):
		_tap(p)


func _tap(p: Vector2i) -> void:
	match mode:
		"flag":
			if occ.get(p) == "road":
				_split_road(p)
			elif occ.has(p):
				_toast("That spot is taken")
			else:
				_add_flag(p)
		"road":
			_try_road(p)
		"woodcutter", "forester", "sawmill":
			_try_building(mode, p)


func _try_road(p: Vector2i) -> void:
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
	if path.is_empty():
		_toast("No free route between those flags")
	elif path.size() - 1 > maxi(direct * 2, direct + 4):
		# Long detours wall things in by accident; make the player choose a closer join.
		_toast("Too far round. Join a closer flag or road")
	else:
		_add_road(path)
	sel_flag = null


# Why a building can't go at p (its door flag goes below it), or "" if it can.
func _build_problem(p: Vector2i) -> String:
	var f = p + Vector2i(0, 1)
	if not _in_bounds(p) or not _in_bounds(f):
		return "No room for the door flag"
	if occ.has(p):
		return "That spot is taken"
	if occ.has(f) and not flags.has(f) and occ[f] != "road":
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
	return ""


func _try_building(type: String, p: Vector2i) -> void:
	var problem = _build_problem(p)
	if problem != "":
		_toast(problem)
		return
	var f = p + Vector2i(0, 1)
	if occ.get(f) == "road":
		_split_road(f)   # the door flag goes on the road, connecting the building
	_add_building(type, p, false)


# ---------------------------------------------------------------- simulation

func _process(delta: float) -> void:
	_grow_saplings(delta)
	_update_buildings(delta)
	for r in roads:
		_tick_carrier(r, delta)
	dispatch_timer -= delta
	if dispatch_timer <= 0.0:
		dispatch_timer = 0.4
		_dispatch_from_hq()
		_flush_outputs()
	msg_time -= delta
	_update_hud()
	queue_redraw()


func _update_hud() -> void:
	var hq = buildings[hq_id]
	stock_label.text = "Logs: %d   Planks: %d   Trees: %d" % [hq.stock.get("log", 0), hq.stock.get("plank", 0), trees.size()]
	msg_label.text = msg if msg_time > 0.0 else ""


func _grow_saplings(dt: float) -> void:
	for s in saplings.keys():
		saplings[s] += dt
		if saplings[s] >= GROW_TIME:
			saplings.erase(s)
			occ[s] = "tree"
			trees.append(s)


func _update_buildings(dt: float) -> void:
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
				if b.timer <= 0.0:
					b.constructing = false
					b.built = true
					b.timer = 0.0
			continue
		match b.type:
			"woodcutter":
				_tick_woodcutter(b, dt)
			"forester":
				_tick_forester(b, dt)
			"sawmill":
				_tick_sawmill(b, dt)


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
		b.out.append("log")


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
			if _in_bounds(q) and not occ.has(q) and not _next_to_structure(q):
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


func _tick_sawmill(b: Dictionary, dt: float) -> void:
	var want = 2 - b.stock.get("log", 0) - b.req.get("log", 0) - b.incoming.get("log", 0)
	if want > 0:
		b.req["log"] = b.req.get("log", 0) + want
	if b.stock.get("log", 0) > 0 and b.out.size() < 2:
		b.status = "sawing"
		b.timer += dt
		if b.timer >= SAW_TIME:
			b.timer = 0.0
			b.stock["log"] -= 1
			b.out.append("plank")
	else:
		b.status = "waiting"


func _assign(b: Dictionary, t: String) -> void:
	b.req[t] -= 1
	b.incoming[t] = b.incoming.get(t, 0) + 1


func _dispatch_from_hq() -> void:
	var hq = buildings[hq_id]
	var f = flags[hq.flag]
	for id in buildings:
		var b = buildings[id]
		if b.hq:
			continue
		for t in b.req.keys():
			while b.req[t] > 0 and hq.stock.get(t, 0) > 0 and f.goods.size() < FLAG_CAP:
				if not _reachable(hq.flag, b.flag):
					break
				hq.stock[t] -= 1
				_assign(b, t)
				_spawn_good(t, b.id, hq.flag)


func _pick_consumer(type: String, from_flag: Vector2i) -> Variant:
	var best = null
	var best_d = 99999
	for id in buildings:
		var b = buildings[id]
		if b.hq or b.req.get(type, 0) <= 0:
			continue
		if not _reachable(from_flag, b.flag):
			continue
		var d = absi(b.pos.x - from_flag.x) + absi(b.pos.y - from_flag.y)
		if d < best_d:
			best = b
			best_d = d
	if best != null:
		return best
	var hq = buildings[hq_id]
	if _reachable(from_flag, hq.flag):
		return hq
	return null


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
			if not dest.hq:
				_assign(dest, t)
			_spawn_good(t, dest.id, b.flag)


func _spawn_good(type: String, dest_id: int, fpos: Vector2i) -> void:
	var g = {"type": type, "dest": dest_id, "road": -1}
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
	if b.hq:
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
	return false


func _end_flag(r: Dictionary) -> Vector2i:
	return r.a if r.target == 0.0 else r.b


# Picks up a waiting good at the carrier's current end; returns true if one was taken.
func _take(r: Dictionary, end_pos: Vector2i) -> bool:
	var goods = flags[end_pos].goods
	for i in goods.size():
		if goods[i].road == r.id:
			r.hand = goods[i]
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


func _draw() -> void:
	var font = ThemeDB.fallback_font
	draw_rect(Rect2(ORIGIN - Vector2(CELL / 2.0, CELL / 2.0), Vector2(GW * CELL, GH * CELL)), Color(0.33, 0.55, 0.28))
	for x in GW:
		for y in GH:
			draw_circle(_node_pos(Vector2i(x, y)), 1.5, Color(0, 0, 0, 0.15))

	for r in roads:
		var pts = PackedVector2Array()
		for p in r.path:
			pts.append(_node_pos(p))
		draw_polyline(pts, Color(0.78, 0.66, 0.45), 7.0)

	for t in trees:
		var p = _node_pos(t)
		draw_rect(Rect2(p + Vector2(-2, 2), Vector2(4, 8)), Color(0.35, 0.22, 0.1))
		draw_circle(p + Vector2(0, -3), 9.0, Color(0.12, 0.38, 0.14))

	for s in saplings:
		var p = _node_pos(s)
		var grown = clampf(saplings[s] / GROW_TIME, 0.0, 1.0)
		draw_line(p + Vector2(0, 8), p + Vector2(0, 1), Color(0.35, 0.22, 0.1), 2.0)
		draw_circle(p + Vector2(0, -1), 3.0 + 4.0 * grown, Color(0.3, 0.62, 0.25))

	for id in buildings:
		var b = buildings[id]
		var p = _node_pos(b.pos)
		var col = COLORS[b.type]
		if not b.built:
			col = Color(col.r, col.g, col.b, 0.5)
		draw_rect(Rect2(p - Vector2(13, 13), Vector2(26, 26)), col)
		draw_string(font, p + Vector2(-8, 6), NAMES[b.type], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE)
		if not b.built:
			var frac = 0.0
			if b.constructing:
				frac = 0.5 + 0.5 * (1.0 - b.timer / BUILD_TIME)
			else:
				var got = 0
				var need = 0
				for t in COSTS[b.type]:
					got += mini(b.have.get(t, 0), COSTS[b.type][t])
					need += COSTS[b.type][t]
				frac = 0.5 * float(got) / float(need)
			draw_rect(Rect2(p + Vector2(-13, -21), Vector2(26, 4)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(p + Vector2(-13, -21), Vector2(26.0 * frac, 4)), Color(1, 0.9, 0.2))
		elif b.status == "no trees" or b.status == "no room":
			draw_string(font, p + Vector2(-26, -17), b.status, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.6, 0.5))

	for fp in flags:
		var f = flags[fp]
		var p = _node_pos(fp)
		draw_line(p, p + Vector2(0, -14), Color.WHITE, 2.0)
		draw_rect(Rect2(p + Vector2(0, -14), Vector2(8, 6)), Color(0.9, 0.15, 0.15))
		draw_circle(p, 3.0, Color.WHITE)
		for i in f.goods.size():
			var gp = p + Vector2(7 + (i % 3) * 7, 2 + floori(i / 3.0) * 7)
			draw_rect(Rect2(gp, Vector2(6, 6)), GOOD_COLORS[f.goods[i].type])

	if sel_flag != null:
		draw_arc(_node_pos(sel_flag), 12.0, 0.0, TAU, 24, Color(1, 1, 0.2), 3.0)

	for r in roads:
		var cp = _path_point(r.path, r.t)
		draw_circle(cp, 5.0, Color(0.15, 0.25, 0.95))
		if r.hand != null:
			draw_rect(Rect2(cp + Vector2(-3, -12), Vector2(6, 6)), GOOD_COLORS[r.hand.type])
