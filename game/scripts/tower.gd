class_name Tower
extends RefCounted
## The furnace tower, built to the measurements of refs/14.webp. 30 m tall, door towards +Z.
const STACKS := 8; const CROWN := 24.3; const TOP := 30.0

static func V(a: Array) -> PackedVector2Array: return PackedVector2Array(a.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))
static func P(deg: float, r: float, y: float) -> Vector3: var a := deg_to_rad(deg); return Vector3(sin(a) * r, y, cos(a) * r)
static func face(deg: float, r: float, y: float, tilt := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(deg)) * Basis(Vector3.RIGHT, tilt), P(deg, r, y))

static func band(g: Geo, r: float, y: float, h := 0.35, out := 0.16, kind := "bronze") -> void: g.lathe(kind, Transform3D(), V([[r - 0.02, y], [r + out * 0.7, y + h * 0.08], [r + out, y + h * 0.3], [r + out, y + h * 0.7], [r + out * 0.7, y + h * 0.92], [r - 0.02, y + h]]), 72)
static func rivets(g: Geo, r: float, y: float, n: int, s := 0.055) -> void: for i in n: g.ball("iron", P(i * 360.0 / n, r, y), Vector3.ONE * s, Color(1.35, 1.35, 1.35), 0, 5)

static func bend(g: Geo, kind: String, pts: Array, r: float, flange := true) -> void: # a run of pipe with rounded elbows and bolted flanges
	var c := Curve3D.new()
	for i in pts.size():
		var p: Vector3 = pts[i]
		if i == 0 or i == pts.size() - 1: c.add_point(p); continue
		var a: Vector3 = (pts[i - 1] - p); var b: Vector3 = (pts[i + 1] - p); var k := minf(r * 2.4, minf(a.length(), b.length()) * 0.48); a = a.normalized() * k; b = b.normalized() * k; c.add_point(p + a, Vector3.ZERO, -a * 0.56); c.add_point(p + b, -b * 0.56, Vector3.ZERO)
	c.bake_interval = r * 0.45; var L := c.tessellate(4, 6); var seg := 18; var rows := []; var up := Vector3.UP
	for i in L.size():
		var d := (L[mini(i + 1, L.size() - 1)] - L[maxi(i - 1, 0)]).normalized(); if absf(d.dot(up)) > 0.98: up = Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.FORWARD
		var x := up.cross(d).normalized(); up = d.cross(x).normalized(); rows.append([L[i], x, up])
	var t := g.st(kind); var run := 0.0
	for i in rows.size() - 1:
		var A: Array = rows[i]; var B: Array = rows[i + 1]; var l: float = A[0].distance_to(B[0])
		for k in seg:
			var a0 := TAU * k / seg; var a1 := TAU * (k + 1) / seg; var n: Array = [A[1] * cos(a0) + A[2] * sin(a0), A[1] * cos(a1) + A[2] * sin(a1), B[1] * cos(a1) + B[2] * sin(a1), B[1] * cos(a0) + B[2] * sin(a0)]; var p: Array = [A[0] + n[0] * r, A[0] + n[1] * r, B[0] + n[2] * r, B[0] + n[3] * r]; var uv := [Vector2(a0 * r, run), Vector2(a1 * r, run), Vector2(a1 * r, run + l), Vector2(a0 * r, run + l)]
			for w: int in [0, 2, 1, 0, 3, 2]: g._v(t, p[w], n[w], uv[w], Color.WHITE, 0)
		run += l
	if flange: for i in range(0, pts.size() - 1): for f in [0.0, 1.0]: var d: Vector3 = (pts[i + 1] - pts[i]).normalized(); var e: Vector3 = pts[i].lerp(pts[i + 1], f) + d * (r * 2.5 if f == 0.0 and i > 0 else (0.1 if f == 0.0 else (-r * 2.5 if i < pts.size() - 2 else -0.1))); g.pipe("iron", e - d * 0.07, e + d * 0.07, r * 1.24, Color.WHITE, -1, 18)

static func rail(g: Geo, r: float, y: float, from: float, to: float, h := 1.05) -> void:
	var n := maxi(3, int(deg_to_rad(absf(to - from)) * r / 0.55)); for i in n + 1:
		var a := lerpf(from, to, float(i) / n); g.beam("iron", P(a, r, y), P(a, r, y + h), 0.045, 0.045)
		if i < n: var b := lerpf(from, to, float(i + 1) / n); g.beam("iron", P(a, r, y + h), P(b, r, y + h), 0.07, 0.07); g.beam("iron", P(a, r, y + h * 0.52), P(b, r, y + h * 0.52), 0.035, 0.035); g.beam("iron", P(a, r, y + 0.08), P(b, r, y + 0.08), 0.03, 0.12)

static func dial(g: Geo, x: Transform3D, r: float) -> void: # clock face in a turned bronze bezel
	Camp.disc(g, "gauge", x * Transform3D(Basis(), Vector3(0, 0, 0.1)), r); g.lathe("bronze", x * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -0.15)), V([[r * 1.24, 0], [r * 1.26, 0.2], [r * 1.18, 0.32], [r * 1.04, 0.36], [r * 0.99, 0.24]]), 40); for i in 12: var a := i * TAU / 12; g.ball("iron", x * Vector3(cos(a) * r * 1.16, sin(a) * r * 1.16, 0.2), Vector3.ONE * r * 0.05, Color.WHITE, 0, 5)

static func plaque(g: Geo, x: Transform3D, w: float, h: float) -> void: # bolted inspection hatch
	g.box("plate", x, Vector3(w, h, 0.16)); g.box("bronze", x * Transform3D(Basis(), Vector3(0, 0, 0.09)), Vector3(w * 0.72, h * 0.72, 0.1)); g.box("iron", x * Transform3D(Basis(), Vector3(0, 0, 0.15)), Vector3(w * 0.5, h * 0.46, 0.08)); for sx: float in [-1.0, 1.0]: for sy: float in [-1.0, 1.0]: g.ball("iron", x * Vector3(sx * w * 0.42, sy * h * 0.42, 0.1), Vector3.ONE * 0.05, Color(1.4, 1.4, 1.4), 0, 5)

static func governor_base(g: Geo, p: Vector3) -> void: g.lathe("bronze", Transform3D(Basis(), p), V([[0.62, 0], [0.62, 0.16], [0.42, 0.28], [0.34, 0.8], [0.46, 0.95], [0.3, 1.1], [0.16, 1.25], [0.13, 2.1]]), 22)

static func governor(s := 1.0) -> Geo: # spinning head: crossbar, four arms, two heavy balls. Turns about Y
	var g := Geo.new(200); g.pipe("bronze", Vector3(0, 0, 0), Vector3(0, 2.5 * s, 0), 0.07 * s); g.ball("bronze", Vector3(0, 2.55 * s, 0), Vector3.ONE * 0.13 * s); g.lathe("bronze", Transform3D(Basis(), Vector3(0, 0.9 * s, 0)), V([[0.2 * s, 0], [0.2 * s, 0.22 * s], [0.08 * s, 0.3 * s]]), 14)
	for q: float in [-1.0, 1.0]: g.beam("iron", Vector3(q * 0.1 * s, 2.4 * s, 0), Vector3(q * 1.1 * s, 0.95 * s, 0), 0.07 * s, 0.09 * s); g.beam("iron", Vector3(q * 0.12 * s, 1.1 * s, 0), Vector3(q * 0.68 * s, 1.55 * s, 0), 0.05 * s, 0.06 * s); g.ball("bronze", Vector3(q * 1.13 * s, 0.78 * s, 0), Vector3.ONE * 0.36 * s, Color.WHITE, 0, 18); g.ball("bronze", Vector3(q * 0.68 * s, 1.55 * s, 0), Vector3.ONE * 0.08 * s, Color.WHITE, 0, 8)
	return g

static func build() -> Geo:
	var g := Geo.new(90); Models.lamps.clear()
	# ground ring and base drum with its ribbed skirt
	g.lathe("slate", Transform3D(), V([[11.0, -0.5], [10.9, 0.25], [8.6, 0.34]]), 72); g.lathe("plate", Transform3D(), V([[8.75, 0.2], [8.7, 5.0]]), 72); band(g, 8.7, 0.3, 0.5, 0.22, "iron"); band(g, 8.7, 4.3, 0.22, 0.12); band(g, 8.7, 4.95, 0.5, 0.3)
	rivets(g, 8.76, 1.15, 90); rivets(g, 8.76, 4.05, 90)
	for i in 36: # squat buttress feet and pipes tucked round the base
		var a := i * 10.0 + 5.0; if absf(wrapf(a, -180, 180)) < 22 or absf(wrapf(a - 180, -180, 180)) < 16: continue
		if i % 3 == 2: bend(g, "bronze", [P(a, 8.6, 2.1), P(a, 9.75, 2.1), P(a, 9.75, 0.1)], 0.24, true)
		else: g.box("iron", face(a, 9.15, 0.75, 0.0), Vector3(0.62, 1.5, 1.1)); g.box("iron", face(a, 9.0, 1.62, 0.55), Vector3(0.62, 0.16, 1.15))
	for i in 12: # tall ribs up the drum and over the shoulder
		var a := i * 30.0 + 15.0; if absf(wrapf(a, -180, 180)) < 14: continue
		g.box("iron", face(a, 8.82, 2.7), Vector3(0.36, 4.8, 0.3)); for y in [1.4, 2.6, 3.8]: g.ball("iron", P(a, 9.0, y), Vector3.ONE * 0.07, Color(1.4, 1.4, 1.4), 0, 5)
	# domed shoulder: overlapping plates with raised seams
	var dome := [[8.95, 5.4], [8.75, 6.0], [8.2, 6.65], [7.4, 7.25], [6.6, 7.7], [6.2, 7.9]]; g.lathe("plate", Transform3D(), V(dome), 72)
	for i in 24: for k in dome.size() - 1: g.beam("bronze" if i % 2 else "iron", P(i * 15.0, dome[k][0] + 0.03, dome[k][1] + 0.03), P(i * 15.0, dome[k + 1][0] + 0.03, dome[k + 1][1] + 0.03), 0.14, 0.12)
	# second drum, with barred windows and small dials
	g.lathe("plate", Transform3D(), V([[6.25, 7.7], [6.0, 8.1], [5.95, 11.2]]), 64); band(g, 6.05, 7.85, 0.45, 0.28); band(g, 5.95, 10.5, 0.2, 0.12, "iron"); rivets(g, 6.0, 8.6, 60)
	for a in [-6.0, 44.0, 176.0 - 30, 214.0]: dial(g, face(a, 5.98, 9.8), 0.72)
	for a in [-46.0, 90.0, 118.0, 250.0, 286.0]: var x := face(a, 5.98, 9.7); g.quad("glow", x * Vector3(-0.7, -0.95, 0.03), x * Vector3(0.7, -0.95, 0.03), x * Vector3(0.7, 0.95, 0.03), x * Vector3(-0.7, 0.95, 0.03), Color(1, 0.33, 0.07)); for i in 5: g.box("iron", x * Transform3D(Basis(), Vector3(-0.6 + i * 0.3, 0, 0.09)), Vector3(0.06, 2.0, 0.08)); g.box("iron", x * Transform3D(Basis(), Vector3(0, -0.98 + i * 0.49, 0.08)), Vector3(1.6, 0.09, 0.12))
	# balcony on curved brackets
	g.lathe("iron", Transform3D(), V([[5.9, 10.75], [8.7, 11.1], [9.25, 11.25], [9.25, 11.62], [5.0, 11.64]]), 64); band(g, 9.2, 11.28, 0.3, 0.1); rail(g, 9.12, 11.62, 0, 360)
	for i in 20: # brackets sweep out from the drum
		var prev := P(i * 18.0, 6.0, 8.5)
		for k in range(1, 8): var f := k / 7.0; var q := P(i * 18.0, 6.0 + 2.9 * pow(f, 2.3), 8.5 + 2.45 * pow(f, 0.8)); g.beam("iron", prev, q, 0.17, 0.2); prev = q
	# main shaft: plated courses, bronze belts, hatches, the great clock, risers
	g.lathe("plate", Transform3D(), V([[5.15, 11.6], [5.02, 12.2], [4.95, 20.8]]), 64); for y in [12.0, 16.7, 20.6]: band(g, 4.98, y, 0.42, 0.22)
	for y in [12.7, 14.6, 16.4, 17.4, 19.2, 20.4]: rivets(g, 5.0, y, 56, 0.05)
	for i in 16: var a := i * 22.5 + 11.25; if absf(wrapf(a - 180, -180, 180)) > 26: g.box("iron", face(a, 5.03, 16.3), Vector3(0.2, 8.4, 0.16)); if i % 2: bend(g, "bronze", [P(a - 8, 5.0, 19.6), P(a - 8, 5.35, 19.6), P(a - 8, 5.35, 13.0), P(a - 8, 5.0, 13.0)], 0.1, false)
	dial(g, face(-3, 4.98, 15.0), 1.02); plaque(g, face(-3, 5.05, 18.9), 1.5, 1.7); for q in [[-34, 14.4], [32, 14.9], [62, 18.6], [-70, 18.4], [98, 14.8], [92, 18.6], [-104, 14.6], [128, 18.3]]: plaque(g, face(q[0], 5.03, q[1]), 0.95, 1.35)
	for a in [-58.0, 142.0, 226.0]: bend(g, "bronze", [P(a, 5.0, 18.7), P(a, 5.75, 18.7), P(a, 5.75, 11.7)], 0.3)
	# lookout on the east side
	var B := P(74, 6.5, 17.3); g.lathe("iron", Transform3D(Basis(), B), V([[0.1, -0.5], [1.2, -0.16], [1.55, 0], [1.55, 0.16], [0, 0.17]]), 26); for i in 14: var a := i * TAU / 14; var b := (i + 1) * TAU / 14; var o := Vector3(sin(a), 0, cos(a)) * 1.48; var e := Vector3(sin(b), 0, cos(b)) * 1.48; g.beam("iron", B + o + Vector3(0, 0.16, 0), B + o + Vector3(0, 1.2, 0), 0.04, 0.04); g.beam("iron", B + o + Vector3(0, 1.2, 0), B + e + Vector3(0, 1.2, 0), 0.06, 0.06); g.beam("iron", B + o + Vector3(0, 0.7, 0), B + e + Vector3(0, 0.7, 0), 0.03, 0.03)
	for q in [66.0, 82.0]: g.beam("iron", P(q, 5.0, 15.2), P(q, 7.2, 17.2), 0.12, 0.16)
	# flared crown carrying eight stacks
	g.lathe("plate", Transform3D(), V([[4.95, 20.8], [4.6, 21.4], [4.5, 24.2]]), 64); g.lathe("iron", Transform3D(), V([[4.5, 23.5], [6.2, 23.95], [6.6, 24.15], [6.6, 24.45], [2.0, 24.5]]), 64); band(g, 6.55, 24.15, 0.34, 0.12); rail(g, 6.35, 24.45, 0, 360, 1.0)
	for i in 24:
		var prev := P(i * 15.0, 5.05, 20.95); for k in range(1, 9): var f := k / 8.0; var q := P(i * 15.0, 5.05 + 1.45 * pow(f, 2.1), 20.95 + 3.1 * pow(f, 0.85)); g.beam("iron", prev, q, 0.15 if i % 3 else 0.26, 0.18 if i % 3 else 0.3); prev = q
	for i in STACKS:
		var a := i * 45.0 + 22.5; var c := P(a, 6.75, 0); g.lathe("plate", Transform3D(Basis(), c), V([[0.25, 21.0], [0.62, 21.5], [0.72, 22.0], [0.72, 22.4], [0.66, 22.5], [0.66, 25.2], [0.8, 25.3], [0.8, 25.7], [0.6, 25.85], [0.52, 28.9], [0.66, 29.05], [0.72, 29.5], [0.7, TOP], [0.5, TOP], [0.46, 28.6]]), 26)
		for y in [22.05, 24.4, 26.8, 28.4]: g.lathe("bronze", Transform3D(Basis(), c), V([[0.6 if y > 26 else 0.7, y], [0.72 if y > 26 else 0.82, y + 0.03], [0.72 if y > 26 else 0.82, y + 0.2], [0.6 if y > 26 else 0.7, y + 0.23]]), 26)
		var d := P(a + 22.5, 5.6, 24.5); if i % 2: g.lathe("copper", Transform3D(Basis(), d), V([[0.42, 0], [0.42, 0.25], [0.28, 0.35], [0.26, 1.5], [0.4, 1.6], [0.4, 1.85], [0.26, 1.85], [0.22, 1.3]]), 18)
		else: g.lathe("bronze", Transform3D(Basis(), d), V([[0.36, 0], [0.36, 0.5], [0.24, 0.6], [0.24, 1.5], [0.33, 1.6], [0.33, 1.9], [0.12, 2.1], [0.1, 2.6], [0, 2.65]]), 18)
	# the open crucible
	g.lathe("plate", Transform3D(), V([[2.75, 24.4], [2.7, 25.0], [2.45, 25.2], [2.4, 28.1], [2.62, 28.25], [2.62, 28.6], [2.2, 28.6], [2.05, 27.2], [0.0, 27.1]]), 48); for y in [25.05, 26.6, 28.2]: band(g, 2.45 if y < 28 else 2.6, y, 0.26, 0.12, "copper")
	for i in 10: var a := i * 36.0; g.lathe("bronze", Transform3D(Basis(), P(a, 2.68, 25.2)), V([[0.26, 0], [0.3, 0.2], [0.24, 1.5], [0.34, 1.7], [0.2, 2.0], [0.05, 2.3]]), 12)
	for i in 90: Camp.lump(g, Vector3(g.rng.randfn(0, 0.85), 27.2 + g.rng.randf() * 0.35, g.rng.randfn(0, 0.85)), g.rng.randf_range(0.16, 0.34))
	# firebox doors: brick-red iron under an arch, one leaf open on the fire
	var D := Vector3(0, 0, 8.72); g.box("plate", Transform3D(Basis(), Vector3(0, 2.2, 8.5)), Vector3(5.9, 4.4, 1.0)); for s: float in [-1.0, 1.0]: g.box("iron", Transform3D(Basis(), Vector3(s * 2.75, 2.0, 9.05)), Vector3(0.5, 4.0, 0.5))
	for i in 14: # voussoirs, each square to the curve
		var a := PI * i / 14.0; var b := PI * (i + 1) / 14.0; var p := Vector3(cos(a) * 2.72, 3.2 + sin(a) * 1.35, 9.08); var q := Vector3(cos(b) * 2.72, 3.2 + sin(b) * 1.35, 9.08); var d := (q - p).normalized(); g.box("bronze", Transform3D(Basis(d, Vector3.BACK.cross(d), Vector3.BACK), (p + q) * 0.5), Vector3(p.distance_to(q) + 0.05, 0.42, 0.44)); g.ball("iron", (p + q) * 0.5 + Vector3(0, 0, 0.24), Vector3.ONE * 0.06, Color(1.4, 1.4, 1.4), 0, 6)
	g.box("door", Transform3D(Basis(), Vector3(-1.22, 2.1, 9.1)), Vector3(2.34, 3.7, 0.16)); g.box("door", Transform3D(Basis(), Vector3(1.22, 2.1, 9.02)), Vector3(2.4, 3.7, 0.08)); Camp.pic(g, "grate", [Vector3(0.12, 1.5, 9.13), Vector3(2.2, 1.5, 9.13), Vector3(2.2, 3.7, 9.13), Vector3(0.12, 3.7, 9.13)], [Vector2(0.04, 0.96), Vector2(0.96, 0.96), Vector2(0.96, 0.04), Vector2(0.04, 0.04)]); for i in 8: g.beam("iron", Vector3(0.2 + i * 0.28, 1.45, 9.17), Vector3(0.2 + i * 0.28, 3.75, 9.17), 0.06, 0.06, Color(0.5, 0.4, 0.4))
	for y in [0.75, 3.3]: g.beam("iron", Vector3(-2.35, y, 9.22), Vector3(-0.1, y, 9.22), 0.06, 0.2); for s: float in [-1.75, -0.7]: g.box("bronze", Transform3D(Basis(), Vector3(s, 0.95, 9.2)), Vector3(0.75, 0.5, 0.08)); g.box("bronze", Transform3D(Basis(), Vector3(1.2, 0.95, 9.12)), Vector3(1.7, 0.5, 0.1))
	bend(g, "bronze", [Vector3(-1.2, 1.5, 9.22), Vector3(-1.2, 1.5, 9.42), Vector3(-1.2, 2.7, 9.42), Vector3(-1.2, 2.7, 9.22)], 0.05, false); for s: float in [-1.0, 1.0]: Models.lantern(g, Vector3(s * 3.35, 3.5, 9.3)); g.beam("iron", Vector3(s * 3.35, 3.95, 8.7), Vector3(s * 3.35, 3.95, 9.35), 0.05, 0.05)
	# side tanks, their risers, and the great mains that feed the streets
	for q in [[78.0, 11.3], [-78.0, 11.3]]:
		var c := P(q[0], q[1], 0); g.lathe("bronze", Transform3D(Basis(), c), V([[1.5, 0], [1.5, 0.4], [1.36, 0.5], [1.36, 4.9], [1.46, 5.0], [1.46, 5.25], [1.34, 5.35], [1.2, 6.0], [0.8, 6.5], [0.42, 6.75], [0.42, 7.2]]), 34); for y in [1.7, 3.2, 4.75]: g.lathe("iron", Transform3D(Basis(), c), V([[1.35, y], [1.46, y + 0.02], [1.46, y + 0.2], [1.35, y + 0.22]]), 34)
		bend(g, "bronze", [c + Vector3(0, 7.0, 0), c + Vector3(0, 8.4, 0), P(q[0], 5.9, 8.4)], 0.36); var w := face(q[0] * 0.55, 0, 0).basis.z; valve(g, c + w * 1.55 + Vector3(0, 3.0, 0), w, 0.55)
	for q in [[-97.0, 15.6, 3.5, 0.62], [97.0, 15.6, 3.5, 0.62], [52.0, 13.6, 2.9, 0.55], [-128.0, 13.2, 2.2, 0.48], [128.0, 13.2, 2.2, 0.48], [146.0, 11.8, 2.9, 0.42]]: bend(g, "bronze", [P(q[0], 8.5, q[2]), P(q[0], q[1], q[2]), P(q[0], q[1], -0.4)], q[3]); g.lathe("iron", face(q[0], 8.7, q[2]) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), V([[q[3] * 1.7, 0], [q[3] * 1.7, 0.2], [q[3] * 1.3, 0.35], [q[3] * 1.3, 0.8]]), 24)
	for a in [-34.0, 38.0, 70.0, -112.0, 112.0]: bend(g, "bronze", [P(a, 7.0, 7.45), P(a, 8.4, 7.1), P(a, 9.25, 5.6), P(a, 9.25, 0.2)], 0.24, false)
	for a in [-62.0, 62.0, 160.0]: valve(g, P(a, 9.0, 3.3), face(a, 0, 0).basis.z, 0.5)
	# lift gantry up the back
	for sx: float in [-2.1, 2.1]: for sz: float in [-9.9, -7.2]: g.beam("iron", Vector3(sx * 1.12, 0, sz - (1.0 if sz < -9 else 0.0)), Vector3(sx, 19.4, sz + (3.2 if sz < -9 else 1.5)), 0.28, 0.28)
	for i in 7:
		var y0 := 1.0 + i * 2.62; var y1 := y0 + 2.62; var z0 := lerpf(-10.9, -6.7, y0 / 19.4); var z1 := lerpf(-10.9, -6.7, y1 / 19.4); var x0 := lerpf(2.35, 2.1, y0 / 19.4); g.beam("iron", Vector3(-x0, y0, z0), Vector3(x0, y0, z0), 0.16, 0.2); g.beam("iron", Vector3(-x0, y0, z0), Vector3(x0, y1, z1), 0.09, 0.13); g.beam("iron", Vector3(x0, y0, z0), Vector3(-x0, y1, z1), 0.09, 0.13); for s: float in [-1.0, 1.0]: g.beam("iron", Vector3(s * x0, y0, z0), Vector3(s * x0, y1, z1 + 1.6), 0.08, 0.11)
	g.box("iron", Transform3D(Basis(), Vector3(0, 19.5, -6.0)), Vector3(4.9, 0.25, 2.6)); g.lathe("iron", Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0.5, 20.4, -6.4)), V([[0.75, 0], [0.75, 0.15], [0.55, 0.2], [0.55, 0.8], [0.75, 0.85], [0.75, 1.0]]), 24); for x in [-1.5, 1.5]: g.pipe("iron", Vector3(x, 3.4, -9.2), Vector3(x, 20.0, -6.5), 0.035)
	g.box("plate", Transform3D(Basis(), Vector3(0, 2.3, -9.3)), Vector3(3.0, 3.6, 2.0)); g.box("bronze", Transform3D(Basis(), Vector3(0, 2.4, -10.33)), Vector3(1.7, 2.5, 0.1))
	# ladders
	for q in [[100.0, 8.95, 0.3, 9.2, 5.0], [104.0, 6.2, 7.9, 8.9, 11.7]]: var a := P(q[0], q[1], q[2]); var b := P(q[0], q[3], q[4]); var t := Basis(Vector3.UP, deg_to_rad(q[0])).x * 0.28; for s: float in [-1.0, 1.0]: g.beam("iron", a + t * s, b + t * s, 0.05, 0.07); for i in 17: g.beam("iron", a.lerp(b, i / 17.0) - t, a.lerp(b, i / 17.0) + t, 0.035, 0.035)
	for q in [[-52.0, 7.4], [52.0, 7.4], [128.0, 7.4]]: governor_base(g, P(q[0], q[1], 11.62))
	for i in 5: Models.lantern(g, P(i * 72.0 + 18, 9.15, 12.75))
	return g

static func valve(g: Geo, p: Vector3, n: Vector3, r: float) -> void:
	var x := Vector3.UP.cross(n).normalized(); g.pipe("iron", p - n * 0.5, p, 0.09); for i in 16: var a := i * TAU / 16; var b := (i + 1) * TAU / 16; g.beam("bronze", p + (x * cos(a) + Vector3.UP * sin(a)) * r, p + (x * cos(b) + Vector3.UP * sin(b)) * r, 0.08, 0.08)
	for i in 3: var a := i * PI / 3; g.beam("bronze", p - (x * cos(a) + Vector3.UP * sin(a)) * r, p + (x * cos(a) + Vector3.UP * sin(a)) * r, 0.05, 0.05)
