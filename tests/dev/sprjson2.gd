extends SceneTree
func _initialize():
	var a = load("res://art.gd").new()
	a.build()
	var d = {}
	for n in OS.get_environment("NAMES").split(","):
		if not a.imgs.has(n):
			print("MISSING ", n); continue
		var im: Image = a.imgs[n]
		d[n] = [im.get_width(), im.get_height(), "data:image/png;base64," + Marshalls.raw_to_base64(im.save_png_to_buffer())]
	var f = FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	quit()
