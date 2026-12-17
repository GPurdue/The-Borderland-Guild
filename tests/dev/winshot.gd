extends SceneTree
func _initialize():
	var script = load("res://game.gd")
	script.demo_next = true
	var g = load("res://main.tscn").instantiate()
	root.add_child(g)
	for i in 10: await process_frame
	g.king_queue.clear(); g._king_hide()
	var out = OS.get_environment("OUT")
	var gh = null
	for id in g.buildings:
		if g.buildings[id].type == "guildhall": gh = g.buildings[id]
	print("guildhall in demo: ", gh != null)
	if gh:
		g.cam.zoom = Vector2(2.4, 2.4)
		g.cam.position = g._node_pos(gh.pos)
		for i in 8: await process_frame
		root.get_texture().get_image().save_png(out + "/demo_gh.png")
		g.sel_building = gh.id
		for i in 8: await process_frame
		root.get_texture().get_image().save_png(out + "/card_gh.png")
		g.sel_building = -1
	g._on_btn("build")
	for i in 4: await process_frame
	g._choose_tab(OS.get_environment("TAB") if OS.get_environment("TAB") != "" else "land")
	for i in 6: await process_frame
	root.get_texture().get_image().save_png(out + "/menu_land.png")
	g.build_panel.visible = false
	g.demo = false
	g.play_time = 3725.0
	g._found_guild()
	for i in 8: await process_frame
	root.get_texture().get_image().save_png(out + "/win.png")
	g.fixed_seed = -2
	quit()
