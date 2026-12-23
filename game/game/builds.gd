class_name Builds
extends RefCounted
## One model for each of the 24 things the city can raise. All fit a plot about eight metres across, with the door towards +Z.
const DK := Color(0.6, 0.55, 0.52)
const SMOKE := { tent = [Vector3(1.25, 5.8, -1.2), 0.6], bunk = [Vector3(-2.2, 6.9, -0.8), 0.6], house = [Vector3(-2.5, 7.6, -0.6), 0.6], cook = [Vector3(0, 8.4, 0), 1.0], medic = [Vector3(1.25, 5.8, -1.2), 0.6], infirm = [Vector3(2.5, 7.4, -0.8), 0.6], shop = [Vector3(-2.4, 6.6, -1.0), 0.6], steelw = [Vector3(-2.3, 12.2, -1.6), 1.3], foundry = [Vector3(2.7, 8.6, -3.6), 1.2], drill = [Vector3(2.5, 5.6, -1.2), 0.9], mine = [Vector3(2.9, 6.4, -1.4), 0.9], post = [Vector3(0, 4.9, 0), 0.8], school = [Vector3(-2.4, 6.4, -1.0), 0.5], song = [Vector3(-2.4, 6.6, -1.0), 0.6], hall = [Vector3(-2.9, 7.2, -1.2), 0.6], saw = [Vector3(-2.9, 4.6, -1.6), 0.6], lodge = [Vector3(-1.9, 5.8, -0.9), 0.5], watch = [Vector3(1.2, 7.6, -1.0), 0.5], hothouse = [Vector3(-3.0, 4.8, -2.4), 0.6] }

static func V(a: Array) -> PackedVector2Array: return PackedVector2Array(a.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))
static func at(p: Vector3, yaw := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), p)
static func door(g: Geo, x: float, y: float, z: float, col := Color(-1, 0, 0), w := 1.1) -> void:
	g.at("timberv", Vector3(x, y + 1.05, z + 0.08), Vector3(w, 2.1, 0.1), g.accent if col.r < 0 else col); for i in 3: g.at("iron", Vector3(x, y + 0.4 + i * 0.65, z + 0.15), Vector3(w * 0.86, 0.08, 0.04))
	for s: float in [-1.0, 1.0]: g.at("timberv", Vector3(x + s * (w / 2 + 0.08), y + 1.1, z + 0.08), Vector3(0.16, 2.3, 0.2), DK)
	g.at("timber", Vector3(x, y + 2.24, z + 0.08), Vector3(w + 0.4, 0.18, 0.24), DK); g.at("slate", Vector3(x, y - 0.12, z + 0.5), Vector3(w + 0.7, 0.24, 0.8)); if y > 0.45: g.at("slate", Vector3(x, y - 0.36, z + 0.85), Vector3(w + 0.9, 0.24, 0.8))
	Models.lantern(g, Vector3(x + w / 2 + 0.35, y + 1.75, z + 0.3)); g.beam("iron", Vector3(x + w / 2 + 0.35, y + 2.2, z), Vector3(x + w / 2 + 0.35, y + 2.2, z + 0.34), 0.04, 0.04)
static func win(g: Geo, x: float, y: float, z: float, side := 0, w := 0.85, h := 1.05, lit := true) -> void: Models.window(g, at(Vector3(x, y, z), [0.0, PI, PI / 2, -PI / 2][side]), w, h, lit) # side: 0 front, 1 back, 2 right, 3 left
static func shed(g: Geo, w: float, d: float, h: float, rise: float, y := 0.5) -> void: # plank walls, gables, slate roof under snow
	g.at("slate", Vector3(0, y / 2 - 0.3, 0), Vector3(w + 0.35, y + 0.6, d + 0.35)); Models.walls(g, w, d, y, h); Models.gable(g, w, d, y + h, rise); Models.roof(g, w, d, y + h, rise)
static func stone(g: Geo, w: float, d: float, h: float, kind := "slate", y0 := -0.4) -> void:
	for s: float in [-1.0, 1.0]: g.at(kind, Vector3(0, (h + y0) / 2, s * (d / 2 - 0.2)), Vector3(w, h - y0, 0.42)); g.at(kind, Vector3(s * (w / 2 - 0.2), (h + y0) / 2, 0), Vector3(0.42, h - y0, d - 0.8))
	g.at("timber", Vector3(0, h - 0.12, d / 2 + 0.03), Vector3(w + 0.1, 0.2, 0.14), DK); for sx: float in [-1.0, 1.0]: for sz: float in [-1.0, 1.0]: for i in int(h / 0.5): g.at(kind, Vector3(sx * (w / 2 - 0.12), 0.25 + i * 0.5, sz * (d / 2 - 0.12)), Vector3(0.62 if i % 2 else 0.42, 0.42, 0.42 if i % 2 else 0.62), Color(1.25, 1.22, 1.2))
static func lattice(g: Geo, r0: float, r1: float, y0: float, y1: float, n: int, kind := "iron", t := 0.16, c := Vector3.ZERO) -> void: # a braced four-legged tower
	for k in 4:
		var a := k * PI / 2 + PI / 4; var b := a + PI / 2; var P := func(q: float, f: float) -> Vector3: return c + Vector3(sin(q) * lerpf(r0, r1, f), lerpf(y0, y1, f), cos(q) * lerpf(r0, r1, f))
		g.beam(kind, P.call(a, 0), P.call(a, 1), t, t)
		for i in n: var f0 := float(i) / n; var f1 := float(i + 1) / n; g.beam(kind, P.call(a, f0), P.call(b, f1), t * 0.55, t * 0.6); g.beam(kind, P.call(b, f0), P.call(a, f1), t * 0.55, t * 0.6); g.beam(kind, P.call(a, f1), P.call(b, f1), t * 0.8, t * 0.8)
static func boiler(g: Geo, p: Vector3, l: float, r: float, stack: float) -> void: # lying along X on a cradle, with a funnel
	var x := Transform3D(Basis(Vector3.BACK, -PI / 2), p + Vector3(-l / 2, 0, 0)); g.lathe("plate", x, V([[0, -0.12], [r * 0.6, -0.1], [r, 0.05], [r, l - 0.05], [r * 0.6, l + 0.1], [0, l + 0.12]]), 28); for f in [0.08, 0.36, 0.64, 0.92]: g.lathe("iron", x, V([[r, l * f - 0.05], [r + 0.04, l * f - 0.04], [r + 0.04, l * f + 0.04], [r, l * f + 0.05]]), 28)
	for s: float in [-0.3, 0.3]: g.at("brick", p + Vector3(s * l, -r * 0.75 - p.y * 0.25, 0), Vector3(0.4, p.y - r * 0.4, r * 1.7))
	g.lathe("iron", at(p + Vector3(l * 0.32, r * 0.8, 0)), V([[0.24, 0], [0.2, stack], [0.3, stack + 0.06], [0.3, stack + 0.3], [0.18, stack + 0.3], [0.16, stack - 0.3]]), 18); g.lathe("brass", at(p + Vector3(-l * 0.1, r * 0.9, 0)), V([[0.2, 0], [0.22, 0.3], [0.1, 0.46], [0, 0.5]]), 16); Tower.dial(g, at(p + Vector3(-l * 0.28, 0.1, r + 0.02)), 0.2)
	g.quad("glow", p + Vector3(-l / 2 - 0.13, -0.25, -0.22), p + Vector3(-l / 2 - 0.13, -0.25, 0.22), p + Vector3(-l / 2 - 0.13, 0.1, 0.22), p + Vector3(-l / 2 - 0.13, 0.1, -0.22), Color(1, 0.35, 0.08))
static func logs(g: Geo, p: Vector3, l: float, r: float, n: int, along_z := true) -> void:
	var step := Vector3(1, 0, 0) if along_z else Vector3(0, 0, 1); var d := (Vector3(0, 0, 1) if along_z else Vector3(1, 0, 0)) * l / 2
	for row in n: for k in n - row: var o := p + step * ((k + row * 0.5) * r * 2.02) + Vector3(0, r * (1 + row * 1.72), 0); Camp.trunk(g, o - d, o + d, r * g.rng.randf_range(0.9, 1.05))
static func crates(g: Geo, p: Vector3, n: int, medical := false) -> void: for i in n: Camp.crate(g, Transform3D(Basis(Vector3.UP, g.rng.randf_range(-0.3, 0.3)), p + Vector3((i % 3) * 0.86, 0.38 + 0.74 * int(i / 3.0), g.rng.randf_range(-0.1, 0.1))), 0.74, medical)

static func make(type: String, sd: int) -> Geo:
	var g := Geo.new(40 + sd % 20); Models.lamps.clear(); var r := g.rng
	match type:
		"tent": return Camp.tent(40 + sd)
		"medic": return Camp.tent(40 + sd, true)
		"bunk": return Models.bunkhouse(40 + sd % 20)
		"cook": return Models.cookhouse(40 + sd % 20)
		"foundry": return Models.foundry(40 + sd % 20)
		"house":
			stone(g, 7.2, 5.0, 3.6); Models.gable(g, 7.0, 4.9, 3.6, 2.7); Models.roof(g, 7.0, 4.9, 3.6, 2.7); door(g, 0, 0.3, 2.5); for s: float in [-1.0, 1.0]: win(g, s * 2.2, 1.9, 2.52); win(g, s * 2.2, 1.9, -2.52, 1); win(g, s * 3.62, 1.9, 0.6 * s, 2 if s > 0 else 3); win(g, s * 3.62, 4.5, 0, 2 if s > 0 else 3, 0.6, 0.7)
			win(g, 0, 1.9, -2.52, 1); Models.chimney(g, Vector3(-2.5, 3.6, -0.6), 3.4); Models.chimney(g, Vector3(2.5, 3.6, -0.6), 3.4)
		"gather":
			for x: float in [-2.6, 0, 2.6]: g.beam("timberv", Vector3(x, 0, 1.7), Vector3(x, 3.1, 1.7), 0.2, 0.2, DK); g.beam("timberv", Vector3(x, 0, -1.6), Vector3(x, 2.3, -1.6), 0.2, 0.2, DK)
			for i in 19: g.at("timberv", Vector3(-2.6 + i * 0.29, 1.2, -1.62), Vector3(0.26, 2.3, 0.08), g.vary(Color.WHITE, 0.2))
			for s: float in [-1.0, 1.0]: for i in 11: g.at("timberv", Vector3(s * 2.68, 1.15, -1.5 + i * 0.27), Vector3(0.08, 2.2, 0.25), g.vary(Color.WHITE, 0.2))
			g.box("roof", Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 2.86, 0.05)) if false else Transform3D(Basis(Vector3.RIGHT, -0.24), Vector3(0, 2.8, 0)), Vector3(6.2, 0.12, 4.6)); g.snow(Vector3(-3.0, 3.32, 2.1), Vector3(3.0, 3.32, 2.1), Vector3(3.0, 2.36, -2.1), Vector3(-3.0, 2.36, -2.1), 0.3); g.icicles(Vector3(-3, 3.2, 2.25), Vector3(3, 3.2, 2.25), 14)
			crates(g, Vector3(-2.0, 0, -0.9), 5); logs(g, Vector3(1.0, 0, -0.7), 1.5, 0.15, 4); for i in 60: Camp.lump(g, Vector3(1.6 + r.randfn(0, 0.45), 0.12 + r.randf() * 0.35, 1.0 + r.randfn(0, 0.35)), r.randf_range(0.07, 0.17))
			Camp.tool(g, Vector3(-0.4, 1.35, -1.3), Vector3(-0.5, 0.06, -0.7), 0); Camp.tool(g, Vector3(0.1, 1.3, -1.35), Vector3(0.2, 0.06, -0.7), 1); Models.lantern(g, Vector3(0, 2.45, 1.5))
		"drill":
			lattice(g, 2.1, 0.75, 0.0, 8.4, 4, "iron", 0.2, Vector3(-1.3, 0, -0.4)); g.at("plankphoto", Vector3(-1.3, 0.35, -0.4), Vector3(3.6, 0.14, 3.6), DK); g.pipe("steel", Vector3(-1.3, -0.4, -0.4), Vector3(-1.3, 8.0, -0.4), 0.13); g.lathe("bronze", at(Vector3(-1.3, 5.4, -0.4)), V([[0.14, 0], [0.42, 0.1], [0.5, 0.5], [0.42, 1.0], [0.14, 1.1]]), 20); g.lathe("iron", at(Vector3(-1.3, 0.5, -0.4)), V([[0.6, 0], [0.6, 0.35], [0.3, 0.5], [0.14, 0.7]]), 22); g.at("iron", Vector3(-1.3, 8.55, -0.4), Vector3(1.3, 0.3, 1.3))
			boiler(g, Vector3(2.3, 1.25, -1.2), 2.3, 0.62, 3.0); g.pipe("copper", Vector3(1.2, 1.7, -1.2), Vector3(-0.7, 2.4, -0.5), 0.07); for i in 90: Camp.lump(g, Vector3(2.1 + r.randfn(0, 0.8), 0.1 + r.randf() * 0.4, 1.7 + r.randfn(0, 0.5)), r.randf_range(0.08, 0.22))
			Models.lantern(g, Vector3(-0.1, 2.7, 0.9)); Camp.tool(g, Vector3(0.6, 1.2, 1.4), Vector3(0.9, 0.05, 1.9), 0)
		"mine":
			for s: float in [-1.0, 1.0]: g.beam("timber", Vector3(-1.4 + s * 1.5, 0, 1.4), Vector3(-1.4 + s * 0.8, 7.6, -0.5), 0.32, 0.36, DK); g.beam("timber", Vector3(-1.4 + s * 1.5, 0, -2.6), Vector3(-1.4 + s * 0.8, 7.6, -0.7), 0.32, 0.36, DK); for y in [2.2, 4.6]: g.beam("timber", Vector3(-1.4 + s * lerpf(1.5, 0.8, y / 7.6), y, lerpf(1.4, -0.5, y / 7.6)), Vector3(-1.4 + s * lerpf(1.5, 0.8, y / 7.6), y, lerpf(-2.6, -0.7, y / 7.6)), 0.2, 0.24, DK)
			for y in [2.2, 4.6, 7.5]: var f: float = y / 7.6; for z: float in [1.0, -1.0]: g.beam("timber", Vector3(-1.4 - lerpf(1.5, 0.8, f), y, lerpf(1.4 if z > 0 else -2.6, -0.6, f)), Vector3(-1.4 + lerpf(1.5, 0.8, f), y, lerpf(1.4 if z > 0 else -2.6, -0.6, f)), 0.18, 0.24, DK)
			g.at("snowflat", Vector3(-1.4, 7.8, -0.6), Vector3(2.1, 0.12, 0.7)); g.at("coal", Vector3(-1.4, 0.03, -0.6), Vector3(1.9, 0.1, 1.9)); for s: float in [-1.0, 1.0]: g.at("timber", Vector3(-1.4 + s * 1.05, 0.3, -0.6), Vector3(0.2, 0.6, 2.3), DK); g.at("timber", Vector3(-1.4, 0.3, -0.6 + s * 1.05), Vector3(2.3, 0.6, 0.2), DK)
			stone(g, 3.4, 3.4, 2.7, "brick") if false else null
			for q in [[Vector3(2.4, 1.35, -1.0), Vector3(3.0, 2.9, 3.4)]]: g.at("brick", q[0], q[1])
			g.box("roof", Transform3D(Basis(Vector3.BACK, 0.2), Vector3(2.4, 3.05, -1.0)), Vector3(3.6, 0.14, 4.0)); g.snow(Vector3(0.7, 2.76, 0.9), Vector3(4.1, 3.44, 0.9), Vector3(4.1, 3.44, -2.9), Vector3(0.7, 2.76, -2.9), 0.28); Models.chimney(g, Vector3(2.9, 2.6, -1.4), 3.0, 0.7); win(g, 2.6, 1.5, 0.72); g.pipe("cable", Vector3(-1.4, 0.2, -0.6), Vector3(-1.4, 8.2, -0.6), 0.03); g.pipe("cable", Vector3(-1.4, 8.6, -0.9), Vector3(1.6, 2.0, -1.6), 0.03)
			for s: float in [-0.35, 0.35]: g.beam("rail", Vector3(-1.4 + s, 0.1, 0.6), Vector3(-1.4 + s, 0.1, 3.4), 0.05, 0.08)
			for i in 7: g.at("timber", Vector3(-1.4, 0.05, 0.7 + i * 0.42), Vector3(1.0, 0.07, 0.16), DK)
			g.at("plate", Vector3(-1.4, 0.65, 2.3), Vector3(0.9, 0.7, 1.3)); for i in 40: Camp.lump(g, Vector3(-1.4 + r.randf_range(-0.36, 0.36), 1.0 + r.randf() * 0.2, 2.3 + r.randf_range(-0.55, 0.55)), r.randf_range(0.08, 0.18))
			Models.lantern(g, Vector3(-0.3, 2.6, 1.25))
		"saw":
			for x: float in [-3.2, 0, 3.2]: g.beam("timberv", Vector3(x, 0, 2.0), Vector3(x, 3.3, 2.0), 0.24, 0.24, DK); g.beam("timberv", Vector3(x, 0, -2.0), Vector3(x, 3.3, -2.0), 0.24, 0.24, DK)
			for z: float in [-2.0, 2.0]: g.beam("timber", Vector3(-3.5, 3.3, z), Vector3(3.5, 3.3, z), 0.22, 0.28, DK)
			Models.roof(g, 6.8, 4.2, 3.4, 1.5); for i in 24: g.at("timberv", Vector3(-3.4 + i * 0.29, 1.5, -2.05), Vector3(0.26, 2.9, 0.08), g.vary(Color.WHITE, 0.2))
			g.at("timber", Vector3(0.3, 0.85, 0.3), Vector3(4.6, 0.18, 1.3), DK); for x: float in [-1.8, 0.3, 2.4]: g.at("timber", Vector3(x, 0.42, 0.3), Vector3(0.2, 0.85, 1.2), DK)
			Camp.trunk(g, Vector3(-0.2, 1.25, 0.3), Vector3(3.0, 1.25, 0.3), 0.3); logs(g, Vector3(-3.4, 0, 3.0), 2.0, 0.22, 3); boiler(g, Vector3(-2.4, 0.95, -1.1), 1.5, 0.42, 3.3); for i in 9: g.at("plankphoto", Vector3(2.6, 0.12 + i * 0.09, 2.9), Vector3(2.0, 0.07, 0.9), g.vary(Color(1.3, 1.15, 0.9), 0.15), 0.05 * sin(i))
			Models.lantern(g, Vector3(0, 2.75, 1.85))
		"steelw":
			stone(g, 6.8, 4.8, 3.7, "brick"); Models.gable(g, 6.6, 4.7, 3.7, 1.9); Models.roof(g, 6.6, 4.7, 3.7, 1.9); g.quad("glow", Vector3(-0.2, 0.3, 2.47), Vector3(2.4, 0.3, 2.47), Vector3(2.4, 2.6, 2.47), Vector3(-0.2, 2.6, 2.47), Color(1.0, 0.34, 0.08)); g.beam("iron", Vector3(-0.5, 2.75, 2.5), Vector3(2.7, 2.75, 2.5), 0.3, 0.32); for i in 5: g.at("timberv", Vector3(2.75 + i * 0.16, 1.5, 2.62), Vector3(0.15, 2.5, 0.09), DK)
			win(g, -2.0, 2.0, 2.45, 0, 1.0, 1.4); for x: float in [-2, 0, 2]: win(g, x, 2.0, -2.45, 1, 1.0, 1.4)
			g.lathe("brick", at(Vector3(-2.3, 0, -1.6)), V([[1.05, 0], [1.05, 4.0], [0.85, 4.6], [0.55, 11.2], [0.72, 11.4], [0.72, 11.8], [0.44, 11.8], [0.4, 10.8]]), 24); for y in [5.6, 7.6, 9.6]: g.lathe("iron", at(Vector3(-2.3, y, -1.6)), V([[lerpf(0.85, 0.55, (y - 4.6) / 6.6) + 0.05, 0], [lerpf(0.85, 0.55, (y - 4.6) / 6.6) + 0.05, 0.14]]), 24)
			for i in 8: Camp.girder(g, Vector3(0.6 + r.randf(), 0.15 + i * 0.12, 3.5 + r.randf_range(-0.3, 0.3)), Vector3(3.6 + r.randf() * 0.3, 0.15 + i * 0.12, 3.5 + r.randf_range(-0.3, 0.3)), 0.2, r.randf() * 0.4)
			Models.lantern(g, Vector3(-0.6, 2.2, 2.75))
		"depot":
			shed(g, 7.2, 5.4, 3.1, 3.2, 0.3); for s: float in [-1.0, 1.0]: for i in 5: g.at("timberv", Vector3(s * (0.16 + i * 0.27), 1.55, 2.86), Vector3(0.25, 2.5, 0.08), Color(0.85, 0.5, 0.36))
			for s: float in [-1.0, 1.0]: g.beam("iron", Vector3(s * 0.1, 0.6, 2.93), Vector3(s * 1.35, 2.5, 2.93), 0.04, 0.12)
			win(g, 0, 4.3, 2.0, 0, 0.7, 0.7) if false else null; crates(g, Vector3(-3.2, 0, 3.5), 5); Camp.crate(g, at(Vector3(2.4, 0.4, 3.5), 0.3), 0.8); Models.lantern(g, Vector3(1.75, 2.3, 3.0)); for s: float in [-1.0, 1.0]: win(g, s * 3.63, 4.2, 0, 2 if s > 0 else 3, 0.7, 0.8, s > 0)
		"lodge":
			shed(g, 5.4, 4.2, 2.6, 2.6); door(g, 0.6, 0.5, 2.1); win(g, -1.4, 1.9, 2.18); win(g, 2.78, 1.9, 0, 2); Models.chimney(g, Vector3(-1.9, 3.1, -0.9), 2.4, 0.7)
			for q in 2: # hides stretched to dry
				var x0 := -3.3 + q * 5.2; g.beam("timberv", Vector3(x0, 0, 2.6), Vector3(x0, 2.1, 2.6), 0.1, 0.1, DK); g.beam("timberv", Vector3(x0 + 1.4, 0, 2.9), Vector3(x0 + 1.4, 2.1, 2.9), 0.1, 0.1, DK); g.beam("timber", Vector3(x0 - 0.1, 2.0, 2.6), Vector3(x0 + 1.5, 2.0, 2.9), 0.08, 0.1, DK); g.beam("timber", Vector3(x0 - 0.1, 0.5, 2.6), Vector3(x0 + 1.5, 0.5, 2.9), 0.06, 0.08, DK)
				g.quad("cloth", Vector3(x0 + 0.15, 0.6, 2.66), Vector3(x0 + 1.25, 0.6, 2.9), Vector3(x0 + 1.15, 1.95, 2.88), Vector3(x0 + 0.25, 1.95, 2.68), Color(0.8, 0.52, 0.34)); g.quad("cloth", Vector3(x0 + 1.25, 0.6, 2.88), Vector3(x0 + 0.15, 0.6, 2.64), Vector3(x0 + 0.25, 1.95, 2.66), Vector3(x0 + 1.15, 1.95, 2.86), Color(0.7, 0.45, 0.3))
			for i in 5: g.pipe("timber", Vector3(-2.6 + i * 0.25, 0.1, 3.4), Vector3(-2.5 + i * 0.25, 1.7, 2.3), 0.035, DK)
		"hothouse":
			g.at("slate", Vector3(0, 0.3, 0), Vector3(7.4, 1.1, 5.2)); var N := 10
			for k in 9: # ribs
				var z := -2.5 + k * 0.625; var prev := Vector3(-3.6, 0.8, z)
				for i in range(1, N + 1): var a := PI * i / N; var p := Vector3(-cos(a) * 3.6, 0.8 + sin(a) * 2.9, z); g.beam("iron", prev, p, 0.07, 0.09, Color(1.6, 1.7, 1.6)); prev = p
			for i in N: var a := PI * i / N; var b := PI * (i + 1) / N; var A := Vector3(-cos(a) * 3.55, 0.8 + sin(a) * 2.85, 0); var B := Vector3(-cos(b) * 3.55, 0.8 + sin(b) * 2.85, 0); var c := Color(0.34, 0.42, 0.16) * (0.9 if i in [0, 1, 8, 9] else 0.35); g.quad("glow", A + Vector3(0, 0, -2.5), A + Vector3(0, 0, 2.5), B + Vector3(0, 0, 2.5), B + Vector3(0, 0, -2.5), c)
			for i in range(3, 7): var a := PI * (i + 0.5) / N; g.box("snowflat", Transform3D(Basis(Vector3.BACK, PI / 2 - a), Vector3(-cos(a) * 3.68, 0.8 + sin(a) * 2.98, 0)), Vector3(1.1, 0.12, 4.6))
			for s: float in [-1.0, 1.0]:
				for i in 9:
					var x := -3.2 + i * 0.8; var h := sqrt(maxf(0.0, 1.0 - pow(x / 3.6, 2))) * 2.85; g.beam("iron", Vector3(x, 0.8, s * 2.5), Vector3(x, 0.8 + h, s * 2.5), 0.06, 0.08, Color(1.6, 1.7, 1.6))
					if i == 8 or (s > 0 and i in [3, 4]): continue
					var h2 := sqrt(maxf(0.0, 1.0 - pow((x + 0.8) / 3.6, 2))) * 2.85; var P := [Vector3(x, 0.8, s * 2.48), Vector3(x + 0.8, 0.8, s * 2.48), Vector3(x + 0.8, 0.8 + h2, s * 2.48), Vector3(x, 0.8 + h, s * 2.48)]
					if s < 0: P.reverse()
					g.quad("glow", P[0], P[1], P[2], P[3], Color(0.3, 0.38, 0.14))
			door(g, 0, 0.6, 2.5, Color(-1, 0, 0), 1.2); boiler(g, Vector3(-3.0, 0.95, -3.2), 1.6, 0.42, 3.2)
		"infirm":
			stone(g, 7.4, 5.2, 4.0, "brick"); Models.gable(g, 7.2, 5.1, 4.0, 2.4); Models.roof(g, 7.2, 5.1, 4.0, 2.4); door(g, 0, 0.3, 2.6, Color(0.9, 0.95, 0.95), 1.3); for s: float in [-1.0, 1.0]: for i in 2: win(g, s * (1.7 + i * 1.3), 2.0, 2.62, 0, 0.75, 1.3)
			for s: float in [-1.0, 1.0]: win(g, s * 2.2, 2.0, -2.62, 1, 0.9, 1.3); win(g, s * 3.72, 2.0, 0, 2 if s > 0 else 3, 0.9, 1.3)
			g.at("cloth", Vector3(0, 3.35, 2.78), Vector3(1.5, 1.1, 0.06), Color(1.9, 1.9, 1.85)); g.at("teal", Vector3(0, 3.35, 2.83), Vector3(0.26, 0.86, 0.04)); g.at("teal", Vector3(0, 3.35, 2.83), Vector3(0.86, 0.26, 0.04)); Models.chimney(g, Vector3(2.5, 4.0, -0.8), 3.0); crates(g, Vector3(2.0, 0, 3.6), 3, true)
		"shop":
			shed(g, 6.8, 4.8, 3.0, 2.8); door(g, -2.0, 0.5, 2.4); for x: float in [0.0, 1.3, 2.6]: win(g, x, 2.05, 2.48, 0, 1.0, 1.5)
			win(g, -2.2, 2.0, -2.48, 1); win(g, 1.0, 2.0, -2.48, 1, 1.3, 1.4); win(g, 3.48, 2.0, 0, 2, 1.2, 1.4); Models.chimney(g, Vector3(-2.4, 3.5, -1.0), 2.7)
			Camp.gear(g, at(Vector3(0.6, 4.35, 2.75)), 0.62, "brass"); g.beam("timber", Vector3(0.6, 3.4, 2.6), Vector3(0.6, 5.0, 2.6), 0.14, 0.14, DK); g.pipe("steel", Vector3(3.0, 0.5, 3.3), Vector3(3.0, 1.5, 3.3), 0.06); g.at("timber", Vector3(2.6, 0.75, 3.4), Vector3(1.6, 0.1, 0.8), DK); for s: float in [-0.7, 0.7]: g.at("timber", Vector3(2.6 + s, 0.38, 3.4), Vector3(0.1, 0.75, 0.7), DK)
		"post":
			g.lathe("slate", at(Vector3.ZERO), V([[1.9, -0.4], [1.85, 0.3], [1.3, 0.42]]), 28); g.lathe("bronze", at(Vector3.ZERO), V([[0.95, 0.4], [0.95, 0.7], [0.62, 0.95], [0.55, 2.6], [0.8, 2.8], [0.8, 3.2], [0.5, 3.5], [0.36, 4.2], [0.5, 4.3], [0.5, 4.6], [0.3, 4.6]]), 28); for y in [1.3, 2.1]: g.lathe("iron", at(Vector3(0, y, 0)), V([[0.6, 0], [0.68, 0.03], [0.68, 0.14], [0.6, 0.17]]), 28)
			for k in 4: var a := k * PI / 2 + PI / 4; var o := Vector3(sin(a), 0, cos(a)); Tower.bend(g, "bronze", [Vector3(0, 2.95, 0) + o * 0.7, Vector3(0, 2.95, 0) + o * 2.3, o * 2.3 + Vector3(0, 0.0, 0)], 0.2); g.quad("glow", o * 2.3 + Vector3(-0.1, 0.5, 0.22), o * 2.3 + Vector3(0.1, 0.5, 0.22), o * 2.3 + Vector3(0.1, 0.9, 0.22), o * 2.3 + Vector3(-0.1, 0.9, 0.22), Color(1, 0.4, 0.1))
			Tower.valve(g, Vector3(0, 1.8, 0.85), Vector3(0, 0, 1), 0.36); Tower.dial(g, at(Vector3(0, 3.0, 0.76)), 0.24); Models.lantern(g, Vector3(0.85, 2.0, 0.6))
		"scouts":
			lattice(g, 2.0, 1.5, 0.0, 6.4, 3, "timber", 0.24, Vector3(1.5, 0, -0.6)); g.at("plankphoto", Vector3(1.5, 6.45, -0.6), Vector3(3.1, 0.14, 3.1), DK); g.at("snowflat", Vector3(1.5, 6.55, -0.6), Vector3(2.9, 0.06, 2.9)); for k in 4: var a := k * PI / 2; var o := Vector3(sin(a), 0, cos(a)); var s := Vector3(cos(a), 0, -sin(a)); g.beam("timber", Vector3(1.5, 7.4, -0.6) + o * 1.5 - s * 1.5, Vector3(1.5, 7.4, -0.6) + o * 1.5 + s * 1.5, 0.08, 0.12, DK); g.beam("timberv", Vector3(1.5, 6.4, -0.6) + o * 1.5 + s * 1.5, Vector3(1.5, 8.6, -0.6) + o * 1.5 + s * 1.5, 0.12, 0.12, DK)
			g.lathe("roof", Transform3D(Basis(Vector3.UP, PI / 4), Vector3(1.5, 8.5, -0.6)), V([[2.4, 0], [2.4, 0.1], [0.05, 1.5]]), 4); g.lathe("snowflat", Transform3D(Basis(Vector3.UP, PI / 4), Vector3(1.5, 8.62, -0.6)), V([[2.2, 0], [2.1, 0.14], [0.05, 1.5]]), 4); g.pipe("timberv", Vector3(1.5, 9.9, -0.6), Vector3(1.5, 12.2, -0.6), 0.05, DK); g.quad("cloth", Vector3(1.55, 11.2, -0.6), Vector3(3.0, 11.3, -0.5), Vector3(3.0, 12.0, -0.5), Vector3(1.55, 12.1, -0.6), Color(1.5, 0.4, 0.2)); g.quad("cloth", Vector3(3.0, 11.3, -0.52), Vector3(1.55, 11.2, -0.62), Vector3(1.55, 12.1, -0.62), Vector3(3.0, 12.0, -0.52), Color(1.5, 0.4, 0.2))
			for i in 13: g.beam("timber", Vector3(0.95, 0.4 + i * 0.47, 1.1 - i * 0.03), Vector3(1.6, 0.4 + i * 0.47, 1.1 - i * 0.03), 0.05, 0.05, DK)
			for s: float in [0.95, 1.6]: g.beam("timber", Vector3(s, 0, 1.15), Vector3(s, 6.5, 0.75), 0.07, 0.09, DK)
			g.box("cloth", Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(-2.0, 1.3, 0.7)), Vector3(3.2, 0.08, 2.4)); g.box("cloth", Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(-2.0, 1.3, -1.2)), Vector3(3.2, 0.08, 2.4)); crates(g, Vector3(-3.0, 0, 2.6), 3); Models.lantern(g, Vector3(1.5, 7.7, 0.7)); Models.lantern(g, Vector3(-0.4, 1.5, 1.5))
		"yard":
			shed(g, 5.0, 3.6, 2.5, 2.0, 0.3); for s: float in [-1.0, 1.0]: for i in 4: g.at("timberv", Vector3(s * (0.16 + i * 0.27), 1.35, 1.96), Vector3(0.25, 2.1, 0.08), Color(0.7, 0.62, 0.5))
			Models.lantern(g, Vector3(1.6, 2.1, 2.1)); win(g, -1.8, 1.8, 1.9, 0, 0.7, 0.8)
			for q: float in [-2.2, 1.6]: # loaded sleds waiting
				for s: float in [-0.5, 0.5]: g.beam("timber", Vector3(q + s, 0.12, 2.7), Vector3(q + s, 0.12, 5.0) if false else Vector3(q + s, 0.12, 4.3), 0.08, 0.1, DK); g.beam("timber", Vector3(q + s, 0.12, 4.3), Vector3(q + s, 0.5, 4.75), 0.07, 0.09, DK)
				for i in 5: g.at("plankphoto", Vector3(q, 0.34, 2.8 + i * 0.36), Vector3(1.2, 0.05, 0.32), DK)
				Camp.crate(g, at(Vector3(q, 0.72, 3.1), 0.1), 0.7); g.loft("cloth", [[q, 0.36, 3.95, 0.45, 0.36], [q, 0.75, 3.95, 0.48, 0.4], [q, 0.95, 3.95, 0.25, 0.22], [q, 0.97, 3.95, 0, 0]], 14, Color(0.75, 0.66, 0.52))
		"school":
			shed(g, 6.8, 4.6, 2.9, 2.6); door(g, 0, 0.5, 2.3, Color(0.35, 0.75, 0.8)); for s: float in [-1.0, 1.0]: win(g, s * 1.6, 2.0, 2.38, 0, 0.9, 1.3); win(g, s * 2.7, 2.0, 2.38, 0, 0.7, 1.3); win(g, s * 1.8, 2.0, -2.38, 1, 0.9, 1.3); win(g, s * 3.48, 2.0, 0, 2 if s > 0 else 3, 0.9, 1.3)
			lattice(g, 0.75, 0.75, 5.6, 7.3, 1, "timber", 0.14, Vector3(1.6, 0, 0)); g.lathe("roof", Transform3D(Basis(Vector3.UP, PI / 4), Vector3(1.6, 7.3, 0)), V([[1.1, 0], [1.1, 0.08], [0.04, 1.2]]), 4); g.lathe("bell", at(Vector3(1.6, 6.3, 0)), V([[0.34, 0], [0.3, 0.12], [0.2, 0.45], [0.06, 0.6]]), 20); Models.chimney(g, Vector3(-2.4, 3.4, -1.0), 2.5, 0.7); g.loft("snowflat", [[3.6, 0, 3.4, 0.5, 0.5], [3.6, 0.5, 3.4, 0.46, 0.46], [3.6, 0.8, 3.4, 0.3, 0.3], [3.6, 1.15, 3.4, 0.3, 0.3], [3.6, 1.35, 3.4, 0.0, 0.0]], 16)
		"cairn":
			for i in 11:
				var a := i * 2.4; var d := 0.8 + sqrt(i) * 0.95; var c := Vector3(sin(a) * d, 0, cos(a) * d * 0.85); var s := r.randf_range(0.75, 1.15); var y := 0.0
				for k in 6: var q := lerpf(0.5, 0.16, k / 5.0) * s; g.ball("slate", c + Vector3(r.randfn(0, 0.03), y + q * 0.42, r.randfn(0, 0.03)), Vector3(q, q * 0.5, q * r.randf_range(0.8, 1.0)), g.vary(Color(1.3, 1.3, 1.35), 0.25), 0, 9); y += q * 0.78
				g.ball("snowflat", c + Vector3(0, y + 0.02, 0), Vector3(0.12, 0.05, 0.12) * s, Color.WHITE, 0, 8); if i % 3 == 0: Models.lantern(g, c + Vector3(0.55, 0.12, 0.45))
			for k in range(1, 13): # low rail, open at the front
				var a := k * TAU / 14 + 0.22; var b := a + TAU / 14; var P := Vector3(sin(a) * 4.0, 0, cos(a) * 3.6); g.beam("timberv", P + Vector3(0, -0.2, 0), P + Vector3(r.randfn(0, 0.05), 1.0, 0), 0.1, 0.1, DK)
				if k < 12: g.beam("timber", P + Vector3(0, 0.75, 0), Vector3(sin(b) * 4.0, 0.72, cos(b) * 3.6), 0.05, 0.09, DK)
		"song":
			shed(g, 7.0, 4.8, 2.9, 2.9); door(g, 0, 0.5, 2.4, Color(1.2, 0.5, 0.3), 1.5); for s: float in [-1.0, 1.0]: win(g, s * 2.2, 2.0, 2.48, 0, 1.3, 1.3); win(g, s * 3.58, 2.0, 0, 2 if s > 0 else 3, 1.0, 1.3); win(g, s * 2, 2.0, -2.48, 1)
			Models.chimney(g, Vector3(-2.4, 3.4, -1.0), 2.8); for i in 17: g.ball("glow", Vector3(-3.7 + i * 0.4625, 3.15 - 0.18 * absf(sin(i * PI / 4)), 3.05), Vector3.ONE * 0.07, Color(1.0, 0.5, 0.18), 0, 7)
			g.at("timber", Vector3(2.0, 3.6, 3.1), Vector3(1.5, 0.75, 0.08), Color(0.9, 0.55, 0.3)); g.beam("iron", Vector3(2.0, 4.0, 2.4), Vector3(2.0, 4.0, 3.1), 0.05, 0.05)
			for i in 3: g.lathe("timberv", at(Vector3(-3.0 + i * 0.75, 0, 3.3)), V([[0.28, 0], [0.36, 0.42], [0.28, 0.85], [0, 0.82]]), 14, g.vary(Color.WHITE, 0.2)); g.lathe("iron", at(Vector3(-3.0 + i * 0.75, 0.2, 3.3)), V([[0.34, 0], [0.35, 0.05]]), 14)
		"hall":
			stone(g, 7.8, 5.6, 3.9); Models.gable(g, 7.6, 5.5, 3.9, 3.0); Models.roof(g, 7.6, 5.5, 3.9, 3.0); door(g, 0, 0.3, 2.8, Color(0.5, 0.7, 0.8), 1.7); for s: float in [-1.0, 1.0]: for i in 2: win(g, s * (1.75 + i * 1.25), 2.1, 2.82, 0, 0.7, 1.7)
			for s: float in [-1.0, 1.0]: win(g, s * 2.4, 2.1, -2.82, 1, 0.8, 1.7); win(g, s * 3.92, 2.1, 0, 2 if s > 0 else 3, 0.8, 1.7)
			lattice(g, 0.95, 0.95, 6.5, 8.6, 1, "timber", 0.16); g.lathe("glow", at(Vector3(0, 6.95, 0)), V([[0.35, 0], [0.5, 0.35], [0.42, 1.0], [0.15, 1.25]]), 12, Color(1.0, 0.45, 0.14)); g.lathe("roof", Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 8.6, 0)), V([[1.4, 0], [1.4, 0.1], [0.04, 1.6]]), 4); g.lathe("snowflat", Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 8.7, 0)), V([[1.25, 0], [1.2, 0.1], [0.04, 1.55]]), 4); Models.chimney(g, Vector3(-2.9, 3.9, -1.2), 3.0)
		"watch":
			stone(g, 4.6, 4.2, 2.7); g.at("timber", Vector3(0, 2.8, 0), Vector3(5.6, 0.3, 5.2), DK); for s: float in [-1.0, 1.0]: for i in 19: g.at("timberv", Vector3(-2.6 + i * 0.285, 4.1, s * 2.4), Vector3(0.26, 2.4, 0.1), g.vary(Color.WHITE, 0.2)); if i < 17: g.at("timberv", Vector3(s * 2.62, 4.1, -2.3 + i * 0.285), Vector3(0.1, 2.4, 0.26), g.vary(Color.WHITE, 0.2))
			for s: float in [-1.0, 1.0]: win(g, s * 1.2, 4.2, 2.48, 0, 0.9, 0.7); win(g, s * 2.7, 4.2, 0, 2 if s > 0 else 3, 1.2, 0.7); g.beam("timber", Vector3(s * 2.1, 1.5, 2.1), Vector3(s * 2.6, 2.7, 2.5), 0.16, 0.18, DK)
			g.lathe("roof", Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 5.25, 0)), V([[4.3, 0], [4.3, 0.12], [0.3, 2.3]]), 4); g.lathe("snowflat", Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 5.42, 0)), V([[4.05, 0], [3.95, 0.16], [0.4, 2.2], [0, 2.3]]), 4); door(g, 0, 0.2, 2.1, Color(0.4, 0.5, 0.6)); Models.chimney(g, Vector3(1.2, 5.0, -1.0), 2.2, 0.6)
			g.pipe("timberv", Vector3(-2.7, 0, 2.9), Vector3(-2.7, 5.4, 2.9), 0.07, DK); g.quad("cloth", Vector3(-2.62, 3.6, 2.9), Vector3(-1.7, 3.6, 2.98), Vector3(-1.7, 5.2, 2.98), Vector3(-2.62, 5.3, 2.9), Color(0.35, 0.5, 0.75)); g.quad("cloth", Vector3(-1.7, 3.6, 2.96), Vector3(-2.62, 3.6, 2.88), Vector3(-2.62, 5.3, 2.88), Vector3(-1.7, 5.2, 2.96), Color(0.35, 0.5, 0.75))
	return g

const SIZE := { bunk = 0.80, cook = 0.76, foundry = 0.52, tent = 1.0, medic = 1.0 } ## the five older models were made for a roomier town
static func size(type: String) -> float: return SIZE.get(type, 1.0)
static func moving(type: String) -> Array: # parts that turn while the place is working: [mesh, position, axis, turns a second]
	var g := Geo.new(3)
	match type:
		"drill": Camp.gear(g, at(Vector3.ZERO), 0.7, "iron"); return [[g, Vector3(0.95, 1.9, -0.35), Vector3.BACK, 0.35]]
		"mine":
			for k in 24: var a := k * TAU / 24; var b := (k + 1) * TAU / 24; g.beam("iron", Vector3(0, sin(a), cos(a)) * 1.05, Vector3(0, sin(b), cos(b)) * 1.05, 0.14, 0.12); if k % 4 == 0: g.beam("iron", Vector3.ZERO, Vector3(0, sin(a), cos(a)) * 1.05, 0.06, 0.08)
			g.pipe("iron", Vector3(-0.4, 0, 0), Vector3(0.4, 0, 0), 0.12); return [[g, Vector3(-1.4, 8.5, -0.6), Vector3.RIGHT, 0.4]]
		"saw":
			g.lathe("steel", Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -0.02)), V([[0, 0], [0.62, 0], [0.62, 0.04], [0, 0.04]]), 36); for k in 28: var a := k * TAU / 28; g.box("steel", Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * 0.64), Vector3(0.1, 0.05, 0.03))
			return [[g, Vector3(-0.75, 1.05, 0.3), Vector3.BACK, 2.6]]
	return []

static func site(stage: int) -> Geo: # a plot being built on: 0 pegged out and stacked, 1 framed, 2 scaffolded
	var g := Geo.new(7); Models.lamps.clear(); var w := 6.6; var d := 4.8
	for sx: float in [-1.0, 1.0]: for sz: float in [-1.0, 1.0]: g.beam("timberv", Vector3(sx * w / 2, -0.2, sz * d / 2), Vector3(sx * w / 2, [0.9, 3.3, 5.0][stage], sz * d / 2), 0.18, 0.18, DK)
	g.at("slate", Vector3(0, 0.08, 0), Vector3(w + 0.3, 0.35, d + 0.3)); for i in 6: g.at("plankphoto", Vector3(4.0, 0.12 + i * 0.09, 1.2), Vector3(0.9, 0.07, 2.2), g.vary(Color(1.2, 1.1, 0.9), 0.15))
	logs(g, Vector3(-4.4, 0, -0.5), 2.2, 0.16, 3); Camp.crate(g, at(Vector3(3.6, 0.36, 3.0), 0.4), 0.7); Models.lantern(g, Vector3(-3.3, 1.0, 2.7))
	if stage >= 1:
		for s: float in [-1.0, 1.0]: for i in 6: var x := -w / 2 + i * w / 5; g.beam("timberv", Vector3(x, 0.2, s * d / 2), Vector3(x, 3.2, s * d / 2), 0.13, 0.15, g.vary(Color.WHITE, 0.15)); g.beam("timber", Vector3(x, 3.2, s * d / 2), Vector3(x, 5.4, 0), 0.11, 0.16, g.vary(Color.WHITE, 0.15))
		for s: float in [-1.0, 1.0]: g.beam("timber", Vector3(-w / 2, 3.2, s * d / 2), Vector3(w / 2, 3.2, s * d / 2), 0.18, 0.2, DK); g.beam("timber", Vector3(-w / 2, 0.4, s * d / 2), Vector3(-w / 2 + 1.3, 3.1, s * d / 2), 0.1, 0.12, DK); for i in 9: g.at("timberv", Vector3(s * w / 2, 1.2, -d / 2 + 0.2 + i * 0.3), Vector3(0.08, 2.0, 0.27), g.vary(Color.WHITE, 0.2))
		g.beam("timber", Vector3(-w / 2, 5.4, 0), Vector3(w / 2, 5.4, 0), 0.14, 0.2, DK)
	if stage == 2:
		for s: float in [-1.0, 1.0]: for y: float in [1.9, 3.7]: g.at("plankphoto", Vector3(0, y, s * (d / 2 + 0.75)), Vector3(w + 1.0, 0.06, 0.8), DK)
		for s: float in [-1.0, 1.0]: for i in 4: g.beam("timberv", Vector3(-w / 2 - 0.3 + i * (w + 0.6) / 3, -0.1, s * (d / 2 + 1.1)), Vector3(-w / 2 - 0.3 + i * (w + 0.6) / 3, 4.6, s * (d / 2 + 1.1)), 0.1, 0.1, DK)
		for i in 23: g.at("timberv", Vector3(-w / 2 + 0.1 + i * 0.285, 1.7, d / 2 + 0.02), Vector3(0.26, 2.9, 0.08), g.vary(Color.WHITE, 0.2)); g.at("timberv", Vector3(-w / 2 + 0.1 + i * 0.285, 1.7, -d / 2 - 0.02), Vector3(0.26, 2.9, 0.08), g.vary(Color.WHITE, 0.2))
	return g
