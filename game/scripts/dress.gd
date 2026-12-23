class_name Dress
extends RefCounted
## Detail for the map: trestle gantries, winches, telegraph line, wrecks, fences, bare trees and far peaks.

static func gantry(sd: int) -> Geo: # timber bridge over a street that runs along Z; 9 m wide, stairs on the east side
	var g := Geo.new(sd); Models.lamps.clear(); var W := Color.WHITE; var D := Color(0.75, 0.72, 0.7)
	for x: float in [-3.4, 3.4]:
		for z: float in [-1.5, 1.5]: g.beam("timberv", Vector3(x, -0.4, z), Vector3(x, 6.4, z), 0.34, 0.34, g.vary(W, 0.12)); g.beam("timber", Vector3(x, 3.4, z), Vector3(x * 0.55, 5.0, z), 0.2, 0.22, D); g.at("snowflat", Vector3(x, 6.44, z), Vector3(0.36, 0.1, 0.36)); for y in [1.4, 4.9]: g.at("iron", Vector3(x, y, z), Vector3(0.4, 0.12, 0.4))
		g.beam("timber", Vector3(x, 0.5, -1.5), Vector3(x, 4.8, 1.5), 0.14, 0.2, D); g.beam("timber", Vector3(x, 0.5, 1.5), Vector3(x, 4.8, -1.5), 0.14, 0.2, D); g.beam("timber", Vector3(x, 2.6, -1.7), Vector3(x, 2.6, 1.7), 0.16, 0.22, D)
	for z: float in [-1.5, 1.5]: g.beam("timber", Vector3(-4.6, 5.05, z), Vector3(4.6, 5.05, z), 0.3, 0.4, W); g.beam("timber", Vector3(-4.5, 6.35, z), Vector3(4.5, 6.35, z), 0.1, 0.16, W); g.beam("timber", Vector3(-4.5, 5.85, z), Vector3(4.5, 5.85, z), 0.08, 0.12, D); g.icicles(Vector3(-4.4, 4.86, z * 1.1), Vector3(4.4, 4.86, z * 1.1), 26); for i in 7: g.beam("timberv", Vector3(-4.4 + i * 1.47, 5.2, z), Vector3(-4.4 + i * 1.47, 6.4, z), 0.12, 0.12, D)
	for i in 36: g.at("plankphoto", Vector3(-4.6 + i * 0.263, 5.3 + g.rng.randf() * 0.015, 0), Vector3(0.24, 0.08, 3.5 + g.rng.randf() * 0.2), g.vary(W, 0.22))
	for s: float in [0.55, 1.45]: g.beam("timber", Vector3(9.2, 0.1, s), Vector3(4.5, 5.3, s), 0.1, 0.3, W); g.beam("timber", Vector3(9.2, 1.1, s), Vector3(4.5, 6.3, s), 0.08, 0.1, D)
	for i in 17: g.at("plankphoto", Vector3(9.05 - i * 0.275, 0.25 + i * 0.306, 1.0), Vector3(0.3, 0.06, 0.95), g.vary(W, 0.2))
	Models.lantern(g, Vector3(-2.7, 4.35, 1.62)); Models.lantern(g, Vector3(2.7, 4.35, -1.62)); g.pipe("cable", Vector3(1.4, 1.9, 0), Vector3(1.4, 5.0, 0), 0.03); Camp.crate(g, Transform3D(Basis(Vector3.UP, 0.4), Vector3(1.4, 1.45, 0)), 0.8); for q: float in [-0.4, 0.4]: g.pipe("cable", Vector3(1.4 + q, 1.85, q), Vector3(1.4, 2.5, 0), 0.018)
	return g

static func winch(sd: int) -> Geo: # cable drum on A-frames, as beside the automaton in refs/13
	var g := Geo.new(sd); Models.lamps.clear(); var X := Basis(Vector3.BACK, -PI / 2)
	for x: float in [-0.95, 0.95]: for z: float in [-0.95, 0.95]: g.beam("plate", Vector3(x, 0.15, z), Vector3(x, 1.35, 0), 0.2, 0.26)
	for x: float in [-0.95, 0.95]: g.beam("iron", Vector3(x, 0.15, -1.15), Vector3(x, 0.15, 1.15), 0.26, 0.2); g.lathe("iron", Transform3D(X, Vector3(x - 0.14, 1.35, 0)), PackedVector2Array([Vector2(0.24, 0), Vector2(0.24, 0.28), Vector2(0.12, 0.3), Vector2(0, 0.3)]), 20)
	for z: float in [-1.0, 1.0]: g.beam("iron", Vector3(-1.0, 0.15, z), Vector3(1.0, 0.15, z), 0.2, 0.16)
	for x: float in [-0.68, 0.58]: g.lathe("iron", Transform3D(X, Vector3(x, 1.35, 0)), PackedVector2Array([Vector2(0.4, 0), Vector2(0.95, 0), Vector2(1.0, 0.03), Vector2(1.0, 0.08), Vector2(0.95, 0.1), Vector2(0.4, 0.1)]), 44)
	for i in 21: g.lathe("cable", Transform3D(X, Vector3(-0.57 + i * 0.054, 1.35, 0)), PackedVector2Array([Vector2(0.6, 0), Vector2(0.635 + 0.02 * sin(i * 2.0), 0.013), Vector2(0.645 + 0.02 * sin(i * 2.0), 0.027), Vector2(0.635 + 0.02 * sin(i * 2.0), 0.041), Vector2(0.6, 0.054)]), 36)
	Camp.gear(g, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.78, 1.35, 0)), 0.7, "iron"); Camp.gear(g, Transform3D(Basis(Vector3.UP, PI / 2), Vector3(0.78, 0.52, 0.42)), 0.26, "bronze"); g.beam("iron", Vector3(0.95, 0.52, 0.42), Vector3(1.3, 0.52, 0.42), 0.06, 0.06); g.beam("iron", Vector3(1.28, 0.52, 0.42), Vector3(1.28, 1.0, 0.42), 0.06, 0.08); g.pipe("timberv", Vector3(1.28, 0.98, 0.42), Vector3(1.6, 0.98, 0.42), 0.035)
	return g

static func pole(sd: int) -> Geo: # telegraph pole with two cross-arms and pottery insulators
	var g := Geo.new(sd); Models.lamps.clear(); g.pipe("timberv", Vector3(0, -0.6, 0), Vector3(0.1, 8.6, 0.06), 0.15, Color(0.85, 0.82, 0.8), 0.1, 10)
	for y in [7.4, 8.1]: g.beam("timber", Vector3(-0.95, y, 0), Vector3(1.1, y, 0), 0.1, 0.13); for x: float in [-0.85, -0.4, 0.5, 0.95]: g.lathe("ceramic", Transform3D(Basis(), Vector3(x, y + 0.07, 0)), PackedVector2Array([Vector2(0.03, 0), Vector2(0.06, 0.05), Vector2(0.04, 0.1), Vector2(0.06, 0.13), Vector2(0, 0.18)]), 8)
	return g

static func wires(a: Vector3, b: Vector3) -> Geo: # four slack wires between two poles, in world space
	var g := Geo.new(1); Models.lamps.clear(); var d := (b - a).normalized(); var s := Vector3.UP.cross(d)
	for q in [[-0.85, 7.6], [0.95, 7.6], [-0.4, 8.3], [0.5, 8.3]]:
		var p: Vector3 = a + s * q[0] + Vector3(0, q[1], 0); var e: Vector3 = b + s * q[0] + Vector3(0, q[1], 0); var prev := p
		for i in range(1, 11): var f := i / 10.0; var n := p.lerp(e, f) - Vector3(0, 0.75 * 4 * f * (1 - f), 0); g.pipe("cable", prev, n, 0.014, Color.WHITE, -1, 4); prev = n
	return g

static func wreck(sd: int) -> Geo: # a sled-wagon that never made it: broken bed, one runner up, ribs of a canvas hood
	var g := Geo.new(sd); Models.lamps.clear(); var x := Transform3D(Basis(Vector3.BACK, 0.2) * Basis(Vector3.RIGHT, -0.09), Vector3(0, 0.55, 0))
	for i in 9: if i != 3 and i != 6: g.box("plankphoto", x * Transform3D(Basis(Vector3.UP, g.rng.randf_range(-0.07, 0.07)), Vector3(0, 0, -1.9 + i * 0.46)), Vector3(1.9, 0.07, 0.42), g.vary(Color(0.8, 0.77, 0.74), 0.2))
	for s: float in [-0.9, 0.9]: g.beam("timber", x * Vector3(s, -0.35, -2.2), x * Vector3(s, -0.35, 1.9), 0.13, 0.16, Color(0.7, 0.66, 0.63)); g.beam("timber", x * Vector3(s, -0.35, 1.9), x * Vector3(s, 0.25, 2.6), 0.12, 0.14); g.box("plankphoto", x * Transform3D(Basis(), Vector3(s, 0.4, -0.5)), Vector3(0.06, 0.7, 2.9), Color(0.75, 0.72, 0.7))
	for i in 3:
		var z := -1.6 + i * 1.2; var prev := x * Vector3(-0.92, 0.7, z)
		for k in range(1, 9):
			var a := PI * k / 8.0; var p := x * Vector3(-cos(a) * 0.92, 0.7 + sin(a) * 0.95, z)
			if i != 1 or k < 5: g.beam("timber", prev, p, 0.045, 0.06)
			prev = p
	g.loft("cloth", [[-0.5, 1.0, -1.5, 0.5, 0.65], [-0.6, 1.35, -1.4, 0.45, 0.6], [-0.65, 1.6, -1.3, 0.2, 0.4], [-0.65, 1.62, -1.3, 0, 0]], 14, Color(0.8, 0.72, 0.6), 0, 0, TAU, 0.12); for i in 5: g.beam("plankphoto", Vector3(g.rng.randf_range(1.2, 2.6), 0.1, g.rng.randf_range(-2, 2)), Vector3(g.rng.randf_range(0.8, 2.6), 0.2, g.rng.randf_range(-2, 2.6)), 0.05, 0.18, Color(0.8, 0.76, 0.72))
	Camp.crate(g, Transform3D(Basis(Vector3.RIGHT, 0.6) * Basis(Vector3.UP, 0.5), Vector3(-1.9, 0.3, 0.8)), 0.7); return g

static func fence(sd: int, n := 7) -> Geo: # leaning posts and two rails along Z
	var g := Geo.new(sd); Models.lamps.clear(); var prev := []
	for i in n:
		var b := Vector3(g.rng.randf_range(-0.1, 0.1), -0.3, i * 2.0 - n); var t := b + Vector3(g.rng.randf_range(-0.16, 0.16), 1.55, g.rng.randf_range(-0.12, 0.12)); g.beam("timberv", b, t, 0.13, 0.13, g.vary(Color(0.85, 0.82, 0.8), 0.15)); g.at("snowflat", t, Vector3(0.15, 0.06, 0.15)); var a := [b.lerp(t, 0.55), b.lerp(t, 0.86)]
		if not prev.is_empty() and g.rng.randf() > 0.12: for k in 2: g.beam("timber", prev[k], a[k], 0.05, 0.12, g.vary(Color(0.9, 0.87, 0.84), 0.15))
		prev = a
	return g

static func tree(sd: int) -> Geo: # wind-stripped, leaning away from the storm
	var g := Geo.new(sd); Models.lamps.clear(); _limb(g, Vector3(0, -0.4, 0), Vector3(0.1, 1, 0.04).normalized(), 2.3, 0.19, 5); return g
static func _limb(g: Geo, a: Vector3, d: Vector3, l: float, r: float, n: int) -> void:
	var m := a + d * l * 0.5 + Vector3(g.rng.randfn(0, 0.05), 0, g.rng.randfn(0, 0.05)) * l; var b := m + (d + Vector3(0.1, g.rng.randfn(0, 0.06), 0.03)).normalized() * l * 0.5; g.pipe("bark", a, m, r, Color(0.62, 0.58, 0.55), r * 0.86, 9 if n > 2 else 5); g.pipe("bark", m, b, r * 0.86, Color(0.62, 0.58, 0.55), r * 0.68, 9 if n > 2 else 5)
	if n > 1: g.ball("bark", m, Vector3.ONE * r * 0.87, Color(0.62, 0.58, 0.55), 0, 9); g.ball("bark", b, Vector3.ONE * r * 0.70, Color(0.62, 0.58, 0.55), 0, 9)
	if n <= 0: return
	var k := 3 if n > 3 else 2; var tw := g.rng.randf() * TAU
	for i in k: var an := tw + i * TAU / k + g.rng.randf_range(-0.4, 0.4); var o := Vector3(sin(an), 0, cos(an)); var nd := (d * g.rng.randf_range(0.75, 1.1) + o * g.rng.randf_range(0.45, 0.8) + Vector3(0.14, 0.12, 0)).normalized(); _limb(g, b if i < 2 else m, nd, l * g.rng.randf_range(0.58, 0.78), r * 0.62, n - 1)

static func peaks(sd: int) -> ArrayMesh: # a broken range standing far beyond the ice sheet
	var n := FastNoiseLite.new(); n.seed = sd; n.frequency = 0.011; n.fractal_type = FastNoiseLite.FRACTAL_RIDGED; n.fractal_octaves = 5; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var A := 260; var R := 22
	for i in A + 1:
		for j in R + 1:
			var a := TAU * (i % A) / A; var f := float(j) / R; var r := lerpf(300, 640, f); var p := Vector3(sin(a) * r, 0, cos(a) * r); p.y = 16 + maxf(0.0, n.get_noise_2d(p.x, p.z) + 0.35) * 125 * sin(PI * minf(f * 1.25, 1.0)) * (0.65 + 0.35 * sin(a * 3 + 1)); st.set_color(Color(0, smoothstep(0.0, 0.2, f), 0)); st.set_uv(Vector2(a * r, p.y)); st.add_vertex(p)
	for i in A: for j in R: var a := i * (R + 1) + j; var b := a + R + 1; for w: int in [a, b, a + 1, b, b + 1, a + 1]: st.add_index(w)
	st.generate_normals(); return st.commit()
