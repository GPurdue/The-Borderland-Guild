extends Node2D
# The Borderland Guild prototype: flags, roads, carriers, and a woodcutter -> sawmill chain.
# Everything is drawn in code (no art assets). Written for Godot 4.x.

const GW = 15
const GH = 23
const CELL = 34.0
const ORIGIN = Vector2(24, 84)
const CARRIER_SPEED = 3.0
const FLAG_CAP = 6
const DIRS = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]

const COSTS = {
	"woodcutter": {"plank": 2},
	"sawmill": {"plank": 2, "log": 1},
}
const NAMES = {"hq": "HQ", "woodcutter": "W", "sawmill": "S"}
const COLORS = {
	"hq": Color(0.75, 0.2, 0.2),
	"woodcutter": Color(0.55, 0.4, 0.2),
	"sawmill": Color(0.3, 0.45, 0.75),
}
const GOOD_COLORS = {"log": Color(0.4, 0.25, 0.1), "plank": Color(0.95, 0.82, 0.5)}
const HINTS = {
	"road": "Road: tap a flag, then another flag",
	"flag": "Flag: tap an empty spot",
	"woodcutter": "Woodcutter: tap an empty spot near trees",
	"sawmill": "Sawmill: tap an empty spot",
}

var occ = {}        # Vector2i -> "tree" | "building" | "flag" | "road"
var trees = []      # Array of Vector2i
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


func _ready() -> void:
	randomize()
	_build_ui()
	_make_trees()
	var hq = _add_building("hq", Vector2i(7, 3), true)
	hq.stock = {"log": 4, "plank": 10}
	hq_id = hq.id
	_set_mode("road")
	_toast("Build a woodcutter, then a road to it")


# ---------------------------------------------------------------- setup

func _build_ui() -> void:
	var layer = CanvasLayer.new()
	add_child(layer)
	var hb = HBoxContainer.new()
	hb.custom_minimum_size = Vector2(0, 88)
	layer.add_child(hb)
	# Pin the bar to the bottom 88px (a preset here would use a zero height and push it off-screen).
	hb.anchor_left = 0.0
	hb.anchor_right = 1.0
	hb.anchor_top = 1.0
	hb.anchor_bottom = 1.0
	hb.offset_top = -88.0
	hb.offset_bottom = 0.0
	hb.add_theme_constant_override("separation", 4)
	var defs = [
		["road", "Road"],
		["flag", "Flag"],
		["woodcutter", "Wood\n2 plank"],
		["sawmill", "Saw\n2pl 1log"],
		["speed", "Speed\nx1"],
	]
	for d in defs:
		var btn = Button.new()
		btn.text = d[1]
		btn.focus_mode = Control.FOCUS_NONE
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 16)
		btn.pressed.connect(_on_btn.bind(d[0]))
		hb.add_child(btn)
		if d[0] == "speed":
			speed_btn = btn
		else:
			buttons[d[0]] = btn


func _make_trees() -> void:
	var tries = 0
	while trees.size() < 55 and tries < 400:
		tries += 1
		var p = Vector2i(randi_range(0, GW - 1), randi_range(8, GH - 1))
		if occ.has(p):
			continue
		occ[p] = "tree"
		trees.append(p)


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


func _add_road(path: Array) -> void:
	var r = {
		"id": roads.size(), "a": path[0], "b": path[path.size() - 1], "path": path,
		"t": (path.size() - 1) / 2.0, "state": "idle", "target": 0.0, "hand": null,
	}
	for i in range(1, path.size() - 1):
		occ[path[i]] = "road"
	roads.append(r)
	flags[r.a].roads.append(r.id)
	flags[r.b].roads.append(r.id)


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
		var d = maxi(absi(t.x - pos.x), absi(t.y - pos.y))
		if d <= radius and d < best_d:
			best = t
			best_d = d
	return best


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var p = _to_node(make_input_local(event).position)
		if _in_bounds(p):
			_tap(p)


func _tap(p: Vector2i) -> void:
	match mode:
		"flag":
			if occ.has(p):
				_toast("That spot is taken")
			else:
				_add_flag(p)
		"road":
			_try_road(p)
		"woodcutter", "sawmill":
			_try_building(mode, p)


func _try_road(p: Vector2i) -> void:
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
	if path.is_empty():
		_toast("No free route between those flags")
	else:
		_add_road(path)
	sel_flag = null


func _try_building(type: String, p: Vector2i) -> void:
	var f = p + Vector2i(0, 1)
	if not _in_bounds(f):
		_toast("No room for the door flag")
		return
	if occ.has(p):
		_toast("That spot is taken")
		return
	if occ.has(f) and not flags.has(f):
		_toast("Door spot is blocked")
		return
	_add_building(type, p, false)


# ---------------------------------------------------------------- simulation

func _process(delta: float) -> void:
	_update_buildings(delta)
	for r in roads:
		_tick_carrier(r, delta)
	dispatch_timer -= delta
	if dispatch_timer <= 0.0:
		dispatch_timer = 0.4
		_dispatch_from_hq()
		_flush_outputs()
	msg_time -= delta
	queue_redraw()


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
					b.timer = 6.0
			else:
				b.timer -= dt
				if b.timer <= 0.0:
					b.constructing = false
					b.built = true
					b.timer = 0.0
			continue
		if b.type == "woodcutter":
			_tick_woodcutter(b, dt)
		elif b.type == "sawmill":
			_tick_sawmill(b, dt)


func _tick_woodcutter(b: Dictionary, dt: float) -> void:
	if b.out.size() >= 2:
		b.status = "blocked"
		return
	var tree = _nearest_tree(b.pos, 4)
	if tree == null:
		b.status = "no trees"
		return
	b.status = "chopping"
	b.timer += dt
	if b.timer >= 6.0:
		b.timer = 0.0
		trees.erase(tree)
		occ.erase(tree)
		b.out.append("log")


func _tick_sawmill(b: Dictionary, dt: float) -> void:
	var want = 2 - b.stock.get("log", 0) - b.req.get("log", 0) - b.incoming.get("log", 0)
	if want > 0:
		b.req["log"] = b.req.get("log", 0) + want
	if b.stock.get("log", 0) > 0 and b.out.size() < 2:
		b.status = "sawing"
		b.timer += dt
		if b.timer >= 5.0:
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
	var i = clampi(floori(t), 0, path.size() - 2)
	var frac = t - float(i)
	if path.size() < 2:
		return _node_pos(path[0])
	return _node_pos(path[i]).lerp(_node_pos(path[i + 1]), frac)


func _draw() -> void:
	var font = ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, Vector2(540, 960)), Color(0.1, 0.13, 0.1))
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
				frac = 1.0 - b.timer / 6.0
			else:
				var got = 0
				var need = 0
				for t in COSTS[b.type]:
					got += mini(b.have.get(t, 0), COSTS[b.type][t])
					need += COSTS[b.type][t]
				frac = 0.5 * float(got) / float(need)
			draw_rect(Rect2(p + Vector2(-13, -21), Vector2(26, 4)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(p + Vector2(-13, -21), Vector2(26.0 * frac, 4)), Color(1, 0.9, 0.2))
		elif b.status == "no trees":
			draw_string(font, p + Vector2(-26, -17), "no trees", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 0.6, 0.5))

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

	var hq = buildings[hq_id]
	draw_string(font, Vector2(20, 30), "Logs: %d   Planks: %d" % [hq.stock.get("log", 0), hq.stock.get("plank", 0)], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	if msg_time > 0.0:
		draw_string(font, Vector2(20, 56), msg, HORIZONTAL_ALIGNMENT_LEFT, 500, 15, Color(1, 1, 0.7))
