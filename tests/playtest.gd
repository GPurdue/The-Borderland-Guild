extends SceneTree
# Plays the game through real input events (taps on buttons and the map, a mouse drag and
# scroll-wheel zoom), checks what happened, and saves screenshots.
# Run: godot --resolution 540x960 -s tests/playtest.gd   (SHOT_DIR sets where screenshots go)

var out_dir: String
var game
var failures = []


func _initialize() -> void:
	out_dir = OS.get_environment("SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://")
	var scene = load("res://main.tscn").instantiate()
	scene.fixed_seed = int(OS.get_environment("MAP_SEED")) if OS.get_environment("MAP_SEED") != "" else 1
	root.add_child(scene)
	game = scene
	_run()


func check(ok: bool, what: String) -> void:
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures.append(what)


func send(ev: InputEvent) -> void:
	root.push_input(ev)
	await process_frame


func tap_at(pos: Vector2) -> void:
	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	await send(down)
	var up = down.duplicate()
	up.pressed = false
	await send(up)
	await process_frame


func drag(from: Vector2, to: Vector2) -> void:
	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from
	await send(down)
	var steps = 8
	var last = from
	for i in range(1, steps + 1):
		var p = from.lerp(to, float(i) / steps)
		var mv = InputEventMouseMotion.new()
		mv.position = p
		mv.relative = p - last
		mv.button_mask = MOUSE_BUTTON_MASK_LEFT
		await send(mv)
		last = p
	var up = down.duplicate()
	up.pressed = false
	up.position = to
	await send(up)


func wheel(pos: Vector2, up: bool, times: int) -> void:
	for i in times:
		var ev = InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		ev.pressed = true
		ev.position = pos
		await send(ev)


# Taps a bar button, or opens the Build menu and taps a building in it.
func tap_button(key: String) -> void:
	var btn
	if key == "speed":
		btn = game.speed_btn
	elif key in game.BUILDING_TYPES:
		if not game.build_panel.visible:
			await tap_at(game.build_btn.get_global_rect().get_center())
		btn = game.build_buttons[key]
		if not btn.is_visible_in_tree():   # another tab is open: back to All, as a player would
			game._choose_tab("all")
			await process_frame
		game.build_scroll.ensure_control_visible(btn)   # scrolled into view, as a player would
		await process_frame
		await process_frame
	else:
		btn = game.buttons[key]
	await tap_at(btn.get_global_rect().get_center())


# Taps a button on the distribution screen, scrolled into view first as a player would.
func tap_dist(btn: Control) -> void:
	game.dist_scroll.ensure_control_visible(btn)
	await process_frame
	await process_frame
	await tap_at(btn.get_global_rect().get_center())


func tap_node(p: Vector2i) -> void:
	var sp = game._world_to_screen(game._node_pos(p))
	if game._over_ui(sp) or not Rect2(Vector2.ZERO, game._view_size()).has_point(sp):
		print("note: node ", p, " is off screen at ", sp)
	await tap_at(sp)


func on_screen(p: Vector2i) -> bool:
	var sp = game._world_to_screen(game._node_pos(p))
	if game._over_ui(sp):
		return false
	return Rect2(Vector2(10, game.top_bar_h + 10), game._view_size() - Vector2(20, game.top_bar_h + 108)).has_point(sp)


# A free building spot (with a free door spot) close to `near`, visible on screen.
# If reach_from is a flag, the door must also be reachable by a new road from it.
func free_site(near: Vector2i, need_trees: bool, reach_from = null, type := "") -> Vector2i:
	for r in range(1, 10):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var p = near + Vector2i(dx, dy)
				var f = p + Vector2i(0, 1)
				if not game._in_bounds(p) or not game._in_bounds(f) or not on_screen(f) or not on_screen(p):
					continue
				if game.occ.has(f) or game._build_problem(p, type) != "":
					continue
				if reach_from != null:
					game.occ[p] = "building"   # the building itself will block that tile
					var yard = []
					if type in game.LARGE:
						for d in game.YARD:
							if not game.occ.has(p + d):
								game.occ[p + d] = "yard"
								yard.append(p + d)
					var route = game._find_path(reach_from, f)
					for t in yard:
						game.occ.erase(t)
					var direct = absi(f.x - reach_from.x) + absi(f.y - reach_from.y)
					var blocked = route.is_empty() or route.size() - 1 > maxi(direct * 2, direct + 4)
					game.occ.erase(p)
					if blocked:
						continue
				if need_trees and game._nearest_tree(p, 2) == null:
					continue
				return p
	return Vector2i(-1, -1)


func acceptable_route(from: Vector2i, to: Vector2i, slack := 1) -> bool:
	var route = game._find_path(from, to)
	var direct = absi(to.x - from.x) + absi(to.y - from.y)
	return not route.is_empty() and route.size() - 1 <= maxi(direct * (1 + slack), direct + 4 * slack)


# A forester site near the woodcutter, and the nearest road or flag its door can be joined to,
# the way a player would pick them. Returns [site, join] or [].
func plan_forester(wc: Vector2i) -> Array:
	return plan_site(wc, 2, func(_p): return true, "forester")


# A site within max_d of center that passes need(site), plus the nearest road or flag its
# door can be joined to. Returns [site, join] or [].
func plan_site(center: Vector2i, max_d: int, need: Callable, type := "") -> Array:
	var wc = center
	var tried = []
	for r in range(1, max_d + 3):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var p = wc + Vector2i(dx, dy)
				var f = p + Vector2i(0, 1)
				if p in tried or game._dist(p, wc) > max_d or not game._in_bounds(f) or not on_screen(f) or not on_screen(p):
					continue
				tried.append(p)
				if game.occ.has(f) or game._build_problem(p, type) != "" or not need.call(p):
					continue
				var joins = []
				for q in game.occ:
					if game.occ[q] == "road" or game.occ[q] == "flag":
						joins.append(q)
				joins.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(f)) < Vector2(b).distance_to(Vector2(f)))
				game.occ[p] = "building"
				var yard = []   # a large building's yard is off limits to its road too
				if type in game.LARGE:
					for d in game.YARD:
						if not game.occ.has(p + d):
							game.occ[p + d] = "yard"
							yard.append(p + d)
				var found = null
				for q in joins.slice(0, 40 if type in ["watchtower", "fisher", "woodcutter", "hunter"] else 16):
					if acceptable_route(f, q, 3 if type in ["watchtower", "fisher", "woodcutter", "hunter"] else 1):
						found = q
						break
				game.occ.erase(p)
				for t in yard:
					game.occ.erase(t)
				if found != null:
					return [p, found]
	return []


# The seam of the given ore nearest to `from`.
func nearest_seam(kind: String, from: Vector2i) -> Vector2i:
	var best = from
	var best_d = 999
	for o in game.ores:
		if game.ores[o].type == kind and game._dist(o, from) < best_d:
			best = o
			best_d = game._dist(o, from)
	return best


func seams_near(kind: String, q: Vector2i) -> bool:
	var list = []
	for o in game.ores:
		if game.ores[o].type == kind:
			list.append(o)
	return game._nearest(list, q, game.MINE_RADIUS) != null


func nearest_water(from: Vector2i, own := false) -> Vector2i:
	var best = from
	var best_d = 999
	for w in game.water:
		if game._dist(w, from) < best_d and (game.owned.has(w) or not own):
			best = w
			best_d = game._dist(w, from)
	return best


func trees_near(p: Vector2i, r: int) -> int:
	var n = 0
	for t in game.trees:
		if game._dist(t, p) <= r:
			n += 1
	return n


# Trees in the hunter's range that no woodcutter can reach (so they won't be felled).
func wild_trees_near(p: Vector2i, own := true) -> int:
	var n = 0
	for t in game.trees:
		if game._dist(t, p) > game.HUNT_RADIUS or (own and not game.owned.has(t)):
			continue
		var safe = true
		for id in game.buildings:
			var b = game.buildings[id]
			if b.type == "woodcutter" and game._dist(t, b.pos) <= game.WOOD_RADIUS:
				safe = false
		if safe:
			n += 1
	return n


func shot(name: String) -> void:
	await process_frame
	await process_frame
	var img = root.get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("shot ", name)


func wait_game(seconds: float) -> void:
	await create_timer(seconds, true, false, false).timeout


# Free tiles around a farm site where fields could go.
func farm_room(q: Vector2i) -> int:
	var n = 0
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			var t = q + Vector2i(dx, dy)
			if game._in_bounds(t) and not game.occ.has(t) and not game.wastes.has(t) and t != q + Vector2i(0, 1):
				n += 1
	return n


# Puts flags along every long road, every third tile, so more carriers share it (the way a
# player speeds up a busy road). Centres the view on each spot before tapping it.
func flag_long_roads() -> void:
	await tap_button("flag")
	var done = true
	var tried = {}
	for pass_n in 24:
		done = true
		for r in game.roads:
			var p: Vector2i = r.path[r.path.size() / 2]
			if r.path.size() >= 6 and not tried.has(p):
				tried[p] = true
				game.cam.position = game._node_pos(p)
				game._clamp_cam()
				await process_frame
				await tap_node(p)
				done = false
				break
		if done:
			break


# Keeps later buildings off the farm's fields, the way a player leaves it room to grow.
func clear_of_farm(q: Vector2i) -> bool:
	var farm = building("farm")
	return farm.is_empty() or game._dist(q, farm.pos) > 3


# Taps a tile twice in Remove mode (centring the view on it first).
func remove_at(p: Vector2i) -> void:
	game.cam.position = game._node_pos(p)
	game._clamp_cam()
	await process_frame
	await tap_node(p)
	await tap_node(p)


# Every road joins two flags that list it, and every good is heading to a real building.
func network_ok() -> bool:
	for r in game.roads:
		if not game.flags.has(r.a) or not game.flags.has(r.b):
			return false
		if not r.id in game.flags[r.a].roads or not r.id in game.flags[r.b].roads:
			return false
		if r.hand != null and not game.buildings.has(r.hand.dest):
			return false
	for fp in game.flags:
		for rid in game.flags[fp].roads:
			if rid >= game.roads.size():
				return false
		for g in game.flags[fp].goods:
			if not game.buildings.has(g.dest):
				return false
	for id in game.buildings:
		if not game.flags.has(game.buildings[id].flag):
			return false
	return true


func status() -> String:
	var hq = game.buildings[game.hq_id]
	var s = "HQ logs=%d planks=%d trees=%d saplings=%d roads=%d flags=%d |" % [
		hq.stock.get("log", 0), hq.stock.get("plank", 0), game.trees.size(),
		game.saplings.size(), game.roads.size(), game.flags.size()]
	for id in game.buildings:
		var b = game.buildings[id]
		if not b.hq:
			s += " %s built=%s %s;" % [b.type, b.built, b.status]
	return s


func building(type: String) -> Dictionary:
	for id in game.buildings:
		if game.buildings[id].type == type:
			return game.buildings[id]
	return {}


func _run() -> void:
	await process_frame
	await process_frame
	await shot("01_start")
	var hq = game.buildings[game.hq_id]
	var hq_flag: Vector2i = hq.flag
	# The map is 64 x 64 with the castle near the middle, and a save says how big its map is;
	# a save from before (no size) rebuilds the old 40 x 40 map round the old castle tile.
	check(game.GW == 64 and game.GH == 64 and hq.pos == game.HQ_POS and absi(hq.pos.x - 32) <= 2, "the map is 64 x 64, the castle in the middle")
	check(game._save_data().get("size", 0) == 64, "a save records the map's size")
	var old_map = load("res://game.gd").new()
	old_map._set_map_size(old_map.OLD_MAP_SIZE)
	check(old_map.GW == 40 and old_map.GH == 40 and old_map.HQ_POS == Vector2i(20, 17) and old_map.SEAMS == 6, "an old save keeps its 40 x 40 map")
	old_map.free()

	# 1. Woodcutter in the nearest forest, with a road from the HQ.
	await tap_button("woodcutter")
	var wc = free_site(hq.pos + Vector2i(0, 5), true, hq_flag)
	await tap_node(wc)
	check(building("woodcutter").size() > 0, "woodcutter placed at %s" % wc)
	check(game.sel_building == building("woodcutter").get("id", -2), "a new woodcutter shows its working area")
	await tap_button("road")
	await tap_node(hq_flag)
	await tap_node(wc + Vector2i(0, 1))
	check(game.roads.size() == 1, "road from HQ to woodcutter")
	if game.roads.is_empty():
		finish()
		return

	# 2. Split that road with a flag in the middle.
	var road0: Array = game.roads[0].path
	var flags_before = game.flags.size()
	if road0.size() >= 3:
		await tap_button("flag")
		await tap_node(road0[road0.size() / 2])
		check(game.roads.size() == 2 and game.flags.size() == flags_before + 1, "flag splits the road in two")
	else:
		print("note: road too short to split (%d tiles)" % road0.size())

	# 3. Forester next to the woodcutter, joined to the nearest point on the existing road
	#    (tapping a road in Road mode puts a flag there).
	await tap_button("forester")
	var plan = plan_forester(wc)
	check(not plan.is_empty(), "found a forester site that a road can join")
	if plan.is_empty():
		finish()
		return
	var fo: Vector2i = plan[0]
	var join: Vector2i = plan[1]
	await tap_node(fo)
	check(building("forester").size() > 0, "forester placed at %s" % fo)
	var fo_flag = fo + Vector2i(0, 1)
	var roads_before = game.roads.size()
	var joined_road = game.occ.get(join) == "road"
	await tap_button("road")
	await tap_node(fo_flag)
	await tap_node(join)
	check(game.flags.has(join) and game.roads.size() == roads_before + (2 if joined_road else 1), "road from forester joins the network at %s" % join)
	print("note: forester flag %s, join %s, game says: %s" % [fo_flag, join, game.msg])
	var roads_after_forester = game.roads.size()

	# 4. Sawmill beside the HQ.
	await tap_button("sawmill")
	var sm = free_site(hq.pos + Vector2i(-3, 0), false, hq_flag, "sawmill")
	check(sm.x >= 0, "found a sawmill site reachable from the HQ")
	if sm.x < 0:
		finish()
		return
	await tap_node(sm)
	await tap_button("road")
	await tap_node(hq_flag)
	await tap_node(sm + Vector2i(0, 1))
	check(game.roads.size() == roads_after_forester + 1, "road from HQ to sawmill")
	await shot("02_built")

	# 4a. A watchtower towards the rocky wastes while the way is still clear: you can only
	#     build on your own land, and towers make more of it.
	var first_seam = nearest_seam("coal", hq.pos)
	check(not game.owned.has(first_seam) and game._build_problem(first_seam + Vector2i(0, -1), "coalmine").begins_with("Outside"), "the wastes start outside your land")
	var tower0 = await place_tower(first_seam)
	check(tower0.x >= 0, "a watchtower goes up towards the wastes")
	# If trees wall in the land it will give, a woodcutter beside it clears the way.
	if tower0.x >= 0 and boxed_in(tower0, first_seam):
		var cutter = await place_joined("woodcutter", tower0, 5, func(q): return game._nearest_tree(q, 2) != null)
		print("note: the way past %s is walled in by trees; woodcutter at %s" % [tower0, cutter])

	# 4b. The food and stone chain: quarry by the rocks, then well, farm, mill and bakery,
	#     each joined to the road network. Zoom out a little first to see more of the map.
	await wheel(Vector2(270, 480), false, 4)
	var hq_tile: Vector2i = hq.pos
	# Fields block roads, so keep the farm off the way to the rocky wastes.
	var farm_off = Vector2i(5, -3)
	var to_seam = nearest_seam("coal", hq_tile) - hq_tile
	if signi(to_seam.x) == signi(farm_off.x) and signi(to_seam.y) == signi(farm_off.y):
		farm_off = -farm_off
	var chain = [
		["quarry", hq_tile + Vector2i(0, -5), 4, func(q): return game._nearest(game.rocks.keys(), q, game.QUARRY_RADIUS - 1) != null],
		["well", hq_tile + Vector2i(4, 0), 4, func(_q): return true],
		["farm", hq_tile + farm_off, 5, func(q): return farm_room(q) >= 12],   # room to spare: roads come later
		["mill", hq_tile + Vector2i(-4, -2), 5, func(q): return clear_of_farm(q)],
		["bakery", hq_tile + Vector2i(4, 3), 5, func(q): return clear_of_farm(q)],
		# The metal chain: smelter and toolmaker by the HQ (the mines come once watchtowers
		# reach the wastes). With 12 tools to start with, the last buildings wait for the toolmaker's.
		["smelter", hq_tile + Vector2i(-3, 4), 5, func(q): return clear_of_farm(q)],
		["toolmaker", hq_tile + Vector2i(3, -4), 5, func(q): return clear_of_farm(q)],
		["smokehouse", hq_tile + Vector2i(-4, 3), 9, func(q): return clear_of_farm(q)],
		# Pigs for steady meat: a pig farm on wheat and water, and a butcher.
		["pigfarm", hq_tile + Vector2i(5, 5), 9, func(q): return clear_of_farm(q)],
		["butcher", hq_tile + Vector2i(1, 6), 9, func(q): return clear_of_farm(q)],
		# Beer, and an inn in among the buildings by the HQ to serve it with bread.
		["brewery", hq_tile + Vector2i(-6, 0), 9, func(q): return clear_of_farm(q)],
		["inn", hq_tile + Vector2i(1, 2), 9, func(q): return clear_of_farm(q)],
	]
	for c in chain:
		await place_joined(c[0], c[1], c[2], c[3])
	game.cam.zoom = Vector2(1.815, 1.815)
	var flags_before_split = game.flags.size()
	await flag_long_roads()
	check(game.flags.size() > flags_before_split, "flags split the long roads (%d more)" % (game.flags.size() - flags_before_split))
	game.cam.position = game._node_pos(hq_tile + Vector2i(0, 3))
	game._clamp_cam()
	await shot("02b_food_chain")

	# Speed x6.
	await tap_button("speed")
	await tap_button("speed")

	await wait_game(45.0)
	print("t=45s  ", status())
	check(building("woodcutter").get("built", false) and building("forester").get("built", false) and building("sawmill").get("built", false), "all three buildings finished")
	await shot("03_running")

	# 4d. Outside the land nothing can be built; watchtowers push it out to the rocky wastes,
	#     then a mine goes on each seam.
	var far = first_seam
	for kind in ["coal", "iron"]:
		var mine_type = kind + "mine"
		var need = func(q): return seams_near(kind, q)
		# The nearest seam first; if forest or water bars the way, the next one.
		var seams = game.ores.keys().filter(func(o): return game.ores[o].type == kind)
		seams.sort_custom(func(a, b): return game._dist(a, hq_tile) < game._dist(b, hq_tile))
		var reached = Vector2i(-1, -1)
		for seam in seams.slice(0, 3):
			if await expand_to(seam, mine_type, need):
				reached = seam
				break
		check(reached.x >= 0, "watchtowers reached a %s seam" % kind)
		if reached.x >= 0:
			await place_joined(mine_type, reached, 3, need)
	# The fisher, by the nearest pond, with a watchtower first if none is on your land.
	var pond = nearest_water(hq_tile, true)   # water on your land, if there is any
	if pond == hq_tile:
		pond = nearest_water(hq_tile)
	var fish_ok = func(q): return game.water.keys().any(func(w): return game.owned.has(w) and game._dist(w, q) < game.FISH_RADIUS) and clear_of_farm(q)
	if not await expand_to(pond, "fisher", fish_ok, 4):   # the fisher's own search grows the land if need be
		print("note: watchtowers did not reach the pond at %s" % pond)
	var shore = pond
	var shore_d = 999
	for t in game.owned:
		if game._build_problem(t, "fisher") == "" and fish_ok.call(t) and game._dist(t, hq_tile) < shore_d:
			shore = t
			shore_d = game._dist(t, hq_tile)
	await place_joined("fisher", shore, 4, fish_ok)
	# The hunter, in the wildest forest on your land.
	# Trees no woodcutter can reach, so the forest is still there once the hunter moves in.
	var hunt_ok = func(q): return wild_trees_near(q) >= game.HUNT_MIN_TREES + 1 and clear_of_farm(q)
	# No forest on your land: a watchtower towards the nearest thick one.
	if not game.owned.keys().any(func(t): return game._build_problem(t, "hunter") == "" and hunt_ok.call(t)):
		var thick = hq_tile
		var best = 9999
		for t in game.trees:
			t = t + Vector2i(0, 1)   # an open tile in among the trees
			if game._in_bounds(t) and not game.occ.has(t) and game._dist(t, hq_tile) < best \
					and wild_trees_near(t, false) >= game.HUNT_MIN_TREES + 4:
				thick = t
				best = game._dist(t, hq_tile)
		if not await expand_to(thick, "hunter", hunt_ok, 4):
			print("note: watchtowers did not reach the forest at %s" % thick)
	var wilds = []
	for t in game.owned:
		if game._build_problem(t, "hunter") == "" and hunt_ok.call(t):
			wilds.append([wild_trees_near(t), t])
	wilds.sort_custom(func(a, b): return a[0] > b[0])
	var hunt_at = hq_tile
	for w in wilds.slice(0, 20):
		game.cam.zoom = Vector2(1.2, 1.2)
		game.cam.position = game._node_pos(w[1])
		game._clamp_cam()
		await process_frame
		if not plan_site(w[1], 0, hunt_ok, "hunter").is_empty():
			hunt_at = w[1]
			break
	await place_joined("hunter", hunt_at, 0, hunt_ok)
	game.cam.zoom = Vector2(0.9, 0.9)
	game.cam.position = game._node_pos((far + hq_tile) / 2)
	game._clamp_cam()
	await shot("02c_land")
	game.cam.zoom = Vector2(1.815, 1.815)
	game.cam.position = game._node_pos(wc)
	game._clamp_cam()


	# 4b. Tapping a building shows the area it works; tapping it again hides it.
	await tap_button("road")
	await tap_node(wc)
	await process_frame
	check(game.sel_building == building("woodcutter").id and game.info_panel.visible and game.info_title.text == "Woodcutter",
		"tapping the woodcutter selects it and opens its card (%s)" % game.info_title.text)
	await shot("03b_woodcutter_area")
	await tap_node(fo)
	check(game.sel_building == building("forester").id and game.roads.size() >= roads_after_forester, "tapping the forester selects it instead")
	await shot("03c_forester_area")
	await tap_node(fo)
	await process_frame
	check(game.sel_building == -1 and not game.info_panel.visible, "tapping it again hides the area and the card")

	# 5. Pan and zoom with the mouse.
	var cam_before: Vector2 = game.cam.position
	await drag(Vector2(270, 500), Vector2(150, 380))
	check(game.cam.position.distance_to(cam_before) > 50.0, "dragging pans the map (moved %.0f px)" % game.cam.position.distance_to(cam_before))
	var zoom_before: float = game.cam.zoom.x
	await wheel(Vector2(270, 480), false, 6)
	check(game.cam.zoom.x < zoom_before, "scrolling zooms out (%.2f -> %.2f)" % [zoom_before, game.cam.zoom.x])
	await shot("04_zoomed_out")
	var tapped_flags = game.flags.size()
	await tap_button("flag")
	await drag(Vector2(270, 500), Vector2(300, 520))
	check(game.flags.size() == tapped_flags, "a drag does not place anything")

	# 6. Let the economy run: saplings get planted and grow, the woodcutter keeps chopping.
	await wait_game(300.0)
	print("t=345s ", status())
	print("note: the farm has %d fields" % game.fields.keys().filter(func(f): return game._dist(f, building("farm").pos) <= game.FARM_RADIUS).size())
	var grown_near = 0
	for t in game.trees:
		if game._dist(t, building("forester").pos) <= game.FOREST_RADIUS:
			grown_near += 1
	check(game.saplings.size() > 0 or grown_near > 0, "forester planted trees (%d saplings, %d trees in range)" % [game.saplings.size(), grown_near])
	var wc_b = building("woodcutter")
	var regrowing = 0
	for sp in game.saplings:
		if game._dist(sp, wc_b.pos) <= game.WOOD_RADIUS:
			regrowing += 1
	check(wc_b.status != "no trees" or regrowing > 0, "woodcutter has trees, or saplings growing, after 345s (%s, %d saplings)" % [wc_b.status, regrowing])
	print("produced: ", game.produced)
	for g in ["water", "wheat", "flour", "bread", "stone", "fish", "meat", "rations", "coal", "ironore", "iron", "tools", "pig", "beer"]:
		check(game.produced.get(g, 0) > 0, "%s was produced (%d)" % [g, game.produced.get(g, 0)])
	var butchered = game.produced.get("butchered", 0)
	check(butchered > 0 and butchered % 2 == 0, "the butcher made two meat from each pig (%d meat)" % butchered)
	var idle = []
	for id in game.buildings:
		if not game.buildings[id].hq and not game.buildings[id].get("worker", false):
			idle.append(game.buildings[id].type)
	check(idle.is_empty(), "every building got a worker with a tool (waiting: %s)" % [idle])
	# Balance: short of tools, the quarry is served before a pig farm; and a mine keeps digging
	# past its usual stock while the goal asks for its ore, but rests once it doesn't.
	var quarry_b = building("quarry")
	var pig_b = building("pigfarm")
	if not quarry_b.is_empty() and not pig_b.is_empty():
		check(game._dist_rank("tools", quarry_b) < game._dist_rank("tools", pig_b), "short of tools, the quarry gets one before the pig farm")
	var cm = building("coalmine")
	var coal_goal = -1
	for i in game.GOALS.size():
		if game.GOALS[i][0] == "make" and game.GOALS[i][1] == "coal":
			coal_goal = i
	if not cm.is_empty() and coal_goal >= 0:
		var saved = [game.goal_idx, hq.stock.get("coal", 0), cm.out.duplicate(), cm.food, cm.stock.duplicate(), cm.status, cm.timer]
		cm.out = []
		hq.stock.coal = game.MINE_STOCK + 5
		game.goal_idx = coal_goal
		game._tick_mine(cm, 0.0)
		var on_goal = cm.status
		game.goal_idx = coal_goal + 1
		game._tick_mine(cm, 0.0)
		var after_goal = cm.status
		game.goal_idx = saved[0]
		hq.stock.coal = saved[1]
		cm.out = saved[2]
		cm.food = saved[3]
		cm.stock = saved[4]
		cm.status = saved[5]
		cm.timer = saved[6]
		if on_goal == "no ore":
			print("note: the coal mine's seams are dug out, so its stock rule wasn't checked")
		else:
			check(on_goal != "resting" and after_goal == "resting",
				"a coal mine digs on past %d coal for the coal goal, then rests (%s, %s)" % [game.MINE_STOCK, on_goal, after_goal])
	await check_inn(hq)
	await check_highlands(hq)
	await check_river(hq)
	await check_guildhall(hq)
	await check_stores(hq)
	var mine = building("coalmine")
	if not mine.is_empty():
		game.cam.position = game._node_pos(mine.pos)
		game._clamp_cam()
		await shot("05b_mines")
	await wheel(Vector2(270, 480), true, 6)
	game.cam.position = game._node_pos(building("forester").pos)
	game._clamp_cam()
	await shot("05_forest")

	# 6b. Distribution: the HQ's card opens it. Tapping a building moves it up the queue for a
	#     good and goods follow the new order; one can be turned off; the order is saved.
	await tap_button("road")
	game.cam.position = game._node_pos(hq.pos)
	game._clamp_cam()
	await process_frame
	await tap_node(hq.pos)
	await process_frame
	check(game.info_panel.visible and game.info_title.text == "Headquarters" and game.info_dist.is_visible_in_tree(),
		"the HQ's card has a Distribution button")
	await tap_at(game.info_dist.get_global_rect().get_center())
	await process_frame
	check(game.dist_panel.visible and not game.info_panel.visible, "the Distribution button opens the distribution screen")
	check(game.dist_order.has("bread") and game.dist_order.has("log") and game.dist_order.has("plank")
		and game.dist_order.bread.map(func(e): return e[0]) == ["quarry", "coalmine", "ironmine", "granitequarry", "goldmine", "inn"],
		"bread, logs and planks are shared out; bread goes to the quarry first and the inn last by default (%s)" % [game.dist_order.get("bread")])
	check(game.dist_order.has("wheat") and game.dist_order.wheat.map(func(e): return e[0]) == ["mill", "pigfarm", "brewery"]
		and game.dist_order.has("water") and game.dist_order.water.map(func(e): return e[0]) == ["bakery", "pigfarm", "brewery"]
		and not game.dist_order.has("beer"),
		"wheat and water go to the brewery after bread and pigs; beer only to the inn (%s, %s)" % [game.dist_order.get("wheat"), game.dist_order.get("water")])
	var eaters = ["quarry", "coalmine", "ironmine"].map(func(t): return building(t))
	if eaters.any(func(b): return b.is_empty()):
		check(false, "found a quarry and both mines to share bread between")
	else:
		# Tap the iron mine's board until it is first in the queue for bread.
		for i in 3:
			var at = game.dist_order.bread.map(func(e): return e[0]).find("ironmine")
			if at > 0:
				await tap_dist(game.dist_cells.bread[at][0])
		check(game.dist_order.bread[0][0] == "ironmine" and game.dist_cells.bread.size() == 6,
			"tapping the iron mine moves it to the front for bread (%s)" % [game.dist_order.bread])
		await shot("06b_distribution")
		# All three want bread and have none: new bread goes to the iron mine, wherever it is.
		var saved_req = eaters.map(func(b): return b.req.get("bread", 0))
		var saved_stock = eaters.map(func(b): return b.stock.get("bread", 0))
		var saved_in = eaters.map(func(b): return b.incoming.get("bread", 0))
		for b in eaters:
			b.req.bread = maxi(b.req.get("bread", 0), 1)
			b.stock.bread = 0
			b.incoming.bread = 0
		var dest = game._pick_consumer("bread", hq_flag)
		check(dest != null and dest.get("type") == "ironmine", "new bread goes to the iron mine first (to %s)" % (dest.get("type") if dest else "nowhere"))
		# Stores send their last loaf to the iron mine too (or keep it for it while its road is busy).
		var stores = game._stores()
		var held_bread = stores.map(func(st): return st.stock.get("bread", 0))
		for st in stores:
			st.stock.bread = 0
		hq.stock.bread = 1
		game._dispatch_from_hq()
		var sent = 1 - hq.stock.bread
		check(eaters[0].incoming.bread == 0 and eaters[1].incoming.bread == 0 and eaters[2].incoming.bread == sent,
			"the HQ sends bread to the iron mine before the quarry and coal mine (sent %d)" % sent)
		for i in stores.size():
			stores[i].stock.bread = held_bread[i] - (sent if stores[i].hq else 0)
		for i in 3:
			eaters[i].req.bread = saved_req[i]
			eaters[i].stock.bread = saved_stock[i]
			eaters[i].incoming.bread += saved_in[i]   # plus any just sent
		# Turned off: none goes to the iron mine; the quarry is next.
		await tap_dist(game.dist_cells.bread[0][1])
		check(game.dist_order.bread[0] == ["ironmine", false], "the On button turns the iron mine off for bread")
		saved_stock = eaters.map(func(b): return b.stock.get("bread", 0))
		saved_in = eaters.map(func(b): return b.incoming.get("bread", 0))
		for b in eaters:
			b.req.bread = maxi(b.req.get("bread", 0), 1)
			b.stock.bread = 0
			b.incoming.bread = 0
		dest = game._pick_consumer("bread", hq_flag)
		check(dest != null and dest.get("type") == "quarry", "with the iron mine off, bread goes to the quarry (to %s)" % (dest.get("type") if dest else "nowhere"))
		for i in 3:
			eaters[i].req.bread = saved_req[i]
			eaters[i].stock.bread = saved_stock[i]
			eaters[i].incoming.bread = saved_in[i]
		await shot("06c_distribution_off")
		await tap_dist(game.dist_cells.bread[0][1])
		# Saved and loaded: the order and the off switches come back; an old save gets the defaults.
		game._dist_toggle("log", "smokehouse")
		var want = str(game.dist_order)
		var d = bytes_to_var(var_to_bytes(game._save_data()))   # as written to and read from the file
		game._dist_setup({})
		check(game.dist_order.bread[0][0] == "quarry" and game.dist_order.log.all(func(e): return e[1]),
			"a save from before distribution loads with the default order")
		game._dist_setup(d.get("dist", {}))
		check(str(game.dist_order) == want and game.dist_order.bread[0] == ["ironmine", true]
			and not game.dist_order.log.filter(func(e): return e[0] == "smokehouse")[0][1],
			"the distribution order and off switches are saved and loaded (%s)" % [game.dist_order])
		game._dist_toggle("log", "smokehouse")
	await tap_button("road")
	check(not game.dist_panel.visible, "a bar button closes the distribution screen")
	# 6c. Trading: a market, a merchant made to call at once (a test hook), and a deal taken
	#     by tapping him and then a Trade button on the card.
	await trade_with_merchant(hq)

	# 7. Removing things: two taps each. A building (its flag stays), a road, a flag with its
	#    building, a flag between two roads (they join up), and the HQ (refused). Then the economy keeps running without errors.
	await tap_button("remove")
	var bakery = building("bakery")
	if not bakery.is_empty():
		var n_before = game.buildings.size()
		await remove_at(bakery.pos)
		check(game.buildings.size() == n_before - 1 and game.flags.has(bakery.flag), "removing the bakery keeps its flag")
	var target_road = null
	for r in game.roads:
		if r.path.size() >= 3 and r.a != hq_flag and r.b != hq_flag:
			target_road = r
	if target_road != null:
		var roads_n = game.roads.size()
		await remove_at(target_road.path[1])
		check(game.roads.size() == roads_n - 1, "removing a road")
	var well = building("well")
	if not well.is_empty():
		var n_before = game.buildings.size()
		await remove_at(well.flag)
		check(not game.flags.has(well.flag) and game.buildings.size() == n_before - 1, "removing a flag removes its building")
	var mid_flag = null
	for fp in game.flags:
		if game._can_merge_at(fp):
			mid_flag = fp
			break
	if mid_flag != null:
		var ends = []
		for rid in game.flags[mid_flag].roads:
			ends.append(game._far_end(game.roads[rid], mid_flag))
		var roads_n = game.roads.size()
		await remove_at(mid_flag)
		var joined = game.roads.any(func(r): return (r.a == ends[0] and r.b == ends[1]) or (r.a == ends[1] and r.b == ends[0]))
		check(not game.flags.has(mid_flag) and game.roads.size() == roads_n - 1 and joined
			and game.occ.get(mid_flag) == "road", "removing a flag between two roads joins them into one")
	else:
		check(false, "found a flag between two roads to remove")
	var n_before_hq = game.buildings.size()
	await remove_at(hq.pos)
	check(game.buildings.size() == n_before_hq and game.buildings.has(game.hq_id), "the HQ can't be removed")
	await tap_button("road")
	await wait_game(40.0)
	check(network_ok(), "roads, flags and goods are consistent after removals")
	print("t=385s ", status())
	await shot("06_after_removal")
	finish()


# The brewery and the inn: beer is brewed (resting at its stock unless the goal asks for beer),
# the inn serves rounds of bread and beer, the buildings round it work a quarter faster while
# it does and at the usual pace when it stops, its card says so, and a save keeps it.
func check_inn(hq: Dictionary) -> void:
	var inn = building("inn")
	var brew = building("brewery")
	check(not inn.is_empty() and inn.built and not brew.is_empty() and brew.built, "the brewery and the inn were built")
	if inn.is_empty() or brew.is_empty():
		return
	var near = game._inn_reach(inn)
	check(inn.get("served", 0) > 0, "the inn served rounds of bread and beer (%d, now %s, cheering %d buildings)" % [inn.get("served", 0), inn.status, near.size()])
	# Brewery stock rule.
	var beer_goal = -1
	for i in game.GOALS.size():
		if game.GOALS[i][0] == "make" and game.GOALS[i][1] == "beer":
			beer_goal = i
	check(beer_goal >= 0 and game.GOALS[beer_goal + 1][1] == "inn" and game.KING_GOALS.size() == game.GOALS.size(),
		"the inn goal follows the beer goal, and every goal has a King line")
	var saved = [game.goal_idx, hq.stock.get("beer", 0), brew.status]
	hq.stock.beer = game.MAKE_STOCK.brewery + 5
	game.goal_idx = beer_goal
	game._tick_workshop(brew, 0.0)
	var on_goal = brew.status
	game.goal_idx = beer_goal + 1
	game._tick_workshop(brew, 0.0)
	var after_goal = brew.status
	game.goal_idx = saved[0]
	hq.stock.beer = saved[1]
	brew.status = saved[2]
	check(on_goal != "store full" and after_goal == "store full",
		"the brewery brews past %d beer for the beer goal, then rests (%s, %s)" % [game.MAKE_STOCK.brewery, on_goal, after_goal])
	# The boost, wired into a work timer: the sawmill, with an inn serving beside it and then
	# with the inn run dry. All in one go, then everything is put back.
	var sm = building("sawmill")
	var keep_sm = [sm.stock.duplicate(), sm.out.duplicate(), sm.timer, sm.status, sm.req.duplicate()]
	var keep_inn = [inn.pos, inn.get("cheer", 0.0), inn.stock.duplicate(), inn.status, inn.get("served", 0), inn.req.duplicate()]
	var rates = []
	for cheer in [10.0, 0.0]:
		inn.pos = sm.pos + Vector2i(game.INN_RADIUS, -game.INN_RADIUS)   # the far corner of its area
		inn.cheer = cheer
		inn.stock = {}
		sm.stock = {"log": 3}
		sm.out = []
		sm.timer = 0.0
		game._update_buildings(1.0)
		rates.append(sm.timer)
	inn.pos = keep_inn[0]
	var off_by_one = game._cheer_rate(sm)
	inn.cheer = keep_inn[1]
	inn.stock = keep_inn[2]
	inn.status = keep_inn[3]
	inn.served = keep_inn[4]
	inn.req = keep_inn[5]
	sm.stock = keep_sm[0]
	sm.out = keep_sm[1]
	sm.timer = keep_sm[2]
	sm.status = keep_sm[3]
	sm.req = keep_sm[4]
	game.cheer_inns = []
	check(absf(rates[0] - game.CHEER_RATE) < 0.001 and absf(rates[1] - 1.0) < 0.001,
		"a building in a serving inn's area works %.2fx as fast, and at the usual pace once it runs dry (%.3f s, %.3f s)" % [game.CHEER_RATE, rates[0], rates[1]])
	var far_b = null
	for id in game.buildings:
		var o = game.buildings[id]
		if o.built and not o.hq and not o.type in game.NOT_CHEERED and not near.has(o):
			far_b = o
			break
	game.cheer_inns = [inn]
	check(far_b != null and game._cheer_rate(far_b) == 1.0 and near.all(func(o): return game._cheer_rate(o) == game.CHEER_RATE),
		"only buildings inside the inn's area are cheered (%d inside)" % near.size())
	game.cheer_inns = []
	# Saved and loaded with its round and what it has in.
	var d = bytes_to_var(var_to_bytes(game._save_data()))
	var back = d.buildings[inn.id]
	check(back.get("cheer", -1.0) == inn.get("cheer", 0.0) and back.stock == inn.stock and back.get("served", 0) == inn.get("served", 0),
		"the inn's round and its bread and beer are saved and loaded")
	# Its card: the area, how many it cheers, bread and beer in. Then a look at the drinkers.
	game.cam.zoom = Vector2(1.815, 1.815)
	game.cam.position = game._node_pos(inn.pos) + Vector2(0, 40)
	game._clamp_cam()
	await process_frame
	await tap_button("road")
	await tap_node(inn.pos)
	await process_frame
	check(game.sel_building == inn.id and game.info_panel.visible and game.info_title.text == "Inn"
		and (game.info_state.text.begins_with("Cheering") or game.info_state.text.begins_with("Needs")),
		"tapping the inn shows its area and card (%s)" % game.info_state.text)
	await shot("05c_inn")
	await tap_node(inn.pos)
	await process_frame


# The highlands: hills with mountains in a corner of the map; nothing goes on a mountain and
# roads go round them; the granite pit, gold mine and sheep farm only on the hills; a good
# joins the stock bar when the stores first hold it, stays, and is saved; and each highland
# building makes its good (tried on stand-ins, with everything put back after).
func check_highlands(hq: Dictionary) -> void:
	var mtiles = []
	for m in game.mountains:
		mtiles.append_array(m.tiles)
	check(game.hills.size() > 60 and game.mountains.size() >= 3
		and mtiles.all(func(t): return game.occ.get(t, "") == "mountain" and game.hills.has(t))
		and game._dist(game.HQ_POS, game.hills.keys()[0]) > 6,
		"the highlands: %d hill tiles and %d mountains, away from the castle" % [game.hills.size(), game.mountains.size()])
	var gold = game.ores.keys().filter(func(o): return game.ores[o].type == "gold")
	var granite = game.ores.keys().filter(func(o): return game.ores[o].type == "granite")
	check(not gold.is_empty() and not granite.is_empty() and (gold + granite).all(func(o): return game.hills.has(o)),
		"gold and granite seams lie on the hills (%d, %d)" % [gold.size(), granite.size()])
	# A mountain: nothing built on it, and a road between its sides goes round.
	var m: Vector2i = game.mountains[0].tiles[0]
	check(game._build_problem(m, "woodcutter") == "Nothing can be built on a mountain", "nothing can be built on a mountain")
	var keep_owned = game.owned.duplicate()
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			if game._in_bounds(m + Vector2i(dx, dy)):
				game.owned[m + Vector2i(dx, dy)] = true
	var ends = []
	for dx in [-1, 1]:
		var q = m
		while game.occ.has(q) and game._in_bounds(q + Vector2i(dx, 0)):
			q += Vector2i(dx, 0)
		ends.append(q)
	var path = game._find_path(ends[0], ends[1]) if ends.all(func(q): return not game.occ.has(q)) else []
	game.owned = keep_owned
	check(not path.is_empty() and path.all(func(q): return game.occ.get(q, "") != "mountain"),
		"a road across a mountain goes round it (%d steps from %s to %s)" % [path.size(), ends[0], ends[1]])
	# Hill-only buildings.
	var low = Vector2i(-1, -1)
	for q in game.owned:
		if not game.hills.has(q) and game._build_problem(q, "woodcutter") == "":
			low = q
			break
	check(low.x >= 0 and game._build_problem(low, "goldmine").contains("highland hills")
		and game._build_problem(low, "sheepfarm").contains("highland hills"),
		"the gold mine and sheep farm go only on the hills (%s)" % game._build_problem(low, "goldmine"))
	# The stock bar: coins have never been in the stores, so they are not shown; a coin in
	# the HQ brings them in, and they stay when it is spent, and the bar remembers in a save.
	var had_coins = game.seen.has("coins")
	check(not had_coins and not game.stock_cells.coins.visible and game.stock_cells.plank.visible,
		"goods never held are left out of the stock bar")
	hq.stock.coins = 1
	game._update_hud()
	await process_frame
	var shown_with = game.stock_cells.coins.visible
	hq.stock.erase("coins")
	game._update_hud()
	await process_frame
	check(shown_with and game.stock_cells.coins.visible and game.seen.has("coins"),
		"a good joins the stock bar when first held, and stays")
	var d = bytes_to_var(var_to_bytes(game._save_data()))
	check(d.get("seen", {}).has("coins") and d.get("hills", {}).size() == game.hills.size()
		and d.get("mountains", []).size() == game.mountains.size(),
		"the stock bar's goods, the hills and the mountains are saved")
	await shot("06d_stock_bar")
	# Each highland building makes its good: stand-ins, not on the map.
	var keep_produced = game.produced.duplicate()
	var keep_goal = game.goal_idx
	var made = {}
	for t in ["granitequarry", "goldmine", "mint", "weaver", "sheepfarm"]:
		var b = {"id": -100, "type": t, "pos": Vector2i(-9, -9), "flag": Vector2i(-9, -8), "out": [], "timer": 0.0,
			"timer2": 0.0, "food": 0, "status": "", "req": {}, "incoming": {}, "stock": {}, "have": {}, "built": true, "hq": false}
		var seam = null
		match t:
			"granitequarry", "goldmine":
				seam = (granite if t == "granitequarry" else gold)[0]
				b.pos = seam + Vector2i(1, 0)
				b.stock = {"bread": 1}
				var left = game.ores[seam].left
				var was_owned = game.owned.has(seam)
				game.owned[seam] = true   # mines only dig your own land
				game._tick_mine(b, game.MINE_TIME + 0.1)
				game.ores[seam].left = left
				game.occ[seam] = "ore"
				if not was_owned:
					game.owned.erase(seam)
			"mint":
				b.stock = {"goldore": 1, "coal": 1}
				game._tick_workshop(b, game.RECIPES.mint.time + 0.1)
			"weaver":
				b.stock = {"wool": 2}
				game._tick_workshop(b, game.RECIPES.weaver.time + 0.1)
			"sheepfarm":
				for q in game.hills:
					if game._pasture({"pos": q}).size() >= game.SHEEP_PASTURE + 4:
						b.pos = q
						break
				game._tick_sheepfarm(b, game.WOOL_TIME + 0.1)
				game.pastures.erase(-100)
		made[t] = b.out
	game.produced = keep_produced
	game.goal_idx = keep_goal
	check(made.granitequarry == ["granite"] and made.goldmine == ["goldore"] and made.mint == ["coins", "coins"]
		and made.weaver == ["cloth"] and made.sheepfarm == ["wool"],
		"the granite pit, gold mine, mint, weaver and sheep farm each make their goods (%s)" % [made])
	# The highland tab of the build menu lists the five.
	await tap_at(game.build_btn.get_global_rect().get_center())
	await process_frame
	# The build menu: All and four groups, each building in exactly one; everything that digs or
	# cuts boulders under Mining, the workshops that turn goods into goods under Industry.
	var grouped = []
	for tab in game.BUILD_TABS.slice(1):
		grouped.append_array(tab[3])
	check(game.BUILD_TABS.size() == 5 and grouped.size() == game.BUILDING_TYPES.size()
		and game.BUILDING_TYPES.all(func(t): return grouped.count(t) == 1),
		"the build menu has All and four groups, with every building in exactly one")
	game._choose_tab("mining")
	await process_frame
	await process_frame
	check(game.build_panel.visible and ["quarry", "granitequarry", "goldmine"].all(func(t): return game.build_buttons[t].is_visible_in_tree())
		and not game.build_buttons.mint.is_visible_in_tree(),
		"the quarry, granite pit and mines are under Mining, not the mint")
	await shot("06e_mining_tab")
	game._choose_tab("industry")
	await process_frame
	await process_frame
	check(["sawmill", "smelter", "toolmaker", "mint"].all(func(t): return game.build_buttons[t].is_visible_in_tree())
		and not game.build_buttons.quarry.is_visible_in_tree(),
		"the sawmill, smelter, toolmaker and mint are under Industry")
	await shot("06e_industry_tab")
	game._choose_tab("all")
	await tap_button("road")


# The river: it curls round a corner away from the castle, with clay on the near bank and sand
# on the far one, which no road can reach without a bridge; the clay and sand pits only go on
# their own ground; a bridge goes straight across where the water is tapped, is built like any
# building, then carries a road from bank to bank and claims a foothold on the far side; roads
# can't be laid on water; the river is saved; removing the bridge lets the river flow again;
# and the clay pit, sand pit, kiln and glassworks make their goods (on stand-ins).
func check_river(hq: Dictionary) -> void:
	var near_hq = game.river.keys().any(func(t): return Vector2(t).distance_to(Vector2(game.HQ_POS)) < 9.0)
	check(game.river.size() > 30 and game.clay.size() > 15 and game.sand.size() > 15
		and game.river.keys().all(func(t): return game.water.has(t) and game.occ.get(t, "") in ["water", "bridge", "road", "building"])
		and not near_hq,
		"the river: %d water tiles, %d clay and %d sand, away from the castle" % [game.river.size(), game.clay.size(), game.sand.size()])
	var this_side = game._dry_land_from(game.HQ_POS)
	check(game.clay.keys().all(func(t): return this_side.has(t)) and game.sand.keys().all(func(t): return not this_side.has(t)),
		"clay lines the castle's side of the river; the sand is over the water, cut off")
	check(game.GOALS.any(func(g): return g[0] == "river") and game.COSTS.guildhall.has("brick") and game.COSTS.guildhall.has("glass"),
		"reaching the river is a goal, and the Guild Hall needs bricks and glass")
	# Clay and sand pits only on their own ground.
	var low = Vector2i(-1, -1)
	for q in game.owned:
		if not game.clay.has(q) and not game.sand.has(q) and game._build_problem(q, "woodcutter") == "":
			low = q
			break
	check(low.x >= 0 and game._build_problem(low, "claypit").contains("clay banks")
		and game._build_problem(low, "sandpit").contains("sand"),
		"the clay pit and sand pit go only on the clay and the sand (%s)" % game._build_problem(low, "claypit"))
	# A bridge: find a narrow place, with the land round it made yours for the test.
	var keep_owned = game.owned.duplicate()
	for t in game.river:
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if game._in_bounds(t + Vector2i(dx, dy)):
					game.owned[t + Vector2i(dx, dy)] = true
	var site = Vector2i(-1, -1)
	var plan = {}
	var spots = game.river.keys()
	spots.sort()
	for t in spots:
		var pl = game._bridge_plan(t)
		if not pl.has("problem") and not game.occ.has(pl.near) and not game.occ.has(pl.far):
			site = t
			plan = pl
			break
	check(site.x >= 0 and plan.span.size() <= game.BRIDGE_MAX, "found a place to bridge the river (%s)" % [plan.get("span", [])])
	if site.x < 0:
		game._update_territory()
		return
	check(game._bridge_plan(plan.near).get("problem", "").begins_with("Tap the water"), "a bridge must be put on the water")
	game.mode = "road"
	game.sel_flag = null
	game._try_road(site)
	check(game.sel_flag == null and game.msg.begins_with("Roads cross water on a bridge"), "a road can't be laid on the water")
	var n_roads = game.roads.size()
	game._try_building("bridge", site)
	var br = game._bridge_at(site)
	check(br != null and br.type == "bridge" and not br.built and game.flags.has(plan.near) and game.flags.has(plan.far)
		and br.flag == plan.near and br.span == plan.span and br.span.all(func(t): return game.occ.get(t, "") == "building"),
		"tapping the water lays out a bridge across it, with a flag on each bank")
	check(game._bridge_plan(site).get("problem", "") == "A bridge crosses here already", "only one bridge at a place")
	game.cam.position = game._node_pos(site)
	game._clamp_cam()
	await shot("06h_bridge_site")
	for g in game.COSTS.bridge:
		br.have[g] = game.COSTS.bridge[g]
	br.req = {}
	br.constructing = true
	br.timer = 0.01
	game._update_buildings(0.02)
	await process_frame
	var crossing = null
	for r in game.roads:
		if plan.span.all(func(t): return t in r.path):
			crossing = r
	check(br.built and crossing != null and crossing.path[0] in [plan.near, plan.far] and crossing.path[-1] in [plan.near, plan.far]
		and game.roads.size() == n_roads + 1,
		"a finished bridge carries a road from bank to bank")
	check(game.owned.has(plan.far) and game.land_src.any(func(src): return src[0] == plan.far),
		"a finished bridge claims a foothold on the far bank")
	check(plan.span.all(func(t): return game._merchant_walkable(t)), "the merchant can walk over a bridge")
	game.flags[plan.near].goods = []
	await shot("06i_bridge")
	# Its road can be taken up and laid again over the bridge.
	for t in plan.span + [plan.near, plan.far]:
		game.owned[t] = true
	game._remove_road(crossing)
	game._after_network_change()
	var again = game._find_path(plan.near, plan.far)
	check(plan.span.all(func(t): return game.occ.get(t, "") == "bridge") and again.size() == plan.span.size() + 2,
		"with its road gone the bridge stays, and a new road can cross it (%d steps)" % again.size())
	game._add_road(again)
	game._after_network_change()
	var d = bytes_to_var(var_to_bytes(game._save_data()))
	var saved_br = d.buildings.get(br.id, {})
	check(d.get("river", {}).size() == game.river.size() and d.get("clay", {}).size() == game.clay.size()
		and d.get("sand", {}).size() == game.sand.size() and saved_br.get("span", []) == plan.span,
		"the river, its banks and the bridge are saved")
	# Removing it: the road goes and the river flows free again.
	game.remove_pending = null
	game._try_remove(site)
	game._try_remove(site)
	check(not game.buildings.has(br.id) and plan.span.all(func(t): return game.occ.get(t, "") == "water")
		and not game.roads.any(func(r): return plan.span.any(func(t): return t in r.path)),
		"removing the bridge takes its road and leaves open water")
	for e in [plan.near, plan.far]:
		if game.flags.has(e) and game.flags[e].roads.is_empty():
			game._remove_flag(e)
	game._after_network_change()
	# A road drawn between flags on the two banks lays out the bridge itself.
	for t in game.river:   # the finished bridge reset the land: make the banks yours again
		for dy in range(-3, 4):
			for dx in range(-3, 4):
				if game._in_bounds(t + Vector2i(dx, dy)):
					game.owned[t + Vector2i(dx, dy)] = true
	var this_bank = game._dry_land_from(game.HQ_POS)
	for t in spots:   # a crossing with the two banks cut off from each other
		var pl = game._bridge_plan(t)
		if not pl.has("problem") and not game.occ.has(pl.near) and not game.occ.has(pl.far) and this_bank.has(pl.near) != this_bank.has(pl.far):
			plan = pl
			break
	var ax: Vector2i = plan.far - plan.span[-1]
	var fa: Vector2i = plan.near - ax * 2
	var fb: Vector2i = plan.far + ax * 2
	for e in [fa, fb, fa + ax, fb - ax]:
		if not game._in_bounds(e) or game.occ.has(e) or game.water.has(e):
			fa = plan.near
			fb = plan.far
	game._add_flag(fa)
	game._add_flag(fb)
	n_roads = game.roads.size()
	var keep_mode = game.mode
	game.mode = "road"
	game.sel_flag = null
	game._try_road(fa)
	game._try_road(fb)
	var auto_br = null
	for id in game.buildings:
		if game.buildings[id].type == "bridge":
			auto_br = game.buildings[id]
	var linked = auto_br != null and (game.flags[fa].roads.size() > 0 or fa == auto_br.flag) and (game.flags[fb].roads.size() > 0 or fb == auto_br.far)
	check(linked and not auto_br.built and game.msg.begins_with("A bridge goes across"),
		"a road drawn across the river lays out a bridge, with the road to it on each bank (%s)" % game.msg)
	if auto_br != null:
		game.cam.position = game._node_pos(auto_br.span[0])
		game._clamp_cam()
		await shot("06j_road_bridge")
		game.remove_pending = null
		game._try_remove(auto_br.span[0])
		game._try_remove(auto_br.span[0])
		for r in game.roads.duplicate():
			if r.a in [fa, fb] or r.b in [fa, fb] or r.a in [auto_br.flag, auto_br.far] or r.b in [auto_br.flag, auto_br.far]:
				game._remove_road(r)
		game._after_network_change()
		for e in [fa, fb, auto_br.flag, auto_br.far]:
			if game.flags.has(e) and game.flags[e].roads.is_empty():
				game._remove_flag(e)
		game._after_network_change()
	check(game.roads.size() == n_roads and not game.buildings.values().any(func(b): return b.type == "bridge"),
		"and it can all be taken up again")
	game.mode = keep_mode
	game.owned = keep_owned
	game._update_territory()
	# The river's buildings make their goods: stand-ins, not on the map.
	var keep_produced = game.produced.duplicate()
	var keep_goal = game.goal_idx
	var keep_stock = hq.stock.duplicate()
	hq.stock.erase("clay")
	hq.stock.erase("sand")
	var made = {}
	for t in ["claypit", "sandpit", "kiln", "glassworks"]:
		var b = {"id": -101, "type": t, "pos": Vector2i(-9, -9), "flag": Vector2i(-9, -8), "out": [], "timer": 0.0,
			"timer2": 0.0, "food": 0, "status": "", "req": {}, "incoming": {}, "stock": {}, "have": {}, "built": true, "hq": false}
		match t:
			"claypit", "sandpit":
				var ground: Dictionary = game.clay if t == "claypit" else game.sand
				b.pos = ground.keys()[0]
				var was = game.owned.has(b.pos)
				game.owned[b.pos] = true
				game._tick_pit(b, game.PIT_TIME + 0.1, ground, "clay" if t == "claypit" else "sand")
				if not was:
					game.owned.erase(b.pos)
			"kiln":
				b.stock = {"clay": 1, "coal": 1}
				game._tick_workshop(b, game.RECIPES.kiln.time + 0.1)
			"glassworks":
				b.stock = {"sand": 2, "coal": 1}
				game._tick_workshop(b, game.RECIPES.glassworks.time + 0.1)
		made[t] = b.out
	game.produced = keep_produced
	game.goal_idx = keep_goal
	hq.stock = keep_stock
	check(made.claypit == ["clay"] and made.sandpit == ["sand"] and made.kiln == ["brick", "brick"] and made.glassworks == ["glass"],
		"the clay pit, sand pit, brick kiln and glassworks make their goods (%s)" % [made])
	await process_frame


# The Guild Hall: the last goal, only one allowed, and finishing it shows the win screen,
# which is saved. The hall is taken down again afterwards.
func check_guildhall(hq: Dictionary) -> void:
	check(game.GOALS[-1][0] == "build" and game.GOALS[-1][1] == "guildhall" and game.KING_GOALS.size() == game.GOALS.size(),
		"founding the Guild Hall is the last goal")
	var site = Vector2i(-1, -1)
	for q in game.owned:
		if not game.hills.has(q) and game._build_problem(q, "guildhall") == "":
			site = q
			break
	check(site.x >= 0, "found a Guild Hall site")
	if site.x < 0:
		return
	var b = game._add_building("guildhall", site, false)
	for g in game.COSTS.guildhall:
		b.have[g] = game.COSTS.guildhall[g]
	b.constructing = true
	b.timer = 0.01
	game._update_buildings(0.02)
	await process_frame
	await process_frame
	var other = Vector2i(-1, -1)
	for q in game.owned:
		if q != site and not game.hills.has(q) and game._build_problem(q, "woodcutter") == "":
			other = q
			break
	check(b.built and game.won and game.win_panel.visible and game.win_text.text.contains("Founded after")
		and game._build_problem(other, "guildhall") == "The guild has its hall already",
		"a finished Guild Hall wins the game, and there can be only one (%s)" % game._build_problem(other, "guildhall"))
	var d = bytes_to_var(var_to_bytes(game._save_data()))
	check(d.get("won", false) and d.get("play_time", 0.0) > 0.0, "the win and the time played are saved")
	await shot("06f_guild_hall")
	await tap_at(game.win_panel.get_global_rect().get_center() + Vector2(0, game.win_panel.size.y / 2.0 - 40.0))
	await process_frame
	check(not game.win_panel.visible, "Keep building closes the win screen")
	game.win_panel.visible = false
	game._remove_building(b, false)
	if game.flags.has(b.flag) and game.flags[b.flag].roads.is_empty():
		game._remove_flag(b.flag)
	game.won = false
	await process_frame


# The stores list: a tap on the stock bar opens it under the bar, every good in it with what
# the stores hold and what has been made; goods never seen are "not found yet"; a second
# tap shuts it.
func check_stores(hq: Dictionary) -> void:
	game.sel_building = -1
	await process_frame
	await tap_at(game.stores_catcher.get_global_rect().get_center())
	await process_frame
	await process_frame
	var totals = game._store_totals()
	var plank_text: String = game.stores_labels.plank[1].text
	var unseen = game.GOODS.filter(func(g): return not game.seen.has(g))
	check(game.stores_panel.visible and game.stores_labels.size() == game.GOODS.size()
		and plank_text == "%d Stored / %d Made" % [totals.get("plank", 0), game.produced.get("plank", 0)]
		and unseen.all(func(g): return game.stores_labels[g][1].text == "not found yet"),
		"tapping the stock bar lists every good, stored and made (%s)" % plank_text)
	check(game.stores_panel.get_global_rect().position.y >= game.top_bar_h - 1.0 and not game.zoom_box.visible,
		"the stores list sits under the stock bar")
	await shot("06g_stores")
	await tap_at(game.stores_catcher.get_global_rect().get_center())
	await process_frame
	check(not game.stores_panel.visible, "a second tap on the stock bar shuts the stores list")


# Builds a market by the HQ, makes a merchant call, opens his deals by tapping him, takes the
# first one the stores can pay for, and checks the goods moved and the merchant left.
func trade_with_merchant(hq: Dictionary) -> void:
	await place_joined("marketplace", hq.pos + Vector2i(-2, -4), 6, func(q): return clear_of_farm(q))
	var market = building("marketplace")
	var waited = 0
	while not market.is_empty() and not market.built and waited < 240:
		await wait_game(5.0)
		waited += 5
	check(market.get("built", false), "the market is finished (%ds)" % waited)
	if not market.get("built", false):
		return
	game._merchant_arrive(true)
	var m = game.merchant
	check(m.state == "here" and m.market == market.id and m.offers.size() >= 2 and m.offers.size() <= 3,
		"a merchant calls at the market with 2 or 3 deals (%s)" % [m.offers])
	if m.offers.is_empty():
		return
	# Freeze the economy, so only the deal moves goods in and out of the stores.
	var speed = Engine.time_scale
	Engine.time_scale = 0.0
	await tap_button("road")
	game.cam.position = game._merchant_foot()
	game._clamp_cam()
	await process_frame
	await tap_at(game._world_to_screen(game._merchant_foot() + Vector2(0, -14)))
	await process_frame
	check(game.sel_building == market.id and game.info_panel.visible and game.info_deals.visible
		and game.info_deals.get_child_count() == m.offers.size(), "tapping the merchant opens the market's card with his deals")
	check(game.info_title.text == "Merchant" and game.info_pic.texture.get_width() == game.art.imgs["trader"].get_width() * 2,
		"his card shows the merchant in his gold frame (%s)" % game.info_title.text)
	await shot("06a_merchant_deals")
	var pick = -1
	for i in m.offers.size():
		if pick < 0 and game._store_total(m.offers[i].pay) >= m.offers[i].n:
			pick = i
	check(pick >= 0, "the stores can pay for one of the deals")
	if pick >= 0:
		var d = m.offers[pick]
		var before = game._store_totals()
		var hq_buy: int = hq.stock.get(d.buy, 0)
		var btn: Button = game.info_deals.get_child(pick).get_child(game.info_deals.get_child(pick).get_child_count() - 1)
		await tap_at(btn.get_global_rect().get_center())
		var after = game._store_totals()
		check(after.get(d.pay, 0) == before.get(d.pay, 0) - d.n and after.get(d.buy, 0) == before.get(d.buy, 0) + d.m,
			"the deal took %d %s from the stores and gave %d %s (%d->%d, %d->%d)" % [d.n, d.pay, d.m, d.buy,
			before.get(d.pay, 0), after.get(d.pay, 0), before.get(d.buy, 0), after.get(d.buy, 0)])
		check(hq.stock.get(d.buy, 0) == hq_buy + d.m, "the goods bought went into the HQ")
		check(game.trades == 1 and m.state == "leaving" and m.offers.is_empty() and not game.info_deals.visible,
			"the merchant moves on after one deal (%s)" % m.state)
		var saved = bytes_to_var(var_to_bytes(game._save_data()))
		check(saved.merchant == m and saved.trades == 1, "the merchant and the trade count are saved")
	await process_frame
	check(game.info_title.text == "Market", "once he moves on, the card is the market's again (%s)" % game.info_title.text)
	await shot("06b_after_trade")
	game.sel_building = -1
	Engine.time_scale = speed
	await wait_game(30.0)
	check(m.state in ["leaving", "away"] and m.offers.is_empty(), "the merchant walks off (%s)" % m.state)


# Looks at the area around `center`, finds a site there joined to the roads, taps the
# building in and builds the road. Returns the site, or (-1, -1).
func place_joined(type: String, center: Vector2i, max_d: int, need: Callable) -> Vector2i:
	game.cam.zoom = Vector2(1.2, 1.2)
	game.cam.position = game._node_pos(center)
	game._clamp_cam()
	await process_frame
	var spot = plan_site(center, max_d, need, type)
	if spot.is_empty():   # crowded near the HQ (large buildings need a yard): look further
		spot = await wider_site(type, center, max_d, need)
	check(not spot.is_empty(), "found a %s site joined to the roads" % type)
	if spot.is_empty():
		return Vector2i(-1, -1)
	await tap_button(type)
	await tap_node(spot[0])
	# Frame the door flag and the join; near the map's edge the view can't centre on them,
	# so fall back to whichever keeps both clear of the top bar.
	for look in [(game._node_pos(spot[0]) + game._node_pos(spot[1])) / 2.0, game._node_pos(spot[0]), game._node_pos(spot[1])]:
		game.cam.position = look
		game._clamp_cam()
		await process_frame
		if on_screen(spot[0] + Vector2i(0, 1)) and on_screen(spot[1]):
			break
	var placed = false
	for id in game.buildings:
		if game.buildings[id].pos == spot[0] and game.buildings[id].type == type:
			placed = true
	var before = game.roads.size()
	await tap_button("road")
	await tap_node(spot[0] + Vector2i(0, 1))
	await tap_node(spot[1])
	# The map lives on while the site was planned: a sapling planted on the way can block the
	# road. Then join to the nearest other flag or road there's a fair route to, as a player would.
	var door = spot[0] + Vector2i(0, 1)
	for attempt in 3:
		if not placed or game.roads.size() > before:
			break
		var joins = game.occ.keys().filter(func(q): return (game.occ[q] == "road" or game.occ[q] == "flag") and q != door)
		joins.sort_custom(func(a, b): return Vector2(a).distance_to(Vector2(door)) < Vector2(b).distance_to(Vector2(door)))
		var alt = null
		for q in joins.slice(0, 40):
			if acceptable_route(door, q, 3):
				alt = q
				break
		if alt == null:
			break
		print("note: the planned road from %s was blocked (%s); joining at %s instead" % [door, game.msg, alt])
		for look in [(game._node_pos(door) + game._node_pos(alt)) / 2.0, game._node_pos(door), game._node_pos(alt)]:
			game.cam.position = look
			game._clamp_cam()
			await process_frame
			if on_screen(door) and on_screen(alt):
				break
		game.sel_flag = null
		await tap_node(door)
		await tap_node(alt)
		spot[1] = alt
	check(placed and game.roads.size() > before, "%s placed at %s and joined at %s%s" % [type, spot[0], spot[1], "" if placed and game.roads.size() > before else " (placed %s, game says: %s)" % [placed, game.msg]])
	return spot[0]


# A site further out than plan_site looked, zoomed out; failing that, a watchtower or two
# pushes the land out beyond `center` (away from the HQ) and the site goes there.
func wider_site(type: String, center: Vector2i, max_d: int, need: Callable) -> Array:
	var hq = game.buildings[game.hq_id].pos
	for look in [[center, max_d + 4, 0.9], [hq, 12, 0.7]]:   # further out, then anywhere near the HQ
		game.cam.zoom = Vector2(look[2], look[2])
		game.cam.position = game._node_pos(look[0])
		game._clamp_cam()
		await process_frame
		var spot = plan_site(look[0], look[1], need, type)
		if not spot.is_empty():
			return spot
	# Away from the HQ past `center` first, then the other ways round.
	var out = Vector2(center - hq).normalized() if center != hq else Vector2(1, 0)
	for dir in [out, Vector2(-out.y, out.x), Vector2(out.y, -out.x), -out]:
		var away = hq + Vector2i((dir * 10.0).round())
		away = Vector2i(clampi(away.x, 1, game.GW - 2), clampi(away.y, 1, game.GH - 2))
		print("note: no room for the %s near %s, growing the land towards %s" % [type, center, away])
		if not await expand_to(away, type, need, 4):
			continue
		game.cam.zoom = Vector2(0.9, 0.9)
		game.cam.position = game._node_pos(away)
		game._clamp_cam()
		await process_frame
		var spot = plan_site(away, 7, need, type)
		if not spot.is_empty():
			return spot
	return []


# Builds watchtowers, each as far towards `target` as the land allows, until a `type` site
# that passes need() is inside the land.
func expand_to(target: Vector2i, type: String, need: Callable, max_d := 3) -> bool:
	check(await towers_built(240.0), "the first watchtower is finished")
	for step in 6:
		var ok = false
		for t in game.owned:
			if game._dist(t, target) <= max_d and game._build_problem(t, type) == "" and need.call(t):
				ok = true
				break
		if ok:
			return true
		var at = await place_tower(target)
		if at.x < 0:
			print("note: no watchtower site towards %s" % target)
			return false
		var tower = {}
		for id in game.buildings:
			if game.buildings[id].pos == at:
				tower = game.buildings[id]
		var waited = 0
		while not tower.built and waited < 240:
			await wait_game(5.0)
			waited += 5
		var before = game.owned.size()
		if not tower.built:
			print("note: tower has %s, wants %s, reachable %s, HQ has %s" % [tower.have, tower.req, game._reachable(game.buildings[game.hq_id].flag, tower.flag), game.buildings[game.hq_id].stock])
		check(tower.built, "watchtower at %s finished (%ds)" % [at, waited])
		print("note: tower %d at %s built after %ds, land %d tiles" % [step + 1, at, waited, before])
		if not tower.built:
			return false
	print("note: six watchtowers did not reach %s" % target)
	return false


# Places a watchtower on your land as far towards `target` as a road can reach, going
# round forests and ponds; returns its spot, or (-1, -1) if there is none that gets nearer.
func place_tower(target: Vector2i) -> Vector2i:
	var walk = walk_field(target)
	var reach = 9999
	for id in game.buildings:   # towers still being built count too
		var b = game.buildings[id]
		if b.hq or b.type == "watchtower":
			reach = mini(reach, walk.get(b.pos, 9999))
	var cands = []
	for t in game.owned:
		if game._build_problem(t, "watchtower") == "" and walk.get(t, 9999) < reach - 1:
			cands.append(t)
	cands.sort_custom(func(a, b): return walk[a] < walk[b])
	for c in cands.slice(0, 60):
		game.cam.zoom = Vector2(1.2, 1.2)
		game.cam.position = game._node_pos(c)
		game._clamp_cam()
		await process_frame
		if not plan_site(c, 0, func(_q): return true, "watchtower").is_empty():
			return await place_joined("watchtower", c, 0, func(_q): return true)
	return Vector2i(-1, -1)


# Whether the land a tower at `at` will claim has no spot nearer `target` that a road from
# the tower's flag could reach.
func boxed_in(at: Vector2i, target: Vector2i) -> bool:
	var walk = walk_field(target)
	var added = []
	for dy in range(-6, 7):
		for dx in range(-6, 7):
			var t = at + Vector2i(dx, dy)
			if game._in_bounds(t) and not game.owned.has(t) and Vector2(dx, dy).length() <= game.LAND_TOWER:
				game.owned[t] = true
				added.append(t)
	var boxed = true
	for t in game.owned:
		if walk.get(t, 9999) < walk.get(at, 9999) - 1 and game._build_problem(t, "watchtower") == "":
			game.occ[t] = "building"
			var route = game._find_path(t + Vector2i(0, 1), at + Vector2i(0, 1))
			game.occ.erase(t)
			if not route.is_empty():
				boxed = false
				break
	for t in added:
		game.owned.erase(t)
	return boxed


# Waits for every watchtower to be finished (up to `limit` seconds of game time).
func towers_built(limit: float) -> bool:
	var waited = 0.0
	while waited < limit:
		if game.buildings.values().all(func(b): return b.type != "watchtower" or b.built):
			return true
		await wait_game(5.0)
		waited += 5.0
	return false


# Steps from every tile to `target`, going round trees, rocks and water.
func walk_field(target: Vector2i) -> Dictionary:
	var d = {target: 0}
	var queue = [target]
	var qi = 0
	while qi < queue.size():
		var cur: Vector2i = queue[qi]
		qi += 1
		for dir in game.DIRS:
			var n = cur + dir
			if game._in_bounds(n) and not d.has(n) and not game.water.has(n) \
					and not game.occ.get(n, "") in ["tree", "rock", "ore", "water"]:
				d[n] = d[cur] + 1
				queue.append(n)
	return d


func finish() -> void:
	print("RESULT: ", "all checks passed" if failures.is_empty() else "%d failed: %s" % [failures.size(), failures])
	quit(0 if failures.is_empty() else 1)
