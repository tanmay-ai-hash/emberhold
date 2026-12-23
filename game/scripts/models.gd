class_name Models
extends RefCounted
## Emberhold's architecture: a brick bottle kiln, timber bunkhouses, a drum-shaped cookhouse and the Ox Foundry.

const WOOD := Color(0.95, 0.9, 0.85)
const DARK := Color(0.6, 0.55, 0.52)
const LAMP := Color(1.0, 0.31, 0.055)
static var lamps: Array[Vector3] = [] ## local lamp positions of the model last built

static func window(g: Geo, x: Transform3D, w: float, h: float, lit := true) -> void: # looks along local +Z
	if lit: g.quad("glow", x * Vector3(-w / 2, -h / 2, 0.02), x * Vector3(w / 2, -h / 2, 0.02), x * Vector3(w / 2, h / 2, 0.02), x * Vector3(-w / 2, h / 2, 0.02), LAMP)
	else: g.box("iron", x, Vector3(w, h, 0.03), Color(0.2, 0.25, 0.3))
	for s: float in [-1.0, 1.0]:
		g.box("timber", x * Transform3D(Basis(), Vector3(s * (w / 2 + 0.05), 0, 0.05)), Vector3(0.12, h + 0.2, 0.14), DARK)
		g.box("timber", x * Transform3D(Basis(), Vector3(0, s * (h / 2 + 0.05), 0.06)), Vector3(w + 0.34, 0.12, 0.18), DARK)
		g.box("timber", x * Transform3D(Basis(Vector3.UP, s * 0.25), Vector3(s * (w / 2 + 0.38), 0, 0.1)), Vector3(0.46, h + 0.1, 0.05), g.vary(g.accent, 0.12))
	g.box("timber", x * Transform3D(Basis(), Vector3(0, 0, 0.05)), Vector3(0.05, h, 0.06), DARK); g.box("timber", x * Transform3D(Basis(), Vector3(0, 0, 0.05)), Vector3(w, 0.05, 0.06), DARK)
	var sill := x * Vector3(0, -h / 2 + 0.03, 0.12)
	g.box("snowflat", Transform3D(x.basis, sill), Vector3(w + 0.2, 0.07, 0.16))

static var plain := false ## true: build a simple lantern into the mesh. false: only note where it hangs; main.gd puts the scanned one there
static func lantern(g: Geo, p: Vector3) -> void:
	lamps.append(p + Vector3(0, 0.12, 0)); if not plain: return
	g.lathe("glow", Transform3D(Basis(), p), PackedVector2Array([Vector2(0.09, 0), Vector2(0.11, 0.12), Vector2(0.08, 0.26)]), 8, LAMP)
	g.lathe("iron", Transform3D(Basis(), p + Vector3(0, 0.26, 0)), PackedVector2Array([Vector2(0.17, 0), Vector2(0.05, 0.12), Vector2(0, 0.14)]), 8); g.lathe("iron", Transform3D(Basis(), p + Vector3(0, -0.05, 0)), PackedVector2Array([Vector2(0, 0), Vector2(0.12, 0), Vector2(0.12, 0.05)]), 8)
	for i in 4: g.beam("iron", p + Vector3(sin(i * PI / 2) * 0.11, -0.02, cos(i * PI / 2) * 0.11), p + Vector3(sin(i * PI / 2) * 0.09, 0.27, cos(i * PI / 2) * 0.09), 0.018, 0.018)

static func roof(g: Geo, w: float, d: float, y: float, rise: float, cover := 0.34) -> void: # ridge along X
	var o := 0.55; var hw := w / 2 + o; var run := d / 2 + o; var drop := rise * o / (d / 2)
	for s: float in [-1.0, 1.0]:
		var lo := Vector3(0, y - drop, s * run); var hi := Vector3(0, y + rise, 0); var dir := (hi - lo).normalized(); var len := lo.distance_to(hi); var n := dir.cross(Vector3.RIGHT) * -s
		if n.y < 0: n = -n
		var rows := int(len / 0.42)
		for r in rows + 1: # overlapping courses give the eaves and gables a real edge
			var p := lo + dir * (r * len / rows); var x := Transform3D(Basis(Vector3.RIGHT, n, Vector3.RIGHT.cross(n)).rotated(Vector3.RIGHT, s * 0.06), p + n * 0.05)
			g.box("roof", x, Vector3(hw * 2 + g.rng.randf_range(-0.08, 0.08), 0.07, 0.56), g.vary(Color.WHITE, 0.15))
		var a := lo + Vector3(-hw + 0.1, 0, 0) + n * 0.1; var b := lo + Vector3(hw - 0.1, 0, 0) + n * 0.1; var c := hi + Vector3(hw - 0.1, 0, 0) + n * 0.1; var e := hi + Vector3(-hw + 0.1, 0, 0) + n * 0.1
		a += dir * 0.12; b += dir * 0.12
		if s > 0: g.snow(a, b, c, e, cover)
		else: g.snow(b, a, e, c, cover)
		g.icicles(lo + Vector3(-hw, 0, 0), lo + Vector3(hw, 0, 0), int(w * 2.2))
		for q: float in [-1.0, 1.0]: g.beam("timber", lo + Vector3(q * (hw + 0.02), -0.05, 0), hi + Vector3(q * (hw + 0.02), 0.02, 0), 0.09, 0.3, DARK)
	var k := int(w / 1.1)
	for i in k + 1:
		var px := -w / 2 + w * i / k
		for s: float in [-1.0, 1.0]: g.beam("timber", Vector3(px, y - 0.06, s * (d / 2 - 0.1)), Vector3(px, y - drop - 0.1, s * (run - 0.05)), 0.12, 0.14, DARK)

static func chimney(g: Geo, p: Vector3, h: float, w := 0.8) -> void:
	g.at("brick", p + Vector3(0, h / 2, 0), Vector3(w, h, w)); g.at("brick", p + Vector3(0, h + 0.08, 0), Vector3(w + 0.22, 0.2, w + 0.22)); g.at("brick", p + Vector3(0, h - 0.35, 0), Vector3(w + 0.12, 0.12, w + 0.12))
	for s: float in [-1.0, 1.0]: g.lathe("iron", Transform3D(Basis(), p + Vector3(s * w * 0.22, h + 0.18, 0)), PackedVector2Array([Vector2(0.13, 0), Vector2(0.16, 0.45), Vector2(0.1, 0.46), Vector2(0.1, 0.1)]), 10)

static func walls(g: Geo, w: float, d: float, y0: float, h: float) -> void:
	for s: float in [-1.0, 1.0]:
		var x := -w / 2
		while x < w / 2:
			var bw := g.rng.randf_range(0.2, 0.32); g.at("timberv", Vector3(x + bw / 2, y0 + h / 2 + g.rng.randf_range(-0.03, 0.03), s * d / 2), Vector3(bw - 0.015, h, 0.1 + g.rng.randf() * 0.05), g.vary(WOOD, 0.22)); x += bw
		var z := -d / 2
		while z < d / 2:
			var bw := g.rng.randf_range(0.2, 0.32); g.at("timberv", Vector3(s * w / 2, y0 + h / 2, z + bw / 2), Vector3(0.1 + g.rng.randf() * 0.05, h, bw - 0.015), g.vary(WOOD, 0.22)); z += bw
	var n := int(w / 2.4)
	for s: float in [-1.0, 1.0]:
		for i in n + 1: g.at("timberv", Vector3(-w / 2 + w * i / n, y0 + h / 2, s * (d / 2 + 0.07)), Vector3(0.24, h, 0.22), DARK)
		g.beam("timber", Vector3(-w / 2 - 0.1, y0 + h - 0.12, s * (d / 2 + 0.08)), Vector3(w / 2 + 0.1, y0 + h - 0.12, s * (d / 2 + 0.08)), 0.24, 0.26, DARK); g.beam("timber", Vector3(-w / 2 - 0.1, y0 + 0.12, s * (d / 2 + 0.08)), Vector3(w / 2 + 0.1, y0 + 0.12, s * (d / 2 + 0.08)), 0.24, 0.24, DARK)

static func gable(g: Geo, w: float, d: float, y: float, rise: float) -> void:
	for s: float in [-1.0, 1.0]:
		var z := -d / 2
		while z < d / 2 - 0.05:
			var bw := 0.27; var h := rise * (1.0 - absf(z + bw / 2) / (d / 2)); g.at("timberv", Vector3(s * w / 2, y + h / 2, z + bw / 2), Vector3(0.12, h, bw - 0.015), g.vary(WOOD, 0.22)); z += bw
		g.beam("timber", Vector3(s * (w / 2 + 0.08), y, 0), Vector3(s * (w / 2 + 0.08), y + rise, 0), 0.2, 0.2, DARK); g.beam("timber", Vector3(s * (w / 2 + 0.08), y, -d / 2), Vector3(s * (w / 2 + 0.08), y, d / 2), 0.2, 0.24, DARK)

static func bunkhouse(sd: int) -> Geo:
	var g := Geo.new(sd); lamps.clear(); var w := 9.6; var d := 5.6; var h := 3.0; var y := 0.75; var rise := 3.0
	g.at("slate", Vector3(0, y / 2 - 0.3, 0), Vector3(w + 0.4, y + 0.6, d + 0.4)); walls(g, w, d, y, h); gable(g, w, d, y + h, rise); roof(g, w, d, y + h, rise)
	for s: float in [-1.0, 1.0]:
		for i in 3:
			if s > 0 and i == 1: continue
			window(g, Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI), Vector3((i - 1) * 3.0, y + 1.65, s * (d / 2 + 0.1))), 0.9, 1.15, g.rng.randf() > 0.12)
		window(g, Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(s * (w / 2 + 0.09), y + h + 0.85, 0.0)), 0.7, 0.8); window(g, Transform3D(Basis(Vector3.UP, s * PI / 2), Vector3(s * (w / 2 + 0.09), y + 1.6, 1.3 * s)), 0.8, 1.1)
	# porch and door
	g.at("timberv", Vector3(0, y + 1.1, d / 2 + 0.14), Vector3(1.15, 2.2, 0.1), g.accent); for i in 3: g.at("iron", Vector3(0, y + 0.4 + i * 0.7, d / 2 + 0.21), Vector3(1.0, 0.09, 0.04))
	for i in 3: g.at("slate", Vector3(0, y - 0.12 - i * 0.24, d / 2 + 0.55 + i * 0.34), Vector3(1.9, 0.24, 0.4 + 0.02 * i))
	for s: float in [-1.0, 1.0]: g.beam("timber", Vector3(s * 1.0, 0, d / 2 + 1.35), Vector3(s * 1.0, y + 2.35, d / 2 + 1.35), 0.16, 0.16, DARK); g.beam("timber", Vector3(s * 1.0, y + 1.7, d / 2 + 1.35), Vector3(s * 1.0, y + 2.75, d / 2 + 0.2), 0.1, 0.12, DARK)
	g.box("roof", Transform3D(Basis(Vector3.RIGHT, 0.32), Vector3(0, y + 2.62, d / 2 + 0.8)), Vector3(2.5, 0.1, 1.7)); g.snow(Vector3(-1.2, y + 2.44, d / 2 + 1.55), Vector3(1.2, y + 2.44, d / 2 + 1.55), Vector3(1.2, y + 2.92, d / 2 + 0.1), Vector3(-1.2, y + 2.92, d / 2 + 0.1), 0.24)
	lantern(g, Vector3(0.75, y + 1.85, d / 2 + 1.35)); chimney(g, Vector3(-2.7, y + h, -1.0), 4.0)
	# lean-to with split logs
	for i in 46: var r := g.rng.randf_range(0.09, 0.14); var px := -w / 2 + 0.7 + (i % 12) * 0.25; var py := 0.18 + int(i / 12.0) * 0.23; g.pipe("timber", Vector3(px, py, -d / 2 - 1.05), Vector3(px, py, -d / 2 - 0.3), r, g.vary(WOOD, 0.3), -1, 7)
	g.box("roof", Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(-w / 2 + 2.0, 1.75, -d / 2 - 0.7)), Vector3(3.6, 0.08, 1.7)); g.snow(Vector3(-w / 2 + 3.7, 1.52, -d / 2 - 1.45), Vector3(-w / 2 + 0.3, 1.52, -d / 2 - 1.45), Vector3(-w / 2 + 0.3, 2.06, -d / 2), Vector3(-w / 2 + 3.7, 2.06, -d / 2), 0.25)
	for q in [0.35, 3.65]: g.beam("timber", Vector3(-w / 2 + q, 0, -d / 2 - 1.35), Vector3(-w / 2 + q, 1.55, -d / 2 - 1.35), 0.13, 0.13, DARK)
	# lagged steam main along the back wall
	g.pipe("cloth", Vector3(-0.6, 0.9, -d / 2 - 0.4), Vector3(w / 2 + 0.6, 0.9, -d / 2 - 0.4), 0.2, Color(0.8, 0.72, 0.6)); for i in 5: g.pipe("brass", Vector3(-0.4 + i * 1.2, 0.9, -d / 2 - 0.4), Vector3(-0.3 + i * 1.2, 0.9, -d / 2 - 0.4), 0.235)
	for i in 4: g.at("timber", Vector3(w / 2 + 0.9 + g.rng.randf() * 0.4, 0.35 + 0.62 * int(i / 3.0), -1.6 + (i % 3) * 0.85), Vector3(0.7, 0.62, 0.7), g.vary(WOOD, 0.2), g.rng.randf_range(-0.3, 0.3))
	return g

static func cookhouse(sd: int) -> Geo:
	var g := Geo.new(sd); lamps.clear(); var r := 4.4; var y := 3.3
	g.lathe("slate", Transform3D(), PackedVector2Array([Vector2(r + 0.35, -0.5), Vector2(r + 0.3, 0.5), Vector2(r, 0.62), Vector2(r - 0.1, y)]), 40)
	for i in 14: var a := i * TAU / 14; g.beam("timberv", Vector3(sin(a) * (r + 0.05), 0.5, cos(a) * (r + 0.05)), Vector3(sin(a) * r, y, cos(a) * r), 0.24, 0.24, DARK)
	g.lathe("timber", Transform3D(), PackedVector2Array([Vector2(r + 0.12, y - 0.3), Vector2(r + 0.12, y)]), 40, DARK)
	for k in 13: var f := k / 12.0; g.lathe("roof", Transform3D(), PackedVector2Array([Vector2(lerpf(r + 0.95, 1.1, f), y - 0.3 + f * 3.3), Vector2(lerpf(r + 0.98, 1.12, f), y - 0.2 + f * 3.3), Vector2(lerpf(r + 0.35, 0.8, f), y + 0.05 + f * 3.3)]), 40, g.vary(Color.WHITE, 0.15))
	g.lathe("snowflat", Transform3D(), PackedVector2Array([Vector2(r + 0.72, y - 0.12), Vector2(r + 0.7, y + 0.14), Vector2(r + 0.35, y + 0.42), Vector2(2.6, y + 2.05), Vector2(1.7, y + 2.6), Vector2(1.3, y + 2.75)]), 48)
	for i in 34: var a := g.rng.randf() * TAU; var l := g.rng.randf_range(0.2, 0.75); g.lathe("ice", Transform3D(Basis(), Vector3(sin(a) * (r + 0.95), y - 0.28 - l, cos(a) * (r + 0.95))), PackedVector2Array([Vector2(0.004, 0), Vector2(0.05, l)]), 5)
	g.lathe("brick", Transform3D(Basis(), Vector3(0, y + 2.6, 0)), PackedVector2Array([Vector2(1.15, 0), Vector2(0.95, 0.7), Vector2(0.72, 4.0), Vector2(0.9, 4.1), Vector2(0.9, 4.4), Vector2(0.55, 4.4), Vector2(0.5, 3.6)]), 24)
	for q in [1.2, 2.6]: g.lathe("iron", Transform3D(Basis(), Vector3(0, y + 2.6 + q, 0)), PackedVector2Array([Vector2(1.0 - q * 0.06, 0), Vector2(1.0 - q * 0.06, 0.12)]), 24)
	for i in 14:
		if i == 0: continue
		var a := (i + 0.5) * TAU / 14; if i % 2: window(g, Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * (r + 0.02) + Vector3(0, 1.95, 0)), 0.7, 1.0)
	g.at("timberv", Vector3(0.0, 1.35, r + 0.12), Vector3(1.5, 2.5, 0.14), Color(0.8, 0.45, 0.32)); lantern(g, Vector3(1.05, 2.2, r + 0.45)); g.beam("iron", Vector3(1.05, 2.62, r), Vector3(1.05, 2.62, r + 0.5), 0.05, 0.05)
	for i in 5: var a := 0.5 + i * 0.2; g.lathe("timberv", Transform3D(Basis(), Vector3(sin(a), 0, cos(a)) * (r + 1.0)), PackedVector2Array([Vector2(0.3, 0), Vector2(0.38, 0.45), Vector2(0.3, 0.9), Vector2(0, 0.86)]), 12, g.vary(WOOD, 0.2))
	return g

static func foundry(sd: int) -> Geo:
	var g := Geo.new(sd); lamps.clear(); var w := 15.0; var d := 9.0; var h := 5.4
	g.at("slate", Vector3(0, 0.1, 0), Vector3(w + 0.5, 1.0, d + 0.5))
	for s: float in [-1.0, 1.0]: g.at("brick", Vector3(0, h / 2, -d / 2), Vector3(w, h, 0.5)); g.at("brick", Vector3(s * w / 2, h / 2, 0), Vector3(0.5, h, d))
	for s: float in [-1.0, 1.0]: g.at("brick", Vector3(s * (w / 4 + 1.2), h / 2, d / 2), Vector3(w / 2 - 2.4, h, 0.5))
	g.at("brick", Vector3(0, h - 0.5, d / 2), Vector3(5.0, 1.0, 0.5)); g.beam("iron", Vector3(-2.8, h - 1.05, d / 2 + 0.12), Vector3(2.8, h - 1.05, d / 2 + 0.12), 0.5, 0.35)
	for i in 7: # buttresses
		var x := -w / 2 + w * i / 6.0; g.at("brick", Vector3(x, h / 2 - 0.2, -d / 2 - 0.35), Vector3(0.7, h - 0.4, 0.5))
		if absf(x) > 2.4: g.at("brick", Vector3(x, h / 2 - 0.2, d / 2 + 0.35), Vector3(0.7, h - 0.4, 0.5)); g.at("snowflat", Vector3(x, h - 0.36, d / 2 + 0.38), Vector3(0.72, 0.12, 0.5))
	# the forge mouth, with the sliding doors standing open
	g.quad("glow", Vector3(-2.4, 0.6, d / 2 - 1.8), Vector3(2.4, 0.6, d / 2 - 1.8), Vector3(2.4, h - 1.2, d / 2 - 1.8), Vector3(-2.4, h - 1.2, d / 2 - 1.8), Color(1.0, 0.34, 0.08))
	for s: float in [-1.0, 1.0]:
		for i in 7: g.at("timberv", Vector3(s * (2.7 + i * 0.32), 2.4, d / 2 + 0.36), Vector3(0.3, 3.9, 0.1), g.vary(WOOD, 0.2))
		g.beam("iron", Vector3(s * 2.55, 0.8, d / 2 + 0.45), Vector3(s * 4.75, 4.0, d / 2 + 0.45), 0.05, 0.16); window(g, Transform3D(Basis(), Vector3(s * 6.1, 2.7, d / 2 + 0.28)), 1.2, 2.0)
	for i in 5: window(g, Transform3D(Basis(Vector3.UP, PI), Vector3(-6 + i * 3.0, 2.8, -d / 2 - 0.28)), 1.3, 2.0)
	for i in 3: # sawtooth roof with lit north lights
		var x0 := -w / 2 + i * 5.0; var x1 := x0 + 5.0; var z := d / 2 + 0.4; var t := h + 2.4
		g.quad("roof", Vector3(x0, t, z), Vector3(x1, h, z), Vector3(x1, h, -z), Vector3(x0, t, -z)); g.quad("roof", Vector3(x1, h - 0.1, z), Vector3(x0, t - 0.1, z), Vector3(x0, t - 0.1, -z), Vector3(x1, h - 0.1, -z))
		g.quad("glow", Vector3(x0, h + 0.2, -z + 0.5), Vector3(x0, h + 0.2, z - 0.5), Vector3(x0, t - 0.2, z - 0.5), Vector3(x0, t - 0.2, -z + 0.5), Color(1.0, 0.42, 0.13)) if false else g.quad("glow", Vector3(x0, h + 0.2, -z + 0.5), Vector3(x0, h + 0.2, z - 0.5), Vector3(x0, t - 0.2, z - 0.5), Vector3(x0, t - 0.2, -z + 0.5), Color(0.5, 0.22, 0.07))
		for k in 9: g.beam("iron", Vector3(x0 - 0.03, h, -z + 0.5 + k * (2 * z - 1) / 8), Vector3(x0 - 0.03, t, -z + 0.5 + k * (2 * z - 1) / 8), 0.09, 0.09)
		for q: float in [-1.0, 1.0]: g.tri("brick", Vector3(x0, h, q * d / 2 + 0.24), Vector3(x1, h, q * d / 2 + 0.24), Vector3(x0, t, q * d / 2 + 0.24)) if q > 0 else g.tri("brick", Vector3(x1, h, q * d / 2 - 0.24), Vector3(x0, h, q * d / 2 - 0.24), Vector3(x0, t, q * d / 2 - 0.24))
		g.snow(Vector3(x0 + 0.15, t - 0.05, z - 0.1), Vector3(x1 - 0.1, h + 0.05, z - 0.1), Vector3(x1 - 0.1, h + 0.05, -z + 0.1), Vector3(x0 + 0.15, t - 0.05, -z + 0.1), 0.36)
	for s in [-4.5, 4.5]: # stacks
		g.lathe("brick", Transform3D(Basis(), Vector3(s, 0, -d / 2 - 1.4)), PackedVector2Array([Vector2(1.5, -0.3), Vector2(1.5, 1.6), Vector2(1.15, 2.0), Vector2(0.75, 13.0), Vector2(0.98, 13.3), Vector2(0.98, 13.8), Vector2(0.6, 13.8), Vector2(0.55, 12.6)]), 24)
		for q in 5: var yy := 3.2 + q * 2.1; var rr := lerpf(1.15, 0.75, (yy - 2) / 11) + 0.05; g.lathe("iron", Transform3D(Basis(), Vector3(s, yy, -d / 2 - 1.4)), PackedVector2Array([Vector2(rr, 0), Vector2(rr, 0.16)]), 24)
	# gantry crane over the yard
	for s in [-3.6, 3.6]: g.beam("iron", Vector3(s, 0, d / 2 + 5.2), Vector3(s, 5.6, d / 2 + 5.2), 0.34, 0.34); g.beam("iron", Vector3(s, 5.6, d / 2 + 5.6), Vector3(s, 5.6, d / 2), 0.3, 0.45); g.beam("iron", Vector3(s, 4.2, d / 2 + 5.2), Vector3(s, 5.5, d / 2 + 3.6), 0.16, 0.16)
	g.beam("iron", Vector3(-4.0, 5.95, d / 2 + 3.4), Vector3(4.0, 5.95, d / 2 + 3.4), 0.4, 0.5); g.at("brass", Vector3(0.9, 6.3, d / 2 + 3.4), Vector3(1.0, 0.6, 0.9)); g.pipe("iron", Vector3(0.9, 3.0, d / 2 + 3.4), Vector3(0.9, 6.0, d / 2 + 3.4), 0.035); g.lathe("brass", Transform3D(Basis(), Vector3(0.9, 1.7, d / 2 + 3.4)), PackedVector2Array([Vector2(0, 0), Vector2(0.55, 0.1), Vector2(0.7, 0.6), Vector2(0.55, 1.15), Vector2(0.12, 1.3), Vector2(0, 1.3)]), 20)
	for s in [-3.2, 3.2]: lantern(g, Vector3(s, 4.5, d / 2 + 5.0))
	return g

static func kiln() -> Geo:
	var g := Geo.new(3); lamps.clear()
	g.lathe("slate", Transform3D(), PackedVector2Array([Vector2(12.2, -0.6), Vector2(12.0, 0.55), Vector2(11.4, 0.7), Vector2(9.0, 0.72)]), 72)
	# outer hovel: a low ring of brick firing arches under a slate skirt
	g.lathe("brick", Transform3D(), PackedVector2Array([Vector2(8.8, 0.6), Vector2(8.6, 4.2), Vector2(8.9, 4.35), Vector2(8.9, 4.75), Vector2(8.4, 4.8)]), 72)
	for k in 9: var f := k / 8.0; g.lathe("roof", Transform3D(), PackedVector2Array([Vector2(lerpf(9.7, 6.7, f), 4.65 + f * 2.5), Vector2(lerpf(9.72, 6.72, f), 4.78 + f * 2.5), Vector2(lerpf(9.2, 6.3, f), 5.05 + f * 2.5)]), 72, g.vary(Color.WHITE, 0.15))
	for i in 12:
		var a := i * TAU / 12; var x := Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 8.75)
		var pts := [Vector3(-1.05, 0.9, 0.08), Vector3(1.05, 0.9, 0.08), Vector3(1.05, 2.3, 0.05), Vector3(0.72, 3.0, 0.04), Vector3(0, 3.3, 0.03), Vector3(-0.72, 3.0, 0.04), Vector3(-1.05, 2.3, 0.05)]
		var t := g.st("glow")
		for q in range(1, 6): 
			for p: Vector3 in [pts[0], pts[q + 1], pts[q]]: g._v(t, x * p, x.basis.z, Vector2(p.x, p.y) * 0.6, Color(1, 0.4, 0.1), 1.0)
		for q in 9: # arch ring of single bricks
			var b := PI * q / 8.0; g.box("brick", x * Transform3D(Basis(Vector3.BACK, b), Vector3(cos(b) * 1.22, 2.25 + sin(b) * 1.22, 0.12)), Vector3(0.42, 0.4, 0.4), g.vary(Color(0.8, 0.8, 0.8), 0.2))
		for s: float in [-1.0, 1.0]: g.box("brick", x * Transform3D(Basis(), Vector3(s * 1.22, 1.5, 0.12)), Vector3(0.42, 1.6, 0.4), Color(0.8, 0.8, 0.8))
		for q in 5: g.box("iron", x * Transform3D(Basis(), Vector3(-0.8 + q * 0.4, 1.75, 0.2)), Vector3(0.07, 1.8, 0.07), Color(0.3, 0.3, 0.3))
		g.box("iron", x * Transform3D(Basis(), Vector3(0, 0.95, 0.35)), Vector3(2.3, 0.14, 0.6))
		var m := a + TAU / 24; var bx := Transform3D(Basis(Vector3.UP, m), Vector3(sin(m), 0, cos(m)) * 9.0)
		g.box("brick", bx * Transform3D(Basis(Vector3.RIGHT, -0.07), Vector3(0, 2.4, 0.15)), Vector3(0.95, 4.2, 1.0)); g.box("slate", bx * Transform3D(Basis(), Vector3(0, 0.95, 0.35)), Vector3(1.2, 0.7, 1.3))
	# the bottle: a swelling belly drawn up into a neck
	var prof := PackedVector2Array()
	for p in [[6.8, 6.4], [7.15, 8.0], [7.2, 9.6], [6.95, 11.2], [6.35, 13.0], [5.5, 14.9], [4.6, 16.8], [3.85, 18.8], [3.3, 21.0], [2.95, 23.4], [2.75, 26.0], [2.72, 28.2], [3.15, 28.7], [3.2, 29.5], [2.95, 29.7], [2.35, 29.7], [2.2, 27.5], [2.1, 24.0]]: prof.append(Vector2(p[0], p[1]))
	g.lathe("brick", Transform3D(), prof, 72)
	for p in [[7.28, 8.7], [7.02, 11.1], [5.95, 14.1], [4.55, 17.1], [3.55, 20.4], [2.98, 24.0], [2.84, 26.8]]: # hoops, tightened with lugs
		g.lathe("iron", Transform3D(Basis(), Vector3(0, p[1], 0)), PackedVector2Array([Vector2(p[0], -0.17), Vector2(p[0] + 0.12, -0.17), Vector2(p[0] + 0.1, 0.17), Vector2(p[0] - 0.06, 0.17)]), 72, Color(0.55, 0.55, 0.58))
		for i in 6: var a := i * TAU / 6 + 0.3; g.box("iron", Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * (p[0] + 0.16), p[1], cos(a) * (p[0] + 0.16))), Vector3(0.5, 0.5, 0.25))
	for i in 8: # belly vents
		var a := i * TAU / 8 + 0.2; var x := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.2), Vector3(sin(a) * 6.75, 12.3, cos(a) * 6.75)); g.quad("glow", x * Vector3(-0.3, -0.5, 0.06), x * Vector3(0.3, -0.5, 0.06), x * Vector3(0.3, 0.5, 0.06), x * Vector3(-0.3, 0.5, 0.06), Color(1, 0.33, 0.07), 1.0)
		for s: float in [-1.0, 1.0]: g.box("brick", x * Transform3D(Basis(), Vector3(s * 0.42, 0, 0.06)), Vector3(0.22, 1.3, 0.3)); g.box("brick", x * Transform3D(Basis(), Vector3(0, s * 0.6, 0.06)), Vector3(1.05, 0.22, 0.34))
	# stokers' gallery round the shoulder
	for i in 40:
		var a := i * TAU / 40; var b := (i + 1) * TAU / 40; var P := func(q: float, r: float, yy: float) -> Vector3: return Vector3(sin(q) * r, yy, cos(q) * r)
		g.box("timber", Transform3D(Basis(Vector3.UP, a), P.call(a, 7.75, 9.95)), Vector3(1.18, 0.09, 1.3), g.vary(WOOD, 0.25)); g.beam("iron", P.call(a, 8.35, 11.0), P.call(b, 8.35, 11.0), 0.06, 0.06); g.beam("iron", P.call(a, 8.35, 10.5), P.call(b, 8.35, 10.5), 0.04, 0.04)
		if i % 2 == 0: g.beam("iron", P.call(a, 8.35, 9.9), P.call(a, 8.35, 11.02), 0.07, 0.07); g.beam("iron", P.call(a, 7.15, 8.9), P.call(a, 8.3, 9.88), 0.1, 0.12)
	for i in 5: var a := i * TAU / 5 + 0.5; lantern(g, Vector3(sin(a) * 8.35, 11.05, cos(a) * 8.35))
	for i in 38: var yy := 4.9 + i * 0.62; var rr := 0.0 # ladder up the back
	for s: float in [-0.25, 0.25]: g.beam("iron", Vector3(s, 10.0, -7.3), Vector3(s, 17.0, -4.85), 0.06, 0.06); g.beam("iron", Vector3(s, 17.0, -4.85), Vector3(s, 28.4, -3.1), 0.06, 0.06)
	for i in 20: var f := i / 20.0; g.beam("iron", Vector3(-0.25, 10 + 7 * f, lerpf(-7.3, -4.85, f)), Vector3(0.25, 10 + 7 * f, lerpf(-7.3, -4.85, f)), 0.04, 0.04); g.beam("iron", Vector3(-0.25, 17 + 11.4 * f, lerpf(-4.85, -3.1, f)), Vector3(0.25, 17 + 11.4 * f, lerpf(-4.85, -3.1, f)), 0.04, 0.04)
	# six brass mains carry heat out to the city
	for i in 6:
		var a := i * TAU / 6 + 0.26; var o := Vector3(sin(a), 0, cos(a)); var side := Vector3(cos(a), 0, -sin(a))
		g.pipe("brass", o * 7.0 + Vector3(0, 7.6, 0), o * 10.9 + Vector3(0, 7.6, 0), 0.42, Color.WHITE, -1, 18); g.pipe("brass", o * 10.9 + Vector3(0, 7.9, 0), o * 10.9 + Vector3(0, 1.0, 0), 0.42, Color.WHITE, -1, 18); g.ball("brass", o * 10.9 + Vector3(0, 7.75, 0), Vector3.ONE * 0.62)
		for q in 4: g.pipe("iron", o * 10.9 + Vector3(0, 1.6 + q * 1.7, 0), o * 10.9 + Vector3(0, 1.8 + q * 1.7, 0), 0.56, Color.WHITE, -1, 18)
		g.pipe("brass", o * 10.9 + Vector3(0, 1.1, 0), o * 17.0 + Vector3(0, 0.95, 0), 0.4, Color.WHITE, -1, 18); for q in 3: g.at("slate", o * (12.6 + q * 1.8) + Vector3(0, 0.25, 0), Vector3(1.2, 0.9, 0.6), Color.WHITE, a)
		var wh := o * 11.45 + Vector3(0, 3.2, 0) # valve wheel
		for q in 16: var c := q * TAU / 16; var e := (q + 1) * TAU / 16; g.beam("iron", wh + side * cos(c) * 0.6 + Vector3(0, sin(c) * 0.6, 0), wh + side * cos(e) * 0.6 + Vector3(0, sin(e) * 0.6, 0), 0.09, 0.09, Color(1.6, 0.6, 0.4))
		for q in 3: var c := q * PI / 3; g.beam("iron", wh - side * cos(c) * 0.6 - Vector3(0, sin(c) * 0.6, 0), wh + side * cos(c) * 0.6 + Vector3(0, sin(c) * 0.6, 0), 0.05, 0.05)
	return g

static func lamp_post() -> Geo:
	var g := Geo.new(5); lamps.clear(); g.beam("timberv", Vector3(0, -0.4, 0), Vector3(0, 3.7, 0), 0.18, 0.18, DARK); g.beam("timber", Vector3(-0.1, 3.5, 0), Vector3(0.85, 3.5, 0), 0.12, 0.12, DARK); g.beam("timber", Vector3(0, 2.9, 0), Vector3(0.6, 3.45, 0), 0.08, 0.08, DARK); lantern(g, Vector3(0.75, 2.98, 0)); g.at("snowflat", Vector3(0, 3.75, 0), Vector3(0.24, 0.12, 0.24)); return g

static func brazier() -> Geo:
	var g := Geo.new(6); lamps.clear(); g.lathe("iron", Transform3D(), PackedVector2Array([Vector2(0.25, 0.45), Vector2(0.5, 0.95), Vector2(0.44, 0.95), Vector2(0.2, 0.55)]), 32); g.lathe("rustphoto", Transform3D(), PackedVector2Array([Vector2(0.49, 0.90), Vector2(0.535, 0.92), Vector2(0.54, 0.965), Vector2(0.47, 0.985), Vector2(0.44, 0.94)]), 32); g.lathe("iron", Transform3D(), PackedVector2Array([Vector2(0.37, 0.66), Vector2(0.40, 0.67), Vector2(0.415, 0.71), Vector2(0.385, 0.72)]), 32)
	for i in 3: var a := i * TAU / 3; g.beam("iron", Vector3(sin(a) * 0.5, 0, cos(a) * 0.5), Vector3(sin(a) * 0.25, 0.6, cos(a) * 0.25), 0.05, 0.05)
	for i in 46: Camp.lump(g, Vector3(g.rng.randfn(0, 0.17), 0.84 + g.rng.randf() * 0.1, g.rng.randfn(0, 0.17)), g.rng.randf_range(0.05, 0.105))
	for i in 9: g.ball("glow", Vector3(g.rng.randfn(0, 0.15), 0.87, g.rng.randfn(0, 0.15)), Vector3.ONE * 0.05, Color(1, 0.3, 0.05), 1.0, 6)
	return g

static func coal_heap() -> Geo:
	var g := Geo.new(8); lamps.clear()
	for i in 1100: var a := g.rng.randf() * TAU; var r := sqrt(g.rng.randf()) * 5.4; var h := maxf(0.0, 2.7 * (1 - pow(r / 5.6, 1.4))); var s := g.rng.randf_range(0.14, 0.48); g.box("coal", Transform3D(Basis(Vector3(g.rng.randf() - 0.5, g.rng.randf() - 0.5, g.rng.randf() - 0.5).normalized(), g.rng.randf() * 6), Vector3(sin(a) * r, h * g.rng.randf_range(0.7, 1.0), cos(a) * r * 0.75)), Vector3(s, s * 0.7, s * 0.85))
	for i in 9: g.at("timber", Vector3(-6 + i * 1.5, 0.7, -4.6), Vector3(1.45, 1.5, 0.14), g.vary(WOOD, 0.2)); g.beam("timberv", Vector3(-6.7 + i * 1.5, 0, -4.75), Vector3(-6.7 + i * 1.5, 1.8, -4.75), 0.16, 0.16, DARK)
	return g

static func sledge() -> Geo: # travels along +Z
	var g := Geo.new(9); lamps.clear()
	for s: float in [-0.95, 0.95]: g.beam("timber", Vector3(s, 0.12, -1.7), Vector3(s, 0.12, 1.6), 0.14, 0.16, DARK); g.beam("timber", Vector3(s, 0.12, 1.6), Vector3(s, 0.6, 2.2), 0.12, 0.14, DARK); g.beam("iron", Vector3(s, 0.03, -1.7), Vector3(s, 0.03, 1.6), 0.09, 0.04); for z in [-1.4, 0.0, 1.3]: g.beam("timber", Vector3(s, 0.1, z), Vector3(s, 0.6, z), 0.12, 0.12, DARK)
	for i in 8: g.at("timber", Vector3(0, 0.62, -1.6 + i * 0.45), Vector3(2.2, 0.08, 0.42), g.vary(WOOD, 0.25))
	for s: float in [-1.05, 1.05]: g.at("timber", Vector3(s, 1.0, 0), Vector3(0.08, 0.7, 3.4)); g.at("timber", Vector3(0, 1.0, s * 1.6), Vector3(2.1, 0.7, 0.08))
	for i in 330: var s := g.rng.randf_range(0.12, 0.32); var z := g.rng.randf_range(-1.45, 1.45); var x := g.rng.randf_range(-0.9, 0.9); g.box("coal", Transform3D(Basis(Vector3(g.rng.randf(), 1, g.rng.randf()).normalized(), g.rng.randf() * 6), Vector3(x, 1.0 + g.rng.randf() * 0.5 * (1.2 - absf(x)), z)), Vector3(s, s * 0.7, s))
	return g

static func hex() -> Geo: # one slate column, 1 unit across the corner and 1 tall; scaled per instance
	var g := Geo.new(1); var P := func(i: int, r: float, y: float) -> Vector3: var a := i * TAU / 6; return Vector3(sin(a) * r, y, cos(a) * r)
	for i in 6: 
		g.quad("rock", P.call(i, 1, 0), P.call(i + 1, 1, 0), P.call(i + 1, 1, 0.985), P.call(i, 1, 0.985)); g.quad("rock", P.call(i, 1, 0.985), P.call(i + 1, 1, 0.985), P.call(i + 1, 0.93, 1.0), P.call(i, 0.93, 1.0)); g.tri("rock", P.call(i, 0.93, 1.0), P.call(i + 1, 0.93, 1.0), Vector3(0, 1.004, 0))
	return g

static func person() -> Geo: # faces +Z, 1.75 m. Limbs are single skins that the shader bends at the joints
	var g := Geo.new(2); var coat := Color(0.085, 0.08, 0.082, 1); var trous := Color(0.07, 0.062, 0.058, 0.4); var boot := Color(0.06, 0.045, 0.036, 0); var skin := Color(0.5, 0.3, 0.22, 0); var scarf := Color(0.17, 0.075, 0.045, 0.6); var fur := Color(0.17, 0.13, 0.095, 0); var strap := Color(0.11, 0.07, 0.045, 0)
	# coat: body, belt and a skirt that hangs in folds
	g.loft("body", [[0, 0.93, 0, 0.165, 0.125], [0, 1.02, 0, 0.163, 0.122], [0, 1.12, 0, 0.18, 0.135], [0, 1.24, 0.005, 0.2, 0.148], [0, 1.33, 0, 0.207, 0.145], [0, 1.395, -0.005, 0.19, 0.125], [0, 1.44, -0.005, 0.125, 0.1], [0, 1.49, 0, 0.06, 0.06]], 20, coat, 0)
	g.loft("body", [[0, 0.955, 0, 0.168, 0.127], [0, 0.958, 0, 0.178, 0.137], [0, 1.0, 0, 0.177, 0.136], [0, 1.003, 0, 0.166, 0.125]], 20, strap, 0); g.box("body", Transform3D(Basis(), Vector3(0, 0.98, 0.138)), Vector3(0.05, 0.05, 0.012), Color(0.55, 0.4, 0.2, 0), 0)
	g.loft("body", [[0, 0.97, 0, 0.167, 0.126], [0, 0.9, 0, 0.186, 0.146], [0, 0.8, 0, 0.206, 0.17], [0, 0.7, 0, 0.226, 0.192], [0, 0.6, 0, 0.243, 0.208], [0, 0.585, 0, 0.23, 0.195]], 28, coat, 12, 0.0, TAU, 0.075)
	for i in 4: g.ball("body", Vector3(0.035, 1.06 + i * 0.085, 0.137 + 0.012 * sin(i * 1.1)), Vector3(0.011, 0.011, 0.008), Color(0.5, 0.36, 0.18, 0), 0, 6)
	for s: float in [-1.0, 1.0]: g.loft("body", [[s * 0.115, 1.0, 0.125, 0.045, 0.012], [s * 0.115, 1.09, 0.14, 0.05, 0.02], [s * 0.115, 1.1, 0.14, 0.05, 0.014]], 8, coat.darkened(0.25), 0)
	# scarf, head and the features you can read at street level
	g.loft("body", [[0, 1.4, 0.005, 0.12, 0.115], [0, 1.43, 0.01, 0.142, 0.138], [0, 1.47, 0.012, 0.138, 0.137], [0, 1.5, 0.014, 0.12, 0.122], [0, 1.53, 0.016, 0.123, 0.127], [0, 1.565, 0.018, 0.1, 0.112], [0, 1.575, 0.02, 0.08, 0.09]], 18, scarf, 1); g.loft("body", [[0.07, 1.45, 0.135, 0.035, 0.016], [0.078, 1.3, 0.17, 0.042, 0.014], [0.082, 1.16, 0.168, 0.046, 0.012], [0.082, 1.15, 0.166, 0.03, 0.006]], 8, scarf.darkened(0.12), 0)
	g.loft("body", [[0, 1.52, 0.02, 0.05, 0.055], [0, 1.56, 0.025, 0.066, 0.078], [0, 1.6, 0.02, 0.074, 0.09], [0, 1.65, 0.014, 0.079, 0.096], [0, 1.7, 0.008, 0.079, 0.097], [0, 1.75, 0.0, 0.066, 0.083], [0, 1.785, -0.005, 0.03, 0.04], [0, 1.79, -0.005, 0, 0]], 18, skin, 1)
	g.loft("body", [[0, 1.6, 0.112, 0.014, 0.012], [0, 1.615, 0.116, 0.016, 0.018], [0, 1.65, 0.108, 0.009, 0.01], [0, 1.67, 0.1, 0.006, 0.006]], 8, skin.lightened(0.05), 1)
	for s: float in [-1.0, 1.0]: g.ball("body", Vector3(s * 0.03, 1.655, 0.098), Vector3(0.014, 0.009, 0.01), Color(0.03, 0.025, 0.025, 0), 1, 7); g.box("body", Transform3D(Basis(Vector3.BACK, s * -0.12), Vector3(s * 0.032, 1.675, 0.105)), Vector3(0.034, 0.008, 0.012), Color(0.1, 0.07, 0.05, 0), 1)
	g.loft("body", [[0, 1.55, -0.03, 0.06, 0.06], [0, 1.6, -0.016, 0.08, 0.09], [0, 1.68, -0.008, 0.087, 0.1], [0, 1.74, -0.006, 0.083, 0.096], [0, 1.79, -0.01, 0.04, 0.05], [0, 1.8, -0.01, 0, 0]], 18, Color(0.055, 0.035, 0.022, 0.35), 1, 0.95, TAU - 1.9)
	# headgear: 14 fur-edged hood, 15 flat cap, 16 knitted hat. Each person wears one
	var a0 := 0.88; g.loft("body", [[0, 1.42, -0.01, 0.14, 0.125], [0, 1.5, -0.005, 0.118, 0.12], [0, 1.6, 0.0, 0.112, 0.13], [0, 1.7, -0.002, 0.108, 0.128], [0, 1.775, -0.01, 0.085, 0.105], [0, 1.82, -0.025, 0.045, 0.06], [0, 1.835, -0.035, 0.0, 0.0]], 20, coat, 14, a0, TAU - 2 * a0)
	for i in 21: var b := PI * i / 20.0; g.ball("body", Vector3(cos(b) * 0.094, 1.55 + sin(b) * 0.245 if sin(b) > 0.02 else 1.55, 0.075 - 0.045 * sin(b)), Vector3(0.025, 0.03, 0.03), fur, 14, 6)
	g.loft("body", [[0, 1.695, 0, 0.088, 0.105], [0, 1.715, 0.005, 0.104, 0.125], [0, 1.75, 0.005, 0.116, 0.136], [0, 1.78, -0.002, 0.098, 0.115], [0, 1.795, -0.005, 0.0, 0.0]], 18, coat.darkened(0.2), 15); g.loft("body", [[0, 1.7, 0.1, 0.07, 0.06], [0, 1.712, 0.1, 0.072, 0.062], [0, 1.716, 0.1, 0.0, 0.0]], 12, coat.darkened(0.4), 15)
	g.loft("body", [[0, 1.665, 0.004, 0.084, 0.102], [0, 1.67, 0.004, 0.095, 0.113], [0, 1.715, 0.004, 0.095, 0.113], [0, 1.725, 0.002, 0.086, 0.104], [0, 1.775, -0.006, 0.078, 0.094], [0, 1.82, -0.018, 0.045, 0.055], [0, 1.835, -0.02, 0.0, 0.0]], 18, scarf, 16); g.ball("body", Vector3(0, 1.85, -0.02), Vector3(0.03, 0.03, 0.03), fur, 16, 8)
	# pack and bedroll, carried by some
	g.loft("body", [[0, 0.99, -0.2, 0.1, 0.05], [0, 1.03, -0.215, 0.135, 0.08], [0, 1.17, -0.22, 0.142, 0.088], [0, 1.29, -0.205, 0.125, 0.07], [0, 1.32, -0.2, 0.05, 0.03]], 14, Color(0.22, 0.165, 0.1, 0.2), 13); g.pipe("body", Vector3(-0.19, 1.37, -0.205), Vector3(0.19, 1.37, -0.205), 0.062, Color(0.3, 0.27, 0.22, 0.4), -1, 12, 13)
	for s: float in [-1.0, 1.0]: g.loft("body", [[s * 0.1, 1.05, 0.13, 0.016, 0.012], [s * 0.115, 1.25, 0.146, 0.017, 0.012], [s * 0.125, 1.37, 0.115, 0.018, 0.02], [s * 0.12, 1.42, 0.02, 0.018, 0.05], [s * 0.11, 1.42, -0.1, 0.017, 0.04]], 7, strap, 13); g.pipe("body", Vector3(s * 0.12, 1.31, -0.205), Vector3(s * 0.12, 1.435, -0.205), 0.014, strap, -1, 6, 13)
	for s: float in [-1.0, 1.0]:
		var arm := 2.0 if s < 0 else 4.0; var leg := 6.0 if s < 0 else 8.0
		g.loft("body", [[s * 0.13, 1.445, 0, 0.03, 0.04], [s * 0.178, 1.43, 0, 0.055, 0.068], [s * 0.2, 1.385, 0, 0.066, 0.08], [s * 0.21, 1.3, 0, 0.061, 0.072], [s * 0.22, 1.2, 0, 0.055, 0.064], [s * 0.226, 1.14, 0, 0.053, 0.061], [s * 0.229, 1.1, 0, 0.053, 0.06], [s * 0.231, 1.06, 0, 0.051, 0.058], [s * 0.234, 0.98, 0, 0.049, 0.054], [s * 0.236, 0.89, 0, 0.052, 0.056], [s * 0.236, 0.885, 0, 0.04, 0.043]], 14, coat, arm)
		g.loft("body", [[s * 0.236, 0.925, 0, 0.05, 0.054], [s * 0.236, 0.915, 0, 0.064, 0.068], [s * 0.236, 0.875, 0, 0.064, 0.068], [s * 0.236, 0.865, 0, 0.045, 0.05]], 12, fur, arm); g.loft("body", [[s * 0.236, 0.88, 0, 0.036, 0.04], [s * 0.236, 0.84, 0.004, 0.034, 0.045], [s * 0.236, 0.79, 0.008, 0.034, 0.052], [s * 0.234, 0.74, 0.01, 0.028, 0.045], [s * 0.232, 0.715, 0.01, 0.0, 0.0]], 12, boot.lightened(0.06), arm); g.ball("body", Vector3(s * 0.222, 0.81, 0.052), Vector3(0.016, 0.035, 0.018), boot.lightened(0.06), arm, 7)
		var x := s * 0.092; g.loft("body", [[x * 0.9, 1.0, 0, 0.08, 0.1], [x, 0.85, 0, 0.083, 0.095], [x, 0.7, 0, 0.074, 0.083], [x, 0.58, 0.003, 0.064, 0.072], [x, 0.53, 0.006, 0.062, 0.071], [x, 0.48, 0.006, 0.061, 0.07], [x, 0.43, 0.002, 0.06, 0.068], [x, 0.34, -0.004, 0.06, 0.068]], 14, trous, leg)
		g.loft("body", [[x, 0.385, -0.004, 0.06, 0.066], [x, 0.39, -0.004, 0.074, 0.082], [x, 0.35, -0.004, 0.073, 0.081], [x, 0.24, -0.004, 0.062, 0.07], [x, 0.14, 0.0, 0.053, 0.064], [x, 0.09, 0.022, 0.053, 0.09], [x, 0.055, 0.042, 0.056, 0.118], [x, 0.022, 0.048, 0.058, 0.13], [x, 0.0, 0.048, 0.056, 0.128], [x, 0.0, 0.048, 0.0, 0.0]], 16, boot, leg); g.loft("body", [[x, 0.13, 0.0, 0.056, 0.067], [x, 0.135, 0.0, 0.06, 0.072], [x, 0.155, 0.0, 0.061, 0.073], [x, 0.16, 0.0, 0.054, 0.065]], 12, strap, leg)
	g.pipe("tool", Vector3(0.3, 1.2, 0.18), Vector3(-0.32, 0.62, 0.62), 0.016, Color(0.36, 0.25, 0.15, 0), -1, 8, 10); g.pipe("tool", Vector3(0.27, 1.24, 0.14), Vector3(0.33, 1.16, 0.22), 0.016, Color(0.36, 0.25, 0.15, 0), -1, 8, 10)
	var sb := Transform3D(Basis(Vector3(0, 1, 0), 0.95) * Basis(Vector3.RIGHT, 0.75), Vector3(-0.43, 0.53, 0.7)); g.box("tool", sb, Vector3(0.25, 0.012, 0.32), Color(0.26, 0.27, 0.29, 0), 10); for s: float in [-1.0, 1.0]: g.box("tool", sb * Transform3D(Basis(), Vector3(s * 0.125, 0.02, 0)), Vector3(0.012, 0.05, 0.32), Color(0.22, 0.23, 0.25, 0), 10)
	# hand lantern: caged glass with a cap and bail
	var c := Vector3(-0.236, 0.55, 0.01); g.loft("body", [[c.x, c.y - 0.05, c.z, 0.0, 0.0], [c.x, c.y - 0.05, c.z, 0.05, 0.05], [c.x, c.y - 0.03, c.z, 0.05, 0.05]], 10, Color(0.1, 0.08, 0.06, 0), 17); g.loft("body", [[c.x, c.y - 0.03, c.z, 0.034, 0.034], [c.x, c.y + 0.02, c.z, 0.042, 0.042], [c.x, c.y + 0.07, c.z, 0.03, 0.03]], 10, Color(0.5, 0.3, 0.1, 0), 11); g.loft("body", [[c.x, c.y + 0.07, c.z, 0.056, 0.056], [c.x, c.y + 0.1, c.z, 0.026, 0.026], [c.x, c.y + 0.12, c.z, 0.0, 0.0]], 10, Color(0.1, 0.08, 0.06, 0), 17)
	for i in 4: var b := i * PI / 2 + 0.4; g.pipe("body", c + Vector3(sin(b) * 0.046, -0.04, cos(b) * 0.046), c + Vector3(sin(b) * 0.044, 0.08, cos(b) * 0.044), 0.004, Color(0.1, 0.08, 0.06, 0), -1, 5, 17)
	for s: float in [-1.0, 1.0]: g.pipe("body", c + Vector3(s * 0.045, 0.07, 0), c + Vector3(s * 0.012, 0.19, 0), 0.004, Color(0.1, 0.08, 0.06, 0), -1, 5, 17)
	return g

static func crag() -> Geo: # finely divided column for the near cliffs; the shader breaks up its faces
	var g := Geo.new(1); var P := func(a: float, y: float) -> Vector3:
		var k := floorf(a / (TAU / 6)); var m := a - k * TAU / 6 - TAU / 12; var r := cos(TAU / 12) / cos(m); return Vector3(sin(a) * r, y, cos(a) * r)
	for i in 24:
		var a := i * TAU / 24; var b := (i + 1) * TAU / 24
		for j in 11: g.quad("crag", P.call(a, j / 11.0), P.call(b, j / 11.0), P.call(b, (j + 1) / 11.0), P.call(a, (j + 1) / 11.0))
		g.tri("crag", P.call(a, 1.0), P.call(b, 1.0), Vector3(0, 1, 0))
	return g

static func _blob(g: Geo, rings: Array, seg: int, rad: Callable) -> void: # smooth snow form from (height, scale) rings
	var t := g.st("snow"); t.set_smooth_group(0)
	for i in rings.size() - 1:
		for k in seg:
			var q := [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]
			for w: int in [0, 2, 1, 0, 3, 2]:
				var e: Array = q[w]; var a: float = TAU * (int(e[1]) % seg) / seg; var r: float = rings[e[0]][1] * rad.call(a); t.set_uv(Vector2.ZERO); t.set_uv2(Vector2.ZERO); t.set_color(Color.WHITE); t.add_vertex(Vector3(sin(a) * r, rings[e[0]][0], cos(a) * r))

static func cap() -> Geo: # settles on a hexagonal column and keeps its cut corners
	var g := Geo.new(1); _blob(g, [[-0.5, 1.0], [0.0, 1.03], [0.45, 1.0], [0.8, 0.88], [0.96, 0.62], [1.0, 0.3], [1.0, 0.001]], 30, func(a: float) -> float: var m := fposmod(a, TAU / 6) - TAU / 12; return lerpf(cos(TAU / 12) / cos(m), 0.93, 0.22)); return g

static func mound() -> Geo: # shovelled snow: lopsided, wide and low
	var g := Geo.new(1); _blob(g, [[-0.4, 1.25], [0.0, 1.08], [0.22, 0.92], [0.5, 0.7], [0.76, 0.5], [0.92, 0.32], [0.985, 0.17], [1.0, 0.001]], 26, func(a: float) -> float: return 1.0 + 0.16 * sin(a * 2.0 + 1.0) + 0.1 * sin(a * 3.0 + 0.4) + 0.05 * sin(a * 7.0)); return g

static func boulder(sd: int) -> Geo:
	var g := Geo.new(sd); var R := []
	for i in 7: var a := PI * i / 6.0; R.append([g.rng.randf_range(-0.1, 0.1), -cos(a) * 0.62, g.rng.randf_range(-0.1, 0.1), sin(a) * g.rng.randf_range(0.8, 1.15), sin(a) * g.rng.randf_range(0.7, 1.05)])
	g.loft("crag", R, 9); return g

static func scaffold(sd: int, floors := 5) -> Geo: # stairs and hoist climbing the quarry face
	var g := Geo.new(sd); lamps.clear(); var h := 3.1
	for x: float in [-2.6, 0.0, 2.6]: for z: float in [-1.2, 1.2]: g.beam("timberv", Vector3(x, -0.5, z), Vector3(x, floors * h + 1.1, z), 0.2, 0.2, g.vary(DARK, 0.2))
	for f in range(1, floors + 1):
		var y := f * h
		for i in 19: g.at("timber", Vector3(-2.7 + i * 0.3, y, 0), Vector3(0.27, 0.07, 2.7), g.vary(WOOD, 0.3), PI * 0.0)
		for z: float in [-1.25, 1.25]: g.beam("timber", Vector3(-2.8, y - 0.13, z), Vector3(2.8, y - 0.13, z), 0.14, 0.2, DARK); g.beam("timber", Vector3(-2.7, y + 1.0, z), Vector3(2.7, y + 1.0, z), 0.07, 0.1, WOOD); g.beam("timber", Vector3(-2.6, y - h, z), Vector3(0.0, y - 0.1, z), 0.1, 0.12, DARK); g.beam("timber", Vector3(2.6, y - h, z), Vector3(0.0, y - 0.1, z), 0.1, 0.12, DARK)
		g.at("snowflat", Vector3(1.9, y + 0.07, 0.3), Vector3(1.4, 0.1, 1.6))
		var d := 1.0 if f % 2 else -1.0; var a := Vector3(-1.9 * d, y - h, 0.75); var b := Vector3(1.5 * d, y, 0.75)
		for q: float in [-0.4, 0.4]: g.beam("timber", a + Vector3(0, 0, q), b + Vector3(0, 0, q), 0.07, 0.22, WOOD)
		for i in 10: g.at("timber", a.lerp(b, (i + 0.5) / 10.0) + Vector3(0, 0.06, 0), Vector3(0.28, 0.05, 0.8), g.vary(WOOD, 0.2))
		lantern(g, Vector3(2.35 * d, y + 1.6 if f < floors else y + 0.6, 1.35))
	var top := floors * h; g.beam("timber", Vector3(-2.6, top + 1.0, 0), Vector3(-2.6, top + 3.4, 0), 0.24, 0.24, DARK); g.beam("timber", Vector3(-3.0, top + 3.3, 0), Vector3(-2.2, top + 3.3, 4.2), 0.22, 0.26, DARK); g.beam("timber", Vector3(-2.6, top + 1.5, 0), Vector3(-2.4, top + 3.2, 2.4), 0.14, 0.14, DARK)
	g.pipe("iron", Vector3(-2.25, 3.0, 3.9), Vector3(-2.25, top + 3.2, 3.9), 0.03); for s: float in [-0.7, 0.7]: g.at("timber", Vector3(-2.25 + s, 2.2, 3.9), Vector3(0.08, 1.0, 1.5), WOOD); g.at("timber", Vector3(-2.25, 2.2, 3.9 + s), Vector3(1.4, 1.0, 0.08), WOOD)
	for i in 26: g.at("coal", Vector3(-2.25 + g.rng.randf_range(-0.55, 0.55), 2.55 + g.rng.randf() * 0.25, 3.9 + g.rng.randf_range(-0.55, 0.55)), Vector3.ONE * g.rng.randf_range(0.18, 0.34), Color.WHITE, g.rng.randf() * 3)
	return g

static func tramway(a: Vector3, b: Vector3) -> Geo: # narrow rails from the coal heap to the Kiln, with a loaded tub
	var g := Geo.new(12); lamps.clear(); var d := (b - a).normalized(); var s := d.cross(Vector3.UP); var n := int(a.distance_to(b) / 0.62); var yw := atan2(d.x, d.z)
	for i in n: g.at("timber", a.lerp(b, float(i) / n) + Vector3(0, 0.07, 0), Vector3(1.55, 0.12, 0.2), g.vary(DARK, 0.25), yw + g.rng.randf_range(-0.04, 0.04))
	for q: float in [-0.45, 0.45]: g.beam("rail", a + s * q + Vector3(0, 0.19, 0), b + s * q + Vector3(0, 0.19, 0), 0.07, 0.13)
	var c := a.lerp(b, 0.74) + Vector3(0, 0.2, 0); var x := Transform3D(Basis(Vector3.UP, yw), c)
	for q: float in [-0.45, 0.45]: for z: float in [-0.5, 0.5]: g.pipe("iron", x * Vector3(q - 0.05, 0.2, z), x * Vector3(q + 0.05, 0.2, z), 0.21, Color.WHITE, -1, 16)
	g.box("iron", x * Transform3D(Basis(), Vector3(0, 0.36, 0)), Vector3(0.9, 0.14, 1.7))
	for q: float in [-1.0, 1.0]: g.box("iron", x * Transform3D(Basis(Vector3.BACK, -q * 0.16), Vector3(q * 0.6, 0.86, 0)), Vector3(0.05, 0.95, 1.75)); g.box("iron", x * Transform3D(Basis(Vector3.RIGHT, q * 0.1), Vector3(0, 0.86, q * 0.86)), Vector3(1.15, 0.95, 0.05)); g.box("iron", x * Transform3D(Basis(), Vector3(q * 0.68, 1.33, 0)), Vector3(0.08, 0.07, 1.85))
	for i in 90: g.box("coal", x * Transform3D(Basis(Vector3(g.rng.randf(), 1, g.rng.randf()).normalized(), g.rng.randf() * 6), Vector3(g.rng.randf_range(-0.52, 0.52), 1.2 + g.rng.randf() * 0.28, g.rng.randf_range(-0.72, 0.72))), Vector3.ONE * g.rng.randf_range(0.12, 0.28))
	return g

static func clutter(kind: int, sd: int) -> Geo: # 0 crates, 1 barrels, 2 timber stack, 3 wheelbarrow, 4 hand sled, 5 woodpile and axe
	var g := Geo.new(sd); lamps.clear(); var r := g.rng
	if kind == 0:
		for i in 6:
			var s: float = [0.86, 0.86, 0.86, 0.66, 0.7, 0.6][i]; var p: Vector3 = [Vector3(-0.95, 0.4, 0), Vector3(0, 0.4, 0.08), Vector3(0.96, 0.4, -0.06), Vector3(-0.45, 1.14, 0.02), Vector3(0.5, 1.16, 0), Vector3(1.2, 0.28, 1.0)][i]; var x := Transform3D(Basis(Vector3.UP, r.randf_range(-0.16, 0.16)), p); var c := g.vary(WOOD, 0.3); g.box("timber", x, Vector3(s, s, s) * 0.95, c)
			for q: float in [-1.0, 1.0]:
				for w: float in [-1.0, 1.0]: g.box("timber", x * Transform3D(Basis(), Vector3(q * s * 0.44, 0, w * s * 0.48)), Vector3(0.09, s, 0.05), DARK); g.box("timber", x * Transform3D(Basis(), Vector3(0, q * s * 0.44, w * s * 0.48)), Vector3(s, 0.09, 0.05), DARK)
			if i > 2: g.box("snowflat", x * Transform3D(Basis(), Vector3(0, s * 0.5, 0)), Vector3(s * 0.94, 0.1, s * 0.94))
	elif kind == 1:
		for i in 5:
			var p := Vector3((i % 3) * 0.78 - 0.7, 0, 0.7 * int(i / 3.0) + r.randf_range(-0.1, 0.1)); g.loft("timberv", [[p.x, 0, p.z, 0.29, 0.29], [p.x, 0.3, p.z, 0.36, 0.36], [p.x, 0.5, p.z, 0.375, 0.375], [p.x, 0.7, p.z, 0.36, 0.36], [p.x, 1.0, p.z, 0.29, 0.29], [p.x, 1.0, p.z, 0.26, 0.26], [p.x, 0.95, p.z, 0.0, 0.0]], 18, g.vary(WOOD, 0.25))
			for y: float in [0.14, 0.32, 0.68, 0.86]: var q := 0.335 if absf(y - 0.5) > 0.3 else 0.372; g.loft("iron", [[p.x, y - 0.03, p.z, q, q], [p.x, y - 0.03, p.z, q + 0.012, q + 0.012], [p.x, y + 0.03, p.z, q + 0.012, q + 0.012], [p.x, y + 0.03, p.z, q, q]], 18)
			g.loft("snowflat", [[p.x, 0.97, p.z, 0.27, 0.27], [p.x, 1.05, p.z, 0.25, 0.25], [p.x, 1.1, p.z, 0.0, 0.0]], 14)
	elif kind == 2:
		for i in 15: var row := 0 if i < 6 else (1 if i < 11 else 2); var k: int = [i, i - 6, i - 11][row]; g.pipe("timber", Vector3(-2.4 + r.randf_range(-0.25, 0.25), 0.24 + row * 0.38, (k + row * 0.5) * 0.46 - 1.2), Vector3(2.4 + r.randf_range(-0.25, 0.25), 0.24 + row * 0.38, (k + row * 0.5) * 0.46 - 1.2), 0.22, g.vary(WOOD, 0.3), r.randf_range(0.18, 0.22), 11)
		g.snow(Vector3(-2.0, 1.1, 0.75), Vector3(2.0, 1.1, 0.75), Vector3(2.0, 1.3, -0.6), Vector3(-2.0, 1.3, -0.6), 0.22)
	elif kind == 3:
		for q: float in [-1.0, 1.0]: g.beam("timber", Vector3(q * 0.3, 0.55, -1.0), Vector3(q * 0.14, 0.32, 0.85), 0.06, 0.08, WOOD); g.beam("timber", Vector3(q * 0.28, 0.5, -0.45), Vector3(q * 0.34, 0, -0.5), 0.06, 0.06, DARK); g.box("timber", Transform3D(Basis(Vector3.BACK, -q * 0.35), Vector3(q * 0.4, 0.68, 0.05)), Vector3(0.05, 0.42, 1.0), WOOD); g.box("timber", Transform3D(Basis(Vector3.RIGHT, q * 0.3), Vector3(0, 0.68, 0.05 + q * 0.52)), Vector3(0.72, 0.42, 0.05), WOOD)
		g.pipe("iron", Vector3(-0.04, 0.24, 0.85), Vector3(0.04, 0.24, 0.85), 0.24, Color.WHITE, -1, 18); for i in 22: g.at("coal", Vector3(r.randf_range(-0.28, 0.28), 0.72 + r.randf() * 0.18, r.randf_range(-0.38, 0.45)), Vector3.ONE * r.randf_range(0.1, 0.22), Color.WHITE, r.randf() * 6)
	elif kind == 4:
		for q: float in [-0.35, 0.35]: g.beam("timber", Vector3(q, 0.06, -0.8), Vector3(q, 0.06, 0.7), 0.06, 0.07, DARK); g.beam("timber", Vector3(q, 0.06, 0.7), Vector3(q, 0.38, 1.02), 0.05, 0.06, DARK); g.beam("timber", Vector3(q, 0.06, -0.5), Vector3(q, 0.3, -0.5), 0.05, 0.05, DARK); g.beam("timber", Vector3(q, 0.06, 0.4), Vector3(q, 0.3, 0.4), 0.05, 0.05, DARK)
		for i in 5: g.at("timber", Vector3(-0.32 + i * 0.16, 0.32, 0), Vector3(0.14, 0.04, 1.6), g.vary(WOOD, 0.25))
		g.loft("cloth", [[0, 0.34, -0.1, 0.33, 0.6], [0, 0.55, -0.1, 0.36, 0.62], [0.03, 0.74, -0.12, 0.27, 0.48], [0.03, 0.8, -0.12, 0, 0]], 16, Color(0.7, 0.62, 0.5)); for z: float in [-0.4, 0.15]: g.loft("iron", [[0, 0.36, z, 0.37, 0.025], [0, 0.6, z, 0.38, 0.025], [0.02, 0.79, z, 0.2, 0.025]], 10, Color(0.6, 0.45, 0.3))
	else:
		for i in 60: var p := Vector3(r.randfn(0, 0.65), 0.09, r.randfn(0, 0.5)); p.y += maxf(0.0, 0.75 - p.length() * 0.62) * r.randf_range(0.5, 1.0); var a := Vector3(r.randf_range(-1, 1), r.randf_range(-0.25, 0.25), r.randf_range(-1, 1)).normalized() * 0.24; g.pipe("timber", p - a, p + a, r.randf_range(0.06, 0.1), g.vary(WOOD, 0.35), -1, 7)
		g.loft("timberv", [[1.5, 0, 0.3, 0.36, 0.34], [1.5, 0.2, 0.3, 0.31, 0.3], [1.5, 0.55, 0.3, 0.3, 0.29], [1.5, 0.55, 0.3, 0, 0]], 14, WOOD); g.beam("timber", Vector3(1.55, 0.6, 0.3), Vector3(1.95, 1.2, 0.45), 0.035, 0.05, Color(1.3, 1.1, 0.8)); g.box("iron", Transform3D(Basis(Vector3.BACK, 0.98), Vector3(1.56, 0.62, 0.3)), Vector3(0.1, 0.26, 0.05))
	return g

static func bulbs(a: Vector3, b: Vector3, sag: float) -> Geo: # a string of little lights hung between two points
	var g := Geo.new(3); lamps.clear(); var n := 16; var prev := a
	for i in range(1, n + 1):
		var f := float(i) / n; var p := a.lerp(b, f) - Vector3(0, sag * 4 * f * (1 - f), 0); g.pipe("cable", prev, p, 0.014, Color.WHITE, -1, 4); prev = p
		if i < n and i % 2 == 0: g.loft("glow", [[p.x, p.y - 0.26, p.z, 0, 0], [p.x, p.y - 0.2, p.z, 0.065, 0.065], [p.x, p.y - 0.08, p.z, 0.05, 0.05]], 7, Color(1.0, 0.33, 0.07)); g.loft("iron", [[p.x, p.y - 0.08, p.z, 0.075, 0.075], [p.x, p.y, p.z, 0.02, 0.02]], 7)
	return g
