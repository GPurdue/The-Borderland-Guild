extends SceneTree
func _initialize():
	var script = load("res://game.gd")
	script.demo_next = true
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in 10: await process_frame
	g.king_queue.clear(); g._king_hide()
	Engine.time_scale = 6.0
	for i in 300: await process_frame
	Engine.time_scale = 1.0
	g.seen.erase("cloth"); g.seen.erase("wool"); g._arrange_stock()
	g.produced.erase("cloth"); g.produced.erase("wool")
	for id in g.buildings:
		g.buildings[id].stock.erase("cloth"); g.buildings[id].stock.erase("wool")
	var c = g.stores_catcher.get_global_rect().get_center()
	var ev = InputEventMouseButton.new(); ev.button_index = MOUSE_BUTTON_LEFT; ev.position = c; ev.global_position = c; ev.pressed = true
	root.push_input(ev)
	var ev2 = ev.duplicate(); ev2.pressed = false
	root.push_input(ev2)
	for i in 8: await process_frame
	print("stores visible ", g.stores_panel.visible)
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/stores.png")
	g.stores_scroll.scroll_vertical = 2000
	for i in 4: await process_frame
	root.get_texture().get_image().save_png(OS.get_environment("OUT") + "/stores2.png")
	quit()
