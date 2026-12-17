extends SceneTree
func _initialize():
	var a = load("res://art.gd").new(); a.build()
	var names = OS.get_environment("NAMES").split(",")
	var sc = int(OS.get_environment("SC")) if OS.get_environment("SC") != "" else 8
	var w = 10; var h = 0
	for n in names: w += a.imgs[n].get_width() * sc + 20; h = max(h, a.imgs[n].get_height() * sc)
	var out = Image.create(w, h + 20, false, Image.FORMAT_RGBA8); out.fill(Color("5a9a48"))
	var x = 10
	for n in names:
		var s: Image = a.imgs[n].duplicate(); s.resize(s.get_width() * sc, s.get_height() * sc, Image.INTERPOLATE_NEAREST)
		out.blend_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), Vector2i(x, h + 10 - s.get_height())); x += s.get_width() + 20
	out.save_png(OS.get_environment("OUT")); quit()
