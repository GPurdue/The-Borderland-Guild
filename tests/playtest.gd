extends SceneTree
# Plays the game through real input events (taps on buttons and the map) and saves screenshots.

var out_dir: String
var game

func _initialize() -> void:
	out_dir = OS.get_environment("SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("user://")
	var scene = load("res://main.tscn").instantiate()
	root.add_child(scene)
	game = scene
	_run()


func tap_at(pos: Vector2) -> void:
	var down = InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = pos
	down.global_position = pos
	root.push_input(down)
	await process_frame
	var up = down.duplicate()
	up.pressed = false
	root.push_input(up)
	await process_frame
	await process_frame


func tap_button(key: String) -> void:
	var btn = game.speed_btn if key == "speed" else game.buttons[key]
	await tap_at(btn.get_global_rect().get_center())


func tap_node(p: Vector2i) -> void:
	await tap_at(game._node_pos(p))


func free_site(near: Vector2i, need_trees: bool) -> Vector2i:
	for r in range(0, 8):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var p = near + Vector2i(dx, dy)
				var f = p + Vector2i(0, 1)
				if not game._in_bounds(p) or not game._in_bounds(f):
					continue
				if game.occ.has(p) or game.occ.has(f):
					continue
				if need_trees and game._nearest_tree(p, 2) == null:
					continue
				return p
	return Vector2i(-1, -1)


func shot(name: String) -> void:
	await process_frame
	await process_frame
	var img = root.get_texture().get_image()
	img.save_png(out_dir.path_join(name + ".png"))
	print("shot ", name)


func wait_game(seconds: float) -> void:
	await create_timer(seconds, true, false, false).timeout


func status() -> String:
	var hq = game.buildings[game.hq_id]
	var s = "HQ logs=%d planks=%d trees=%d |" % [hq.stock.get("log", 0), hq.stock.get("plank", 0), game.trees.size()]
	for id in game.buildings:
		var b = game.buildings[id]
		if b.hq:
			continue
		s += " %s built=%s status=%s have=%s stock=%s;" % [b.type, b.built, b.status, b.have, b.stock]
	return s


func _run() -> void:
	await process_frame
	await process_frame
	await shot("01_start")

	# Woodcutter near the forest, then a road to it from the HQ flag.
	await tap_button("woodcutter")
	var wc = free_site(Vector2i(7, 7), true)
	print("woodcutter at ", wc)
	await tap_node(wc)
	await tap_button("road")
	var hq_flag = game.buildings[game.hq_id].flag
	await tap_node(hq_flag)
	await tap_node(wc + Vector2i(0, 1))
	print("roads after first road: ", game.roads.size())
	await shot("02_woodcutter_and_road")

	# Speed x6.
	await tap_button("speed")
	await tap_button("speed")
	print("time scale ", Engine.time_scale)

	await wait_game(5.0)
	await shot("03_delivering")
	print("t=5s  ", status())

	# Sawmill to the side, with its own road from the HQ flag.
	await tap_button("sawmill")
	var sm = free_site(Vector2i(3, 2), false)
	print("sawmill at ", sm)
	await tap_node(sm)
	await tap_button("road")
	await tap_node(hq_flag)
	await tap_node(sm + Vector2i(0, 1))
	print("roads: ", game.roads.size())

	await wait_game(30.0)
	await shot("04_sawmill_running")
	print("t=35s ", status())

	await wait_game(60.0)
	await shot("05_later")
	print("t=95s ", status())
	quit()
