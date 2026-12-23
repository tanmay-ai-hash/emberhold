extends SceneTree
## Cuts surfaces out of the reference renders. "tile" entries are blended so they repeat without a seam; "pic" entries are kept whole.
const TILE := { grain = [10, 342, 529, 236, 19, 512, 64], canvas = [6, 1520, 405, 230, 82, 512, 256], plank = [10, 330, 470, 260, 130, 512, 256], bark = [9, 1125, 352, 285, 44, 512, 128], coal = [8, 1370, 1140, 130, 130, 512, 512], rust = [11, 1380, 428, 58, 92, 256, 256], snow = [10, 1090, 1230, 200, 130, 512, 512], rock = [3, 1868, 330, 112, 130, 512, 512], cliff = [3, 270, 905, 215, 160, 512, 512], ice = [3, 1796, 180, 74, 165, 256, 512], copper = [1, 1445, 138, 90, 44, 256, 256] }
const PIC := { crate_label = [9, 1664, 372, 98, 76], crate_cross = [9, 1536, 370, 66, 84], log_end = [9, 397, 283, 40, 40], gauge = [2, 457, 317, 88, 88], grate = [1, 459, 294, 82, 58], tent_front = [6, 200, 145, 600, 500], tent_side = [6, 1200, 145, 600, 500], tent_back = [6, 200, 890, 600, 500], med_front = [12, 200, 145, 600, 500], med_side = [12, 1200, 145, 600, 500] }
func _initialize() -> void:
	var src := {}
	for n in [1, 2, 3, 6, 8, 9, 10, 11, 12]: src[n] = Image.load_from_file(ProjectSettings.globalize_path("res://refs/%d.webp" % n)); src[n].convert(Image.FORMAT_RGB8)
	for k: String in TILE:
		var r: Array = TILE[k]; var c: Image = src[r[0]].get_region(Rect2i(r[1], r[2], r[3], r[4])); var W: int = r[5]; var H: int = r[6]; var mx := W / 4; var my := H / 4; c.resize(W + mx, H + my, Image.INTERPOLATE_CUBIC); var o := Image.create(W, H, false, Image.FORMAT_RGB8)
		var mean := Color(0, 0, 0); for i in 400: mean += c.get_pixel((i * 37) % (W + mx), (i * 91) % (H + my)) / 400.0
		for y in H:
			for x in W:
				var p := c.get_pixel(x, y)
				if x < mx: p = c.get_pixel(x + W, y).lerp(p, smoothstep(0.0, 1.0, float(x) / mx))
				if y < my:
					var q := c.get_pixel(x, y + H); if x < mx: q = c.get_pixel(x + W, y + H).lerp(q, smoothstep(0.0, 1.0, float(x) / mx))
					p = q.lerp(p, smoothstep(0.0, 1.0, float(y) / my))
				o.set_pixel(x, y, p)
		o.save_png(ProjectSettings.globalize_path("res://tex/%s.png" % k))
	for k: String in PIC:
		var r: Array = PIC[k]; var c: Image = src[r[0]].get_region(Rect2i(r[1], r[2], r[3], r[4])); var up := 1 if r[3] > 300 else 3; c.resize(r[3] * up, r[4] * up, Image.INTERPOLATE_CUBIC)
		if k.begins_with("med"): # the red cross is a protected emblem, so ours is teal
			for y in c.get_height(): for x in c.get_width():
				var p := c.get_pixel(x, y); if p.r > 0.33 and p.r - maxf(p.g, p.b) > 0.17 and absf(p.g - p.b) < 0.09: var v := p.r; c.set_pixel(x, y, Color(v * 0.16, v * 0.72, v * 0.66))
		c.save_png(ProjectSettings.globalize_path("res://tex/%s.png" % k))
	quit()
