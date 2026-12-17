extends SceneTree
# Draws named sprites in a row on grass at 5x (NAMES), from art.gd or ART if set.
func _initialize():
	var path = OS.get_environment("ART") if OS.get_environment("ART") != "" else "res://art.gd"
	var a = load(path).new(); a.build()
	var names = OS.get_environment("NAMES").split(",")
	var sc = 5
	var w = 0
	for n in names: w += a.imgs[n].get_width() * sc + 20
	var out = Image.create(w + 20, 40 * sc, false, Image.FORMAT_RGBA8)
	out.fill(Color("5a9a48"))
	var x = 20
	for n in names:
		var s: Image = a.imgs[n].duplicate(); s.resize(s.get_width() * sc, s.get_height() * sc, Image.INTERPOLATE_NEAREST)
		out.blend_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), Vector2i(x, 38 * sc - s.get_height())); x += s.get_width() + 20
	out.save_png(OS.get_environment("OUT"))
	quit()
