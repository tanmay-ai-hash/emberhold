class_name Camp
extends RefCounted
## Tents, piles and boardwalks modelled around the reference renders in tex/.
const WOOD := Color(1, 1, 1); const DARK := Color(0.72, 0.7, 0.68); const ROPE := Color(0.62, 0.5, 0.36)

static func pic(g: Geo, kind: String, p: Array, uv: Array) -> void: # a picture on a triangle or quad
	var t := g.st(kind); var n: Vector3 = (p[1] - p[0]).cross(p[2] - p[0]).normalized()
	if p.size() == 4 and (kind.begins_with("tent") or kind.begins_with("med")): # canvas: hangs and wrinkles between its poles
		var w: float = p[0].distance_to(p[1]); var nu := clampi(int(w / 0.3), 1, 18); var nv := clampi(int(p[0].distance_to(p[3]) / 0.35), 1, 12); var tall := clampf(p[0].distance_to(p[3]) / 1.6, 0.06, 1.0); var sd := g.rng.randf() * 20.0; var wn := FastNoiseLite.new(); wn.frequency = 0.55; wn.fractal_octaves = 2; var P := []; var U := []
		for j in nv + 1:
			for i in nu + 1:
				var u := float(i) / nu; var v := float(j) / nv; var e := minf(1.0, minf(minf(u, 1 - u) * 7.0, minf(v, 1 - v) * 7.0)); var bay := absf(sin(u * PI * 2.0)); var h := -0.055 * w * 0.45 * bay * sin(PI * v) + e * (0.085 * wn.get_noise_2d(u * 5.0 + sd, v * 1.6) + 0.05 * wn.get_noise_2d(u * 11.0 + v * 6.0 + sd, v * 7.0 - 30.0))
				P.append((p[0] as Vector3).lerp(p[1], u).lerp((p[3] as Vector3).lerp(p[2], u), v) + n * h * tall); U.append((uv[0] as Vector2).lerp(uv[1], u).lerp((uv[3] as Vector2).lerp(uv[2], u), v))
		var N := []
		for j in nv + 1: for i in nu + 1:
			var q := func(a: int, b: int) -> Vector3: return P[clampi(b, 0, nv) * (nu + 1) + clampi(a, 0, nu)]
			N.append(((q.call(i + 1, j) - q.call(i - 1, j)) as Vector3).cross(q.call(i, j + 1) - q.call(i, j - 1)).normalized())
		for j in nv: for i in nu: var c := j * (nu + 1) + i; for k: int in [c, c + nu + 2, c + 1, c, c + nu + 1, c + nu + 2]: t.set_normal(N[k]); t.set_uv(U[k]); t.set_uv2(Vector2.ZERO); t.set_color(Color.WHITE); t.add_vertex(P[k])
		return
	for tr in ([[0, 2, 1]] if p.size() == 3 else [[0, 2, 1], [0, 3, 2]]):
		for i: int in tr: t.set_normal(n); t.set_uv(uv[i]); t.set_uv2(Vector2.ZERO); t.set_color(Color.WHITE); t.add_vertex(p[i])

static func rope(g: Geo, a: Vector3, b: Vector3, r := 0.022, sag := 0.0) -> void:
	var prev := a; var n := 1 if sag == 0.0 else 7
	for i in range(1, n + 1): var f := float(i) / n; var p := a.lerp(b, f) - Vector3(0, sag * 4 * f * (1 - f), 0); g.pipe("cloth", prev, p, r, ROPE, -1, 6); prev = p

static func pole(g: Geo, a: Vector3, b: Vector3, r := 0.09) -> void: g.pipe("timberv", a, b, r, g.vary(WOOD, 0.15), r * 0.9, 8)

static func tent(sd: int, medical := false) -> Geo: # 5.5 m square, door towards +Z
	var g := Geo.new(sd); Models.lamps.clear(); var m := "med" if medical else "tent"; var L := 2.75
	var U := func(x: float, y: float) -> Vector2: return Vector2((x - 200) / 600.0, (y - 145) / 500.0)
	var prof := [Vector2(-2.68, 0.0), Vector2(-2.42, 2.6), Vector2(0, 4.42), Vector2(2.42, 2.6), Vector2(2.74, 0.0)]; var px := [Vector2(234, 634), Vector2(260, 374), Vector2(502, 193), Vector2(744, 374), Vector2(776, 634)]
	for e: float in [1.0, -1.0]: # gables, straight from the front and rear renders
		var k := m + "_front" if e > 0 else "tent_back"; var P := []; var T := []
		for i in 5: P.append(Vector3(prof[i].x * e, prof[i].y, L * e)); T.append(U.call(px[i].x, px[i].y + (0.0 if e > 0 else 4.0)))
		pic(g, k, [P[0], P[4], P[3], P[1]], [T[0], T[4], T[3], T[1]]); pic(g, k, [P[1], P[3], P[2]], [T[1], T[3], T[2]])
	for e: float in [1.0, -1.0]: # walls and a sagging roof from the side render
		var S := func(f: float, y: float) -> Vector2: return Vector2(lerpf(0.075, 0.965, f), (y - 145) / 500.0)
		var N := 10
		for i in N:
			var f0 := float(i) / N; var f1 := float(i + 1) / N; var z0 := lerpf(L, -L, f0) * e; var z1 := lerpf(L, -L, f1) * e
			var w := func(f: float) -> float: return 0.07 * sin(f * 17.0 + sd)
			var b0 := Vector3(2.72 * e, 0, z0); var b1 := Vector3(2.72 * e, 0, z1); var t0 := Vector3((2.4 + w.call(f0) * 0.4) * e, 2.62, z0); var t1 := Vector3((2.4 + w.call(f1) * 0.4) * e, 2.62, z1); pic(g, m + "_side", [b0, b1, t1, t0], [S.call(f0, 628), S.call(f1, 628), S.call(f1, 398), S.call(f0, 398)])
			for j in 6:
				var R := func(f: float, v: float) -> Vector3: var sag := 0.17 * sin(PI * f) * sin(PI * minf(v * 0.9, 1.0)); return Vector3(lerpf(2.86, 0.0, v) * e, lerpf(2.3, 4.5, v) - sag + 0.03 * sin(f * 23.0 + v * 9.0) * (1 - v), lerpf(L + 0.16, -L - 0.16, f) * e)
				var v0 := j / 6.0; var v1 := (j + 1) / 6.0; pic(g, m + "_side", [R.call(f0, v0), R.call(f1, v0), R.call(f1, v1), R.call(f0, v1)], [S.call(f0, lerpf(400, 214, v0)), S.call(f1, lerpf(400, 214, v0)), S.call(f1, lerpf(400, 214, v1)), S.call(f0, lerpf(400, 214, v1))])
		g.snow(Vector3(2.7 * e, 2.5, L * e), Vector3(2.7 * e, 2.5, -L * 0.35 * e), Vector3(1.75 * e, 3.24, -L * 0.2 * e), Vector3(1.6 * e, 3.36, L * 0.9 * e), 0.13); g.icicles(Vector3(2.86 * e, 2.3, L), Vector3(2.86 * e, 2.3, -L), 12)
	# frame, lashed with rope
	for z: float in [L + 0.1, -L - 0.1]:
		for s: float in [-1.0, 1.0]:
			pole(g, Vector3(s * 2.86, -0.2, z), Vector3(s * 2.5, 3.0, z), 0.11); pole(g, Vector3(s * 2.75, 2.2, z), Vector3(-s * 0.35, 4.85, z), 0.1); g.loft("cloth", [[s * 2.55, 2.48, z, 0.13, 0.13], [s * 2.54, 2.5, z, 0.16, 0.16], [s * 2.52, 2.72, z, 0.16, 0.16], [s * 2.52, 2.74, z, 0.13, 0.13]], 9, ROPE)
			var stake := Vector3(s * 4.3, 0, z + signf(z) * 0.6); rope(g, Vector3(s * 2.55, 2.65, z), stake + Vector3(0, 0.3, 0), 0.024); pole(g, stake + Vector3(-s * 0.02, -0.3, 0), stake + Vector3(s * 0.06, 0.45, 0), 0.07); g.loft("cloth", [[stake.x + s * 0.03, 0.2, stake.z, 0.1, 0.1], [stake.x + s * 0.03, 0.33, stake.z, 0.1, 0.1]], 8, ROPE)
	pole(g, Vector3(0, 4.5, L + 0.55), Vector3(0, 4.5, -L - 0.55), 0.11)
	for s: float in [-1.0, 1.0]: pole(g, Vector3(s * 2.58, 2.55, L + 0.5), Vector3(s * 2.58, 2.55, -L - 0.5), 0.09); pole(g, Vector3(s * 2.84, -0.1, 0), Vector3(s * 2.62, 2.95, 0), 0.09); g.beam("timber", Vector3(s * 2.86, 1.0, L), Vector3(s * 2.84, 0.62, 0), 0.07, 0.15, DARK); g.beam("timber", Vector3(s * 2.84, 1.15, 0), Vector3(s * 2.84, 1.28, -L), 0.07, 0.15, DARK)
	# stove pipe, coal bucket and the lamp by the door
	g.pipe("iron", Vector3(1.25, 3.2, -1.2), Vector3(1.25, 5.5, -1.2), 0.15, Color(1.3, 1.0, 0.85)); for y in [3.9, 4.8]: g.pipe("iron", Vector3(1.25, y, -1.2), Vector3(1.25, y + 0.1, -1.2), 0.18); g.lathe("iron", Transform3D(Basis(), Vector3(1.25, 5.62, -1.2)), PackedVector2Array([Vector2(0.26, 0), Vector2(0.05, 0.14), Vector2(0, 0.15)]), 12); g.box("iron", Transform3D(Basis(Vector3.BACK, -0.65), Vector3(1.25, 3.42, -1.2)), Vector3(0.75, 0.04, 0.75), Color(1.4, 0.8, 0.6))
	Models.lantern(g, Vector3(1.05, 1.95, L + 0.24)); g.beam("timber", Vector3(-1.3, 2.75, L + 0.16), Vector3(1.32, 2.86, L + 0.16), 0.1, 0.17, DARK)
	var bk := Vector3(2.0, 0, L + 0.9)
	if not medical:
		g.loft("timberv", [[bk.x, 0, bk.z, 0.24, 0.24], [bk.x, 0.44, bk.z, 0.31, 0.31], [bk.x, 0.44, bk.z, 0.28, 0.28], [bk.x, 0.36, bk.z, 0.0, 0.0]], 14, DARK); for y in [0.1, 0.34]: g.loft("iron", [[bk.x, y, bk.z, 0.265 + y * 0.12, 0.265 + y * 0.12], [bk.x, y + 0.05, bk.z, 0.27 + y * 0.12, 0.27 + y * 0.12]], 14)
		for i in 12: lump(g, bk + Vector3(g.rng.randf_range(-0.17, 0.17), 0.42 + g.rng.randf() * 0.08, g.rng.randf_range(-0.17, 0.17)), 0.09)
	else:
		crate(g, Transform3D(Basis(Vector3.UP, 0.1), Vector3(2.0, 0.36, L + 1.0)), 0.72, true); crate(g, Transform3D(Basis(Vector3.UP, -0.2), Vector3(2.95, 0.28, L + 1.15)), 0.56, true); crate(g, Transform3D(Basis(Vector3.UP, 0.3), Vector3(2.05, 0.95, L + 1.0)), 0.46, false)
		for q: float in [-0.4, 0.4]: g.beam("timber", Vector3(-3.4, 0.1, L + 1.3 + q), Vector3(-1.5, 0.1, L + 1.3 + q), 0.05, 0.07, DARK); for e: float in [-3.4, -1.5]: g.beam("timber", Vector3(e, 0.1, L + 1.3 + q), Vector3(e + signf(e + 2.4) * 0.28, 0.34, L + 1.3 + q), 0.05, 0.06, DARK) # stretcher sled
		for x in [-3.2, -2.45, -1.7]: g.beam("timber", Vector3(x, 0.1, L + 0.9), Vector3(x, 0.45, L + 0.95), 0.05, 0.05, DARK); g.beam("timber", Vector3(x, 0.1, L + 1.7), Vector3(x, 0.45, L + 1.65), 0.05, 0.05, DARK)
		g.loft("cloth", [[-2.45, 0.43, L + 1.3, 1.0, 0.42], [-2.45, 0.5, L + 1.3, 1.02, 0.43], [-2.45, 0.54, L + 1.3, 0.9, 0.34], [-2.45, 0.55, L + 1.3, 0, 0]], 18, Color(0.95, 0.85, 0.7))
		g.pipe("copper", Vector3(2.95, 0.3, -L), Vector3(2.95, 0.3, -L - 2.6), 0.13); g.pipe("copper", Vector3(2.95, 0.3, -L), Vector3(2.95, 1.15, -L), 0.13); g.ball("copper", Vector3(2.95, 0.3, -L), Vector3.ONE * 0.18)
	return g

static func lump(g: Geo, p: Vector3, s: float) -> void: # an irregular chunk of coal
	var R := []; var r := g.rng; var tilt := r.randf() * 6
	for i in 5: var a := PI * i / 4.0; R.append([p.x + r.randf_range(-0.12, 0.12) * s, p.y - cos(a) * s * 0.75, p.z + r.randf_range(-0.12, 0.12) * s, sin(a) * s * r.randf_range(0.85, 1.25), sin(a) * s * r.randf_range(0.75, 1.15)])
	var t := g.st("coalphoto"); var P := []
	for i in 5:
		var row := []
		for k in 7: var a := tilt + k * TAU / 6; row.append(Vector3(R[i][0] + sin(a) * R[i][3], R[i][1] + cos(a * 2.0) * s * 0.12, R[i][2] + cos(a) * R[i][4]))
		P.append(row)
	for i in 4: for k in 6:
		for tr in [[P[i][k], P[i][(k + 1) % 6], P[i + 1][(k + 1) % 6]], [P[i][k], P[i + 1][(k + 1) % 6], P[i + 1][k]]]:
			var n: Vector3 = (tr[1] - tr[0]).cross(tr[2] - tr[0]); if n.length_squared() < 1e-12: continue
			n = n.normalized(); if n.dot(tr[0] - p) < 0: n = -n; tr = [tr[0], tr[2], tr[1]]
			for v: Vector3 in [tr[0], tr[2], tr[1]]: t.set_normal(n); t.set_uv(Vector2(v.x + v.y * 0.5, v.z + v.y)); t.set_uv2(Vector2.ZERO); t.set_color(g.vary(Color.WHITE, 0.0)); t.add_vertex(v)

static func crate(g: Geo, x: Transform3D, s: float, medical := false) -> void: # planked box; two sides wear the rendered crate faces
	g.box("plankphoto", x, Vector3(s, s, s) * 0.97, g.vary(Color(0.72, 0.68, 0.62), 0.12)); var h := s * 0.5
	for i in 4:
		var b := x * Transform3D(Basis(Vector3.UP, i * PI / 2), Vector3.ZERO); var k := "crate_label" if i % 2 == 0 and not medical else "crate_cross"
		if not medical or i % 2: pic(g, k, [b * Vector3(-h, -h, h), b * Vector3(h, -h, h), b * Vector3(h, h, h), b * Vector3(-h, h, h)], [Vector2(0.02, 0.97), Vector2(0.98, 0.97), Vector2(0.98, 0.03), Vector2(0.02, 0.03)])
		else:
			for q in [[Vector3(0, 0, h + 0.005), Vector3(0.42, 0.13, 0.012)], [Vector3(0, 0, h + 0.005), Vector3(0.13, 0.42, 0.012)]]: g.box("teal", b * Transform3D(Basis(), q[0]), Vector3(q[1].x * s, q[1].y * s, 0.012))
		for q: float in [-1.0, 1.0]: g.box("plankphoto", b * Transform3D(Basis(), Vector3(q * h * 0.93, 0, h)), Vector3(s * 0.09, s * 1.02, s * 0.05), Color(0.62, 0.58, 0.54)); g.box("plankphoto", b * Transform3D(Basis(), Vector3(0, q * h * 0.95, h)), Vector3(s, s * 0.08, s * 0.04), Color(0.66, 0.62, 0.57))
	g.box("snowflat", x * Transform3D(Basis(), Vector3(s * 0.03, h, 0)), Vector3(s * 0.8, 0.045, s * 0.86))

static func trunk(g: Geo, a: Vector3, b: Vector3, r: float) -> void:
	g.pipe("bark", a, b, r, g.vary(Color.WHITE, 0.12), r * 0.96, 12); var d := (b - a).normalized(); var up := Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT; var x := up.cross(d).normalized(); var y := d.cross(x)
	for e in [[b + d * 0.006, 1.0], [a - d * 0.006, -1.0]]:
		for i in 12: var p := i * TAU / 12; var q := (i + 1) * TAU / 12; var P: Vector3 = e[0] + (x * cos(p) + y * sin(p)) * r * 0.95; var Q: Vector3 = e[0] + (x * cos(q) + y * sin(q)) * r * 0.95; var up_ := Vector2(0.5 + cos(p) * 0.44, 0.5 - sin(p) * 0.44); var uq := Vector2(0.5 + cos(q) * 0.44, 0.5 - sin(q) * 0.44); pic(g, "log_end", [e[0], P, Q] if e[1] > 0 else [e[0], Q, P], [Vector2(0.5, 0.5), up_, uq] if e[1] > 0 else [Vector2(0.5, 0.5), uq, up_])

static func tool(g: Geo, p: Vector3, tip: Vector3, kind: int) -> void: # 0 shovel, 1 pick, 2 axe, 3 sledgehammer; handle runs tip to p
	g.pipe("timberv", tip, p, 0.025, Color(1.5, 1.2, 0.85), -1, 7); var d := (tip - p).normalized(); var s := d.cross(Vector3.UP).normalized(); var n := s.cross(d); var x := Transform3D(Basis(s, d, n), tip)
	if kind == 0: g.loft("iron", [[0, 0, 0, 0.0, 0.0]], 3) if false else g.box("rustphoto", x * Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 0.12, 0)), Vector3(0.24, 0.34, 0.02)); g.beam("timber", p - s * 0.08, p + s * 0.08, 0.03, 0.03)
	elif kind == 1: for q: float in [-1.0, 1.0]: g.beam("iron", tip, tip + s * q * 0.4 - d * 0.1, 0.045, 0.05)
	elif kind == 2: g.box("iron", x * Transform3D(Basis(), Vector3(0.09, -0.02, 0)), Vector3(0.2, 0.15, 0.03), Color(1.6, 1.6, 1.7))
	else: g.box("iron", x, Vector3(0.32, 0.13, 0.13))

const HEAPS := [[Vector3(0, 0, 1.8), 3.9, 2.7], [Vector3(-4.4, 0, -2.2), 3.4, 2.3], [Vector3(4.2, 0, -2.0), 3.3, 2.2], [Vector3(0.4, 0, -6.4), 2.0, 1.2]]

static func heap_at(q: Array, f: float, a: float) -> Vector3: # a tipped heap: rounded crown, straight flanks, ragged skirt
	var c: Vector3 = q[0]; var w := 1.0 + 0.13 * sin(a * 3 + c.x) + 0.07 * sin(a * 7 + c.z) + 0.04 * sin(a * 13); var y := (1.0 - f) * 0.86 + 0.14 * cos(minf(f, 1.0) * PI * 0.5)
	y -= 0.1 * smoothstep(0.25, 0.0, f); return c + Vector3(sin(a) * q[1] * f * w, q[2] * maxf(y, 0.0) * (1.0 + 0.09 * sin(a * 4 + f * 5 + c.x)), cos(a) * q[1] * f * w)

static func coal_field(sd: int, heaps := HEAPS, kit := true) -> Geo: # slack heaps, tools and boxes; the blocks themselves are scattered by coal_blocks()
	var g := Geo.new(sd); Models.lamps.clear()
	for q: Array in heaps:
		var t := g.st("coalbed"); var R := 14; var S := 40
		for i in R:
			for k in S:
				var c := [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]
				for w: int in [0, 1, 2, 0, 2, 3]:
					var f: float = c[w][0] / float(R) * 1.06; var a: float = TAU * c[w][1] / S; var p := heap_at(q, f, a); var n := (heap_at(q, f, a + 0.05) - heap_at(q, f, a - 0.05)).cross(heap_at(q, minf(f + 0.04, 1.1), a) - heap_at(q, maxf(f - 0.04, 0.02), a)) * -1.0
					if n.y < 0: n = -n
					t.set_normal(n.normalized() if n.length() > 1e-6 else Vector3.UP); t.set_uv(Vector2(p.x, p.z)); t.set_uv2(Vector2.ZERO); t.set_color(Color.WHITE); t.add_vertex(p)
	if not kit: return g
	var face := func(q: Array, a: float, f: float, lean: float, kind: int) -> void: var p := heap_at(q, f, a); var o := Vector3(sin(a), 0, cos(a)); tool(g, p + Vector3(0, 1.15, 0) - o * lean, p - Vector3(0, 0.12, 0), kind)
	face.call(HEAPS[0], 0.75, 0.62, 0.35, 0); face.call(HEAPS[2], 0.2, 0.8, 0.3, 0); face.call(HEAPS[1], -1.2, 0.85, 0.35, 0); tool(g, Vector3(-2.2, 1.0, 4.9), Vector3(-2.7, 0.06, 5.7), 1); tool(g, Vector3(7.4, 0.12, 1.0), Vector3(8.4, 0.1, 1.7), 1)
	crate(g, Transform3D(Basis(Vector3.UP, 0.35), Vector3(-4.3, 0.38, 3.6)), 0.85); crate(g, Transform3D(Basis(Vector3.UP, -0.2), Vector3(-8.2, 0.36, -0.6)), 0.8); crate(g, Transform3D(Basis(Vector3.UP, 0.1), Vector3(8.4, 0.34, -1.6)), 0.72); return g

static func coal_blocks(sd: int, shapes: int, heaps := HEAPS) -> Array: # [shape] -> transforms: big blocks ride the crown and front, middling ones cover the flanks, crumbs roll clear
	var r := RandomNumberGenerator.new(); r.seed = sd; var out := []
	for i in shapes: out.append([] as Array[Transform3D])
	var add := func(p: Vector3, s: float) -> void: out[r.randi() % shapes].append(Transform3D(Basis.from_euler(Vector3(r.randf() * 6, r.randf() * 6, r.randf() * 6)).scaled(Vector3.ONE * s), p))
	for q: Array in heaps:
		var k: float = q[1] / 3.9
		for i in int(1500 * k * k): var f := sqrt(r.randf()) * 1.07; add.call(heap_at(q, f, r.randf() * TAU) + Vector3(0, 0.02, 0), r.randf_range(0.05, 0.13))
		for i in int(430 * k * k): var f := sqrt(r.randf()) * 1.05; add.call(heap_at(q, f, r.randf() * TAU) + Vector3(0, 0.04, 0), r.randf_range(0.13, 0.23))
		for i in int(105 * k): var f := pow(r.randf(), 0.8); var a := r.randfn(0.1, 0.62); add.call(heap_at(q, f, a) + Vector3(0, 0.05, 0), r.randf_range(0.22, 0.4) * lerpf(1.12, 0.85, f))
		for i in int(26 * k): add.call(heap_at(q, r.randf() * 0.28, r.randf() * TAU) + Vector3(0, 0.03, 0), r.randf_range(0.26, 0.42))
		for i in int(110 * k): var a := r.randf() * TAU; var d: float = q[1] * (1.04 + absf(r.randfn(0, 0.2))); add.call(q[0] + Vector3(sin(a) * d, 0.1, cos(a) * d), r.randf_range(0.04, 0.12) if r.randf() < 0.8 else r.randf_range(0.14, 0.24))
	return out

static func timber_yard(sd: int) -> Geo: # log stacks, crates, pallets, chopping block
	var g := Geo.new(sd); Models.lamps.clear(); var r := g.rng
	for q in [[Vector3(-3.0, 0, -1.4), 3.6, 0.27, 4], [Vector3(-3.4, 0, 1.6), 1.9, 0.18, 4]]:
		for row in q[3]: for k in q[3] - row: var y: float = q[2] * (1 + row * 1.72); var o: Vector3 = q[0] + Vector3((k + row * 0.5) * q[2] * 2.02 - 0.6, y, r.randf_range(-0.12, 0.12)); trunk(g, o - Vector3(0, 0, q[1] / 2), o + Vector3(0, 0, q[1] / 2), q[2] * r.randf_range(0.86, 1.0))
	for c in [[0.6, 0.5, -1.7, 1.0], [1.75, 0.5, -1.7, 1.0], [2.9, 0.48, -1.5, 0.96], [0.65, 1.48, -1.75, 0.94], [1.85, 1.5, -1.6, 0.98], [2.95, 1.4, -1.55, 0.86], [1.8, 2.45, -1.7, 0.9], [0.75, 2.2, -1.7, 0.5]]: crate(g, Transform3D(Basis(Vector3.UP, r.randf_range(-0.12, 0.12)), Vector3(c[0], c[1], c[2])), c[3])
	for q in [[Vector3(0.2, 0, 0.5), 1], [Vector3(-5.4, 0, -0.6), 3]]:
		for j in q[1]:
			for i in 7: g.at("plankphoto", q[0] + Vector3(-0.6 + i * 0.2, 0.19 + j * 0.2, 0), Vector3(0.15, 0.03, 1.1), g.vary(DARK, 0.15))
			for z in [-0.48, 0.0, 0.48]: g.at("plankphoto", q[0] + Vector3(0, 0.1 + j * 0.2, z), Vector3(1.35, 0.14, 0.12), DARK)
	crate(g, Transform3D(Basis(Vector3.UP, 0.1), Vector3(-5.5, 0.92, -0.6)), 0.6); var b := Vector3(-0.9, 0, 2.3); trunk(g, b, b + Vector3(0, 0.62, 0), 0.33); tool(g, b + Vector3(0.75, 1.2, -0.1), b + Vector3(0.05, 0.68, 0), 2)
	for i in 70: var a := r.randf() * TAU; var d := absf(r.randfn(0, 0.75)) + 0.36; g.at("plankphoto", b + Vector3(sin(a) * d, 0.07, cos(a) * d), Vector3(r.randf_range(0.05, 0.16), 0.02, 0.035), Color(1.9, 1.5, 1.0), r.randf() * 6)
	for i in 4: g.at("plankphoto", Vector3(3.2 + r.randf() * 0.5, 0.08 + i * 0.05, 1.9 + r.randf() * 0.3), Vector3(1.9, 0.05, 0.2), g.vary(DARK, 0.2), r.randf_range(-0.9, 0.5))
	for i in 5: g.loft("cloth", [[1.5, 0.07 + i * 0.035, 2.2, 0.27 - i * 0.02, 0.24 - i * 0.02], [1.5, 0.1 + i * 0.035, 2.2, 0.3 - i * 0.02, 0.27 - i * 0.02], [1.5, 0.13 + i * 0.035, 2.2, 0.27 - i * 0.02, 0.24 - i * 0.02]], 16, ROPE)
	return g

static func girder(g: Geo, a: Vector3, b: Vector3, s: float, roll := 0.0) -> void:
	var x := (b - a).normalized(); var up := Vector3.UP if absf(x.y) < 0.9 else Vector3.RIGHT; var z := x.cross(up).normalized(); var y := z.cross(x); var B := Basis(x, y, z).rotated(x, roll); var m := (a + b) / 2; var l := a.distance_to(b); var c := g.vary(Color(1.35, 0.92, 0.72), 0.2)
	g.box("rustphoto", Transform3D(B, m), Vector3(l, s, s * 0.12), c); for q: float in [-1.0, 1.0]: g.box("rustphoto", Transform3D(B, m + B.y * q * s * 0.5), Vector3(l, s * 0.11, s * 0.78), c)

static func steel_pile(sd: int) -> Geo:
	var g := Geo.new(sd); Models.lamps.clear(); var r := g.rng
	for i in 34:
		var lv := i / 34.0; var a := r.randf() * PI; var l := lerpf(5.2, 3.4, lv) * r.randf_range(0.65, 1.0); var c := Vector3(r.randfn(0, 1.1 * (1 - lv)), 0.2 + lv * 2.3, r.randfn(0, 0.85 * (1 - lv))); var d := Vector3(cos(a), r.randf_range(-0.13, 0.13), sin(a)) * l / 2; girder(g, c - d, c + d, r.randf_range(0.24, 0.42), PI / 2 if r.randf() < 0.25 else 0.0)
	girder(g, Vector3(-2.4, 3.4, 0.7), Vector3(2.5, 2.1, 0.9), 0.46); girder(g, Vector3(-1.6, 1.7, 1.7), Vector3(1.5, 3.4, -1.0), 0.42)
	for q in [[Vector3(-2.1, 0, 1.75), 0.2], [Vector3(2.0, 0, 1.6), -0.25]]: # corrugated sheets leaning on the pile
		for i in 14: var s := 0.095; var w0 := (i - 7) * s; var z0 := 0.045 * (1 if i % 2 else -1); var x := Transform3D(Basis(Vector3.UP, q[1]) * Basis(Vector3.RIGHT, -0.55), q[0]); g.quad("rustphoto", x * Vector3(w0, 0, z0), x * Vector3(w0 + s, 0, -z0), x * Vector3(w0 + s, 2.3, -z0), x * Vector3(w0, 2.3, z0), Color(1.6, 1.05, 0.8)); g.quad("rustphoto", x * Vector3(w0 + s, 0, -z0), x * Vector3(w0, 0, z0), x * Vector3(w0, 2.3, z0), x * Vector3(w0 + s, 2.3, -z0))
	gear(g, Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.9, 0.5, 2.5)), 0.48); gear(g, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-1.4, 0.12, 3.1)), 0.34)
	for i in 5: var y := 0.09 + i * 0.05; for k in 16: var a := k * TAU / 16 + i * 0.2; g.box("iron", Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, (k % 2) * 1.2), Vector3(-2.6 + sin(a) * (0.42 - i * 0.03), y, 3.2 + cos(a) * (0.42 - i * 0.03))), Vector3(0.16, 0.05, 0.08))
	tool(g, Vector3(-0.35, 1.35, 1.9), Vector3(-0.25, 0.08, 2.5), 3); tool(g, Vector3(0.35, 1.2, 1.9), Vector3(0.6, 0.12, 2.7), 1); crate(g, Transform3D(Basis(Vector3.UP, -0.25), Vector3(2.1, 0.36, 2.9)), 0.72); return g

static func gear(g: Geo, x: Transform3D, r: float, kind := "rustphoto") -> void: # face along +Z
	for i in 20: var a := i * TAU / 20; g.box(kind, x * Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * r), Vector3(r * 0.2, r * 0.17, r * 0.2)); var b := (i + 0.5) * TAU / 20; g.box(kind, x * Transform3D(Basis(Vector3.BACK, b), Vector3(cos(b), sin(b), 0) * r * 0.86), Vector3(r * 0.2, r * 0.3, r * 0.16))
	for i in 3: g.box(kind, x * Transform3D(Basis(Vector3.BACK, i * PI / 3), Vector3.ZERO), Vector3(r * 1.7, r * 0.13, r * 0.1))
	g.pipe(kind, x * Vector3(0, 0, -r * 0.14), x * Vector3(0, 0, r * 0.18), r * 0.2, Color.WHITE, -1, 12)

static func boardwalk(path: PackedVector3Array, sd: int, main: Node, half := 1.42, order := 0) -> Geo: # planks along a smooth path, with a steam main beside them
	var g := Geo.new(sd); Models.lamps.clear(); var r := g.rng; var n := path.size(); var prev := {}; var wide := half > 1.3; var shut := func(p: Vector3) -> bool:
		for k in main.walks.size(): if k != order: for q: Vector3 in main.walks[k].fine: if Vector2(p.x - q.x, p.z - q.z).length() < main.walks[k].half + 0.25: return true
		return false
	for i in range(1, n - 1):
		var p := path[i]; var d := (path[i + 1] - path[i - 1]).normalized(); var s := d.cross(Vector3.UP); var y: float = main.ground_base(p.x, p.z) + 0.4 + 0.004 * (order % 9); p.y = y; var yw := atan2(d.x, d.z)
		g.box("plankphoto", Transform3D(Basis(Vector3.UP, yw + r.randf_range(-0.025, 0.025)) * Basis(Vector3.BACK, r.randf_range(-0.008, 0.008)), p + s * r.randf_range(-0.05, 0.05)), Vector3(half * 2 - 0.09 + r.randf() * 0.2, 0.075, 0.255), g.vary(Color(0.95, 0.92, 0.88), 0.2))
		if i % 5 == 1:
			var c := { l = p - s * (half - 0.26) + Vector3(0, 0.09, 0), r = p + s * (half - 0.26) + Vector3(0, 0.09, 0), pipe = p + s * (half + 0.3) + Vector3(0, -0.06, 0), low = p + Vector3(0, -0.16, 0) }
			for k in ["l", "r", "pipe"]: c[k + "x"] = shut.call(c[k])
			if not prev.is_empty():
				for k in ["l", "r"]: if not (c[k + "x"] or prev[k + "x"]): g.beam("plankphoto", prev[k], c[k], 0.17, 0.1, Color(0.82, 0.8, 0.77))
				for q: float in [-half * 0.63, half * 0.63]: g.beam("timber", prev.low + s * q, c.low + s * q, 0.14, 0.2, DARK)
				if wide and not (c.pipex or prev.pipex): g.pipe("steel", prev.pipe, c.pipe, 0.135, Color.WHITE, -1, 10); g.ball("copper", c.pipe, Vector3.ONE * 0.165, Color.WHITE, 0, 10)
			for q: float in [-half, half]: if not c["lx" if q < 0 else "rx"]: g.at("timberv", p + s * q + Vector3(0, -0.22, 0), Vector3(0.2, 0.85, 0.2), g.vary(DARK, 0.15), yw); g.at("snowflat", p + s * q + Vector3(0, 0.22, 0), Vector3(0.21, 0.05, 0.21), Color.WHITE, yw)
			if i % 40 == 21 and wide and not c.pipex: # brass valve
				g.pipe("copper", c.pipe - d * 0.22, c.pipe + d * 0.22, 0.23, Color(1.2, 1.1, 0.8)); g.pipe("copper", c.pipe, c.pipe + Vector3(0, 0.45, 0), 0.05); for k in 10: var a := k * TAU / 10; var b := (k + 1) * TAU / 10; g.beam("copper", c.pipe + Vector3(sin(a) * 0.22, 0.45, cos(a) * 0.22), c.pipe + Vector3(sin(b) * 0.22, 0.45, cos(b) * 0.22), 0.035, 0.035)
			prev = c
	return g

static func kiln_kit(m: Node) -> Geo: # working parts added round the brick bottle: dials, firebox doors, copper hoops, stays
	var g := Geo.new(77); Models.lamps.clear()
	for deg in [34, 124, 259]:
		var a := deg_to_rad(deg); var x := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -0.23), Vector3(sin(a) * 6.72, 13.1, cos(a) * 6.72)); disc(g, "gauge", x, 1.25); g.lathe("iron", x * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -0.35)), PackedVector2Array([Vector2(1.5, 0), Vector2(1.5, 0.5), Vector2(1.25, 0.56), Vector2(1.22, 0.34)]), 32, Color(0.9, 0.9, 0.95))
		for i in 12: var b := i * TAU / 12; g.ball("iron", x * Vector3(cos(b) * 1.38, sin(b) * 1.38, 0.2), Vector3.ONE * 0.06, Color.WHITE, 0, 6)
		g.pipe("copper", x * Vector3(0, -1.3, -0.1), x * Vector3(0, -3.6, 0.5), 0.13); g.pipe("copper", x * Vector3(0, 1.35, -0.1), x * Vector3(0, 2.6, -0.4), 0.2); g.ball("copper", x * Vector3(0, 2.7, -0.42), Vector3(0.3, 0.42, 0.3))
	for i in 12: # fire seen through the grates, from the render
		var a := i * TAU / 12; var x := Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 8.92); pic(g, "grate", [x * Vector3(-0.98, 0.95, 0), x * Vector3(0.98, 0.95, 0), x * Vector3(0.98, 2.35, 0), x * Vector3(-0.98, 2.35, 0)], [Vector2(0.03, 0.97), Vector2(0.97, 0.97), Vector2(0.97, 0.1), Vector2(0.03, 0.1)])
	for y in [[11.9, 6.8], [15.6, 5.28], [22.2, 3.18], [25.2, 2.86]]: g.lathe("copper", Transform3D(Basis(), Vector3(0, y[0], 0)), PackedVector2Array([Vector2(y[1], -0.22), Vector2(y[1] + 0.14, -0.16), Vector2(y[1] + 0.14, 0.16), Vector2(y[1] - 0.05, 0.22)]), 64)
	for i in 6: # stays pegged into the quarry floor
		var a := i * TAU / 6 + 0.05; var o := Vector3(sin(a), 0, cos(a)); var e := o * 16.4; e.y = m.ground_base(e.x, e.z); g.pipe("iron", o * 5.3 + Vector3(0, 15.6, 0), e + Vector3(0, 0.4, 0), 0.045, Color.WHITE, -1, 6); g.pipe("timberv", e - o * 0.1 - Vector3(0, 0.4, 0), e + o * 0.12 + Vector3(0, 0.7, 0), 0.17, DARK); g.lathe("iron", Transform3D(Basis(), e + Vector3(0, 0.3, 0)), PackedVector2Array([Vector2(0.18, 0), Vector2(0.21, 0.05), Vector2(0.21, 0.15), Vector2(0.18, 0.2)]), 10)
	return g

static func disc(g: Geo, kind: String, x: Transform3D, r: float) -> void:
	for i in 28: var a := i * TAU / 28; var b := (i + 1) * TAU / 28; pic(g, kind, [x * Vector3.ZERO, x * Vector3(cos(a) * r, sin(a) * r, 0), x * Vector3(cos(b) * r, sin(b) * r, 0)], [Vector2(0.5, 0.5), Vector2(0.5 + cos(a) * 0.47, 0.5 - sin(a) * 0.47), Vector2(0.5 + cos(b) * 0.47, 0.5 - sin(b) * 0.47)])

static func ox_kit() -> Geo: # plumbing, gears and lamps for the Iron Ox, in body space
	var g := Geo.new(78); Models.lamps.clear()
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 0.95, 3.28, -0.15); g.pipe("copper", c - Vector3(0, 0, 0.62), c + Vector3(0, 0, 0.62), 0.25, Color.WHITE, -1, 16); for e: float in [-0.62, 0.62]: g.ball("copper", c + Vector3(0, 0, e), Vector3(0.25, 0.25, 0.14)); g.pipe("iron", c + Vector3(0, 0, e * 0.62 - 0.04), c + Vector3(0, 0, e * 0.62 + 0.04), 0.275, Color.WHITE, -1, 16)
		g.pipe("copper", c + Vector3(s * 0.1, -0.2, 0.35), Vector3(s * 1.2, 2.72, 0.2), 0.05); g.pipe("copper", Vector3(s * 1.2, 2.72, 0.2), Vector3(s * 1.2, 2.72, -0.55), 0.05); g.pipe("copper", Vector3(s * 1.2, 2.72, -0.55), Vector3(s * 1.14, 2.3, -0.55), 0.05); g.ball("copper", Vector3(s * 1.2, 2.72, 0.2), Vector3.ONE * 0.075); g.ball("copper", Vector3(s * 1.2, 2.72, -0.55), Vector3.ONE * 0.075); g.pipe("copper", c + Vector3(0, 0.22, -0.3), c + Vector3(0, 0.52, -0.3), 0.045)
		var y := Basis(Vector3.UP, s * PI / 2); gear(g, Transform3D(y, Vector3(s * 1.2, 2.28, 0.12)), 0.36); gear(g, Transform3D(y, Vector3(s * 1.2, 2.5, -0.3)), 0.2)
		disc(g, "gauge", Transform3D(y, Vector3(s * 1.16, 2.72, 0.62)), 0.15); Models.lantern(g, Vector3(s * 0.8, 2.12, 1.95)); g.beam("iron", Vector3(s * 0.8, 2.5, 1.45), Vector3(s * 0.8, 2.5, 2.0), 0.04, 0.04)
		for q in [[-0.7, 0.95], [0.6, -0.9]]: Camp.rope(g, Vector3(s * 0.85, 1.85, q[0]), Vector3(s * 1.25, 1.95, q[1] * 1.1), 0.028, 0.16)
	pic(g, "grate", [Vector3(0.5, 2.14, -1.86), Vector3(-0.5, 2.14, -1.86), Vector3(-0.5, 2.84, -1.86), Vector3(0.5, 2.84, -1.86)], [Vector2(0.02, 0.98), Vector2(0.98, 0.98), Vector2(0.98, 0.02), Vector2(0.02, 0.02)])
	for i in 24: var a := i * TAU / 24; g.ball("iron", Vector3(sin(a) * 1.1, 2.55 + cos(a) * 1.1, 1.36), Vector3.ONE * 0.045, Color(1.3, 1.3, 1.3), 0, 6)
	return g
