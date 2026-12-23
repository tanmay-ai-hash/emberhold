class_name Automaton
extends Node3D
## The quadruped operator, built to refs/13.webp: boiler body, geared flanks, governor, coal bunker, two claw arms and four planted legs.

signal stepped(at: Vector3)
const S := 1.25 ## metres in the model are multiplied by this
const HIPX := 1.3; const HIPY := 2.07; const ZF := 1.06; const ZR := -1.16
var main: Node3D; var mats := {}; var path: Callable; var body := Node3D.new(); var spin := Node3D.new(); var gears := []; var legs := []; var arms := []
var t := 0.0; var run := 0.0; var speed := 1.3; var gait := 0; var sink := 0.0; var go := 1.0

func V(a: Array) -> PackedVector2Array: return PackedVector2Array(a.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))
func _mi(g: Geo, parent: Node) -> MeshInstance3D: var m := MeshInstance3D.new(); m.mesh = g.mesh(mats); parent.add_child(m); return m

func hub(g: Geo, c: Vector3, r: float, half: float) -> void: # a turned joint: stepped rings and a ring of bolts on both faces, axis along X
	for s: float in [-1.0, 1.0]:
		g.lathe("iron", Transform3D(Basis(Vector3.BACK, -s * PI / 2), c), V([[r, 0], [r, half * 0.72], [r * 0.93, half * 0.86], [r * 0.8, half * 0.86], [r * 0.78, half * 0.74], [r * 0.6, half * 0.74], [r * 0.58, half], [r * 0.36, half * 1.06], [r * 0.34, half * 0.95], [r * 0.2, half * 0.98], [r * 0.18, half * 1.22], [0, half * 1.26]]), 30)
		g.lathe("bronze", Transform3D(Basis(Vector3.BACK, -s * PI / 2), c), V([[r * 0.6, half * 0.75], [r * 0.6, half * 0.92], [r * 0.5, half * 0.98]]), 30)
		for i in 12: var a := i * TAU / 12; g.ball("iron", c + Vector3(s * half * 0.88, cos(a) * r * 0.69, sin(a) * r * 0.69), Vector3.ONE * r * 0.055, Color(1.5, 1.5, 1.5), 0, 6)

func limb(L: float, w: float, r0: float, r1: float, sd: int) -> Geo: # hangs from the origin down -Y: twin plated cheeks with a slot, hubs at both ends
	var g := Geo.new(sd); hub(g, Vector3.ZERO, r0, w * 0.62); hub(g, Vector3(0, -L, 0), r1, w * 0.58)
	for s: float in [-1.0, 1.0]:
		for q: float in [-1.0, 1.0]: g.beam("plate", Vector3(s * w * 0.36, -r0 * 0.7, q * r0 * 0.52), Vector3(s * w * 0.36, -L + r1 * 0.7, q * r1 * 0.55), w * 0.2, r0 * 0.42)
		for y in [-r0 * 1.15, -L * 0.52, -L + r1 * 1.25]: g.box("plate", Transform3D(Basis(), Vector3(s * w * 0.36, y, 0)), Vector3(w * 0.18, L * 0.11, r0 * 1.1)); g.ball("iron", Vector3(s * w * 0.48, y, r0 * 0.36), Vector3.ONE * 0.022, Color(1.5, 1.5, 1.5), 0, 5); g.ball("iron", Vector3(s * w * 0.48, y, -r0 * 0.36), Vector3.ONE * 0.022, Color(1.5, 1.5, 1.5), 0, 5)
	g.box("iron", Transform3D(Basis(), Vector3(0, -L * 0.5, 0)), Vector3(w * 0.5, L * 0.55, r0 * 0.5)); g.pipe("bronze", Vector3(0, -L * 0.12, -r0 * 1.02), Vector3(0, -L * 0.55, -r0 * 0.98), 0.045); g.pipe("steel", Vector3(0, -L * 0.5, -r0 * 0.98), Vector3(0, -L * 0.9, -r1 * 0.9), 0.024); return g

func foot(sd: int) -> Geo: # origin at the ankle, sole 0.3 below
	var g := Geo.new(sd); hub(g, Vector3.ZERO, 0.13, 0.15); g.box("iron", Transform3D(Basis(), Vector3(0, -0.16, 0)), Vector3(0.2, 0.2, 0.24)); g.box("plate", Transform3D(Basis(), Vector3(0, -0.25, 0)), Vector3(0.36, 0.09, 0.42))
	for q: float in [-1.0, 1.0]:
		g.box("plate", Transform3D(Basis(Vector3.RIGHT, q * 0.42), Vector3(0, -0.19, q * 0.3)), Vector3(0.38, 0.07, 0.36)); for i in 4: g.lathe("iron", Transform3D(Basis(Vector3.RIGHT, q * 1.95), Vector3(-0.15 + i * 0.1, -0.235, q * 0.4)), V([[0.042, -0.05], [0.045, 0.04], [0.0, 0.17]]), 8)
		for sx: float in [-1.0, 1.0]: g.ball("iron", Vector3(sx * 0.13, -0.17, q * 0.26), Vector3.ONE * 0.026, Color(1.5, 1.5, 1.5), 0, 5)
	return g

func gear_geo(r: float, sd: int) -> Geo: var g := Geo.new(sd); Camp.gear(g, Transform3D(Basis(Vector3.UP, PI / 2), Vector3.ZERO), r, "bronze"); g.lathe("bronze", Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(-r * 0.09, 0, 0)), V([[r * 0.78, 0], [r * 0.98, 0], [r * 0.98, r * 0.18], [r * 0.78, r * 0.18], [r * 0.78, 0]]), 34); return g

func setup(m: Node3D, mt: Dictionary, route: Callable) -> void:
	main = m; path = route; mats = mt.duplicate(); for k in ["plate", "iron", "bronze", "copper"]: var w: ShaderMaterial = mt[k].duplicate(); w.set_shader_parameter("snow", 0.1); w.set_shader_parameter("still", 0.0); mats[k] = w
	mats.plate.set_shader_parameter("scan_scale", Vector2(0.8, 0.8)); mats.plate.set_shader_parameter("metal", 0.55); mats.plate.set_shader_parameter("tint", Color(0.17, 0.17, 0.18)); mats.iron.set_shader_parameter("metal", 0.55); mats.iron.set_shader_parameter("tint", Color(0.19, 0.185, 0.185)); mats.bronze.set_shader_parameter("metal", 0.75); mats.iron.set_shader_parameter("scan_scale", Vector2(1.3, 1.3)); scale = Vector3.ONE * S; add_child(body); var Z := Basis(Vector3.RIGHT, PI / 2); var g := Geo.new(160); var C := Vector3(0, 2.5, 0)
	# boiler barrel, belly pan and rounded ends
	g.lathe("plate", Transform3D(Z, C + Vector3(0, 0, -1.12)), V([[0, -0.12], [0.35, -0.1], [0.6, 0.0], [0.7, 0.14], [0.72, 0.3], [0.72, 2.1], [0.7, 2.16]]), 48); for z in [-0.82, -0.2, 0.42, 0.94]: g.lathe("iron", Transform3D(Z, C + Vector3(0, 0, z)), V([[0.715, 0], [0.75, 0.01], [0.75, 0.08], [0.715, 0.09]]), 48)
	for z in [-0.72, -0.1, 0.52]: for i in 26: var a := i * TAU / 26; g.ball("iron", C + Vector3(sin(a) * 0.725, cos(a) * 0.725, z), Vector3.ONE * 0.02, Color(1.5, 1.5, 1.5), 0, 5)
	g.box("plate", Transform3D(Basis(), Vector3(0, 1.98, 0.0)), Vector3(1.3, 0.44, 2.1)); g.box("iron", Transform3D(Basis(), Vector3(0, 1.74, 0.0)), Vector3(1.05, 0.14, 1.9)); Tower.bend(g, "copper", [Vector3(0.3, 1.8, 0.6), Vector3(0.3, 1.6, 0.6), Vector3(0.3, 1.6, -0.5), Vector3(0.3, 1.8, -0.5)], 0.045, false)
	# face: bolted plate, two dials, arm sockets, a small port and a copper gauge line
	g.lathe("plate", Transform3D(Z, C + Vector3(0, 0, 1.02)), V([[0.74, 0], [0.76, 0.05], [0.72, 0.1], [0.0, 0.12]]), 48); g.box("plate", Transform3D(Basis(), Vector3(0, 2.05, 1.06)), Vector3(1.36, 0.6, 0.14)); for i in 22: var a := -2.0 + i * 4.0 / 21; g.ball("iron", C + Vector3(sin(a) * 0.66, cos(a) * 0.66, 1.14), Vector3.ONE * 0.024, Color(1.5, 1.5, 1.5), 0, 5)
	for s: float in [-0.155, 0.155]: Tower.dial(g, Transform3D(Basis.from_scale(Vector3.ONE * 0.4), C + Vector3(s, 0.38, 1.14)), 0.29)
	for s: float in [-0.37, 0.37]: g.lathe("bronze", Transform3D(Z, Vector3(s, 2.33, 1.1)), V([[0.3, 0], [0.3, 0.06], [0.24, 0.09], [0.22, 0.06], [0.17, 0.07], [0.15, 0.12], [0, 0.13]]), 30); for i in 16: var a := i * TAU / 16; g.box("iron", Transform3D(Basis(Vector3.BACK, -a), Vector3(s + sin(a) * 0.26, 2.33 + cos(a) * 0.26, 1.19)), Vector3(0.035, 0.05, 0.03))
	g.lathe("bronze", Transform3D(Z, Vector3(0, 2.0, 1.12)), V([[0.1, 0], [0.1, 0.05], [0.05, 0.07], [0, 0.07]]), 18); Tower.bend(g, "copper", [Vector3(0.0, 2.08, 1.16), Vector3(0.0, 2.62, 1.18), Vector3(0.66, 2.62, 1.12), Vector3(0.8, 2.62, 0.7)], 0.028, false)
	# hip housings carry the leg axles
	for z in [ZF, ZR + 0.02]: g.pipe("iron", Vector3(-HIPX + 0.1, HIPY, z), Vector3(HIPX - 0.1, HIPY, z), 0.2, Color.WHITE, -1, 20); for s: float in [-1.0, 1.0]: g.lathe("iron", Transform3D(Basis(Vector3.BACK, -s * PI / 2), Vector3(s * 0.6, HIPY, z)), V([[0.32, 0], [0.32, 0.2], [0.26, 0.24], [0.26, 0.42]]), 26); g.lathe("bronze", Transform3D(Basis(Vector3.BACK, -s * PI / 2), Vector3(s * 0.82, HIPY, z)), V([[0.29, 0], [0.29, 0.06], [0.24, 0.07]]), 26)
	# upright steam drum and funnel, offset to the left
	var D := Vector3(0.52, 2.28, -0.5); g.lathe("plate", Transform3D(Basis(), D), V([[0.3, 0], [0.33, 0.03], [0.33, 0.82], [0.35, 0.84], [0.35, 0.9], [0.3, 0.97], [0.17, 1.03], [0.13, 1.06], [0.12, 1.34], [0.155, 1.37], [0.155, 1.45], [0.11, 1.45], [0.09, 1.1]]), 32); for y in [0.1, 0.45, 0.78]: g.lathe("iron", Transform3D(Basis(), D), V([[0.33, y], [0.348, y + 0.01], [0.348, y + 0.045], [0.33, y + 0.055]]), 32)
	# pipework over the back
	for r in [[Vector3(0.1, 3.18, 0.15), Vector3(0.1, 3.4, 0.15), Vector3(0.5, 3.4, -0.2), Vector3(0.52, 3.4, -0.45), Vector3(0.52, 3.2, -0.45)], [Vector3(0.2, 3.1, -0.02), Vector3(0.2, 3.52, -0.02)], [Vector3(0.86, 2.62, 1.0), Vector3(0.9, 2.62, 0.45), Vector3(0.88, 2.76, 0.3), Vector3(0.8, 2.82, -0.05), Vector3(0.76, 3.05, -0.08), Vector3(0.5, 3.2, -0.08)], [Vector3(0.8, 2.42, 0.95), Vector3(0.92, 2.42, 0.5)], [Vector3(0.9, 2.76, -0.62), Vector3(0.94, 2.3, -0.62), Vector3(0.9, 2.1, -0.75)], [Vector3(-0.8, 2.6, 0.9), Vector3(-0.84, 2.6, -0.1), Vector3(-0.84, 2.95, -0.1), Vector3(-0.5, 3.1, -0.1)]]: Tower.bend(g, "copper", r, 0.034, false); for p: Vector3 in r: g.ball("copper", p, Vector3.ONE * 0.044, Color.WHITE, 0, 8)
	g.lathe("bronze", Transform3D(Basis(), Vector3(-0.42, 2.9, -0.45)), V([[0.15, 0], [0.16, 0.05], [0.16, 0.42], [0.11, 0.5], [0.04, 0.54]]), 20); g.pipe("bronze", Vector3(0.02, 3.2, -0.18), Vector3(0.02, 3.42, -0.18), 0.04); g.ball("bronze", Vector3(0.02, 3.44, -0.18), Vector3.ONE * 0.05)
	# upper dial on a stalk, lantern on a bracket
	g.pipe("bronze", Vector3(-0.32, 3.1, 0.82), Vector3(-0.32, 3.36, 0.82), 0.022); Tower.dial(g, Transform3D(Basis.from_scale(Vector3.ONE * 0.4), Vector3(-0.32, 3.46, 0.84)), 0.24); g.beam("iron", Vector3(-0.6, 2.62, 1.05), Vector3(-0.84, 2.62, 1.2), 0.04, 0.04); Models.lamps.clear(); Models.plain = true; Models.lantern(g, Vector3(-0.84, 2.68, 1.2)); Models.plain = false
	# governor pillar
	g.lathe("bronze", Transform3D(Basis(), Vector3(0, 3.2, 0.52)), V([[0.15, 0], [0.15, 0.05], [0.09, 0.08], [0.06, 0.16], [0.09, 0.2], [0.05, 0.26], [0.04, 0.34]]), 20)
	# coal bunker on the tail: flared hopper, angle-iron rims, heaped with coal
	var K := Vector3(0, 0, -1.62); for q in [[Vector3(-0.45, 2.75, 0.29), Vector3(0.45, 2.75, 0.29)], [Vector3(0.45, 2.75, 0.29), Vector3(0.45, 2.75, -0.29)], [Vector3(0.45, 2.75, -0.29), Vector3(-0.45, 2.75, -0.29)], [Vector3(-0.45, 2.75, -0.29), Vector3(-0.45, 2.75, 0.29)]]:
		var a: Vector3 = q[0] + K; var b: Vector3 = q[1] + K; var lo := func(p: Vector3, y: float, k: float) -> Vector3: return Vector3(p.x * k, y, K.z + (p.z - K.z) * k + (0.22 if y < 2.2 else 0.0))
		g.quad("plate", lo.call(a, 2.22, 0.98), lo.call(b, 2.22, 0.98), b, a); g.quad("plate", lo.call(a, 1.86, 0.5), lo.call(b, 1.86, 0.5), lo.call(b, 2.22, 0.98), lo.call(a, 2.22, 0.98)); g.beam("iron", a, b, 0.07, 0.06); g.beam("iron", lo.call(a, 2.22, 1.0), lo.call(b, 2.22, 1.0), 0.05, 0.05); g.beam("iron", a, lo.call(a, 2.22, 1.0), 0.055, 0.055)
	for i in 80: Camp.lump(g, K + Vector3(g.rng.randf_range(-0.38, 0.38), 2.7 + 0.13 * g.rng.randf() + 0.06 * (1 - absf(g.rng.randf_range(-1, 1))), g.rng.randf_range(-0.22, 0.22)), g.rng.randf_range(0.045, 0.1))
	g.box("iron", Transform3D(Basis(), Vector3(0, 2.35, -1.28)), Vector3(0.7, 0.3, 0.3))
	_mi(g, body)
	# moving parts: governor head, three meshing gears a side
	spin.position = Vector3(0, 3.42, 0.52); body.add_child(spin); _mi(Tower.governor(0.17), spin)
	for s: float in [-1.0, 1.0]: for q in [[2.44, 0.37, 0.24, 1.0], [2.5, -0.12, 0.23, -1.05], [2.06, -0.07, 0.27, 0.9]]: var n := _mi(gear_geo(q[2], 170), body); n.position = Vector3(s * 0.84, q[0], q[1]); gears.append([n, q[3]]); var ax := Geo.new(171); ax.pipe("iron", Vector3(s * 0.5, q[0], q[1]), Vector3(s * 0.93, q[0], q[1]), 0.05); _mi(ax, body)
	# claw arms
	for s: float in [-1.0, 1.0]:
		var sh := Node3D.new(); sh.position = Vector3(s * 0.37, 2.33, 1.2); body.add_child(sh); var u := Geo.new(180); u.ball("iron", Vector3.ZERO, Vector3.ONE * 0.15, Color.WHITE, 0, 18); u.beam("plate", Vector3.ZERO, Vector3(0, -0.72, 0), 0.17, 0.2); u.box("iron", Transform3D(Basis(), Vector3(0, -0.38, 0)), Vector3(0.24, 0.36, 0.24)); u.pipe("copper", Vector3(0, -0.12, 0.16), Vector3(0, -0.42, 0.16), 0.045); u.pipe("steel", Vector3(0, -0.4, 0.16), Vector3(0, -0.68, 0.14), 0.024); hub(u, Vector3(0, -0.76, 0), 0.15, 0.13); _mi(u, sh)
		var el := Node3D.new(); el.position = Vector3(0, -0.76, 0); sh.add_child(el); var f := Geo.new(181); f.box("plate", Transform3D(Basis(), Vector3(0, -0.36, 0)), Vector3(0.2, 0.5, 0.23)); for q: float in [-1.0, 1.0]: f.beam("iron", Vector3(q * 0.11, -0.12, 0.08), Vector3(q * 0.11, -0.6, -0.08), 0.03, 0.05); f.ball("iron", Vector3(q * 0.11, -0.2, 0), Vector3.ONE * 0.025, Color(1.5, 1.5, 1.5), 0, 5)
		f.pipe("copper", Vector3(0, -0.12, -0.15), Vector3(0, -0.5, -0.14), 0.032); hub(f, Vector3(0, -0.68, 0), 0.11, 0.11); f.lathe("bronze", Transform3D(Basis(), Vector3(0, -0.86, 0)), V([[0.09, 0], [0.12, 0.03], [0.12, 0.1], [0.08, 0.14]]), 18); _mi(f, el)
		var wr := Node3D.new(); wr.position = Vector3(0, -0.84, 0); el.add_child(wr); var jaw := []
		for q: float in [-1.0, 1.0]:
			var j := Node3D.new(); j.position = Vector3(q * 0.06, 0, 0); wr.add_child(j); var c := Geo.new(182); var prev := Vector3(q * 0.02, 0, 0)
			for k in range(1, 9):
				var a := k / 8.0 * 2.35; var p := Vector3(q * (0.02 + sin(a) * 0.19), -0.24 + cos(a) * 0.24, 0); c.beam("plate", prev, p, 0.13 - k * 0.007, 0.105 - k * 0.006); if k > 2: c.box("iron", Transform3D(Basis(Vector3.BACK, a), p - Vector3(q * sin(a) * 0.05, cos(a) * 0.05, 0)), Vector3(0.03, 0.05, 0.08))
				prev = p
			c.pipe("bronze", Vector3(q * 0.02, 0, -0.09), Vector3(q * 0.02, 0, 0.09), 0.055, Color.WHITE, -1, 14); _mi(c, j); jaw.append([j, q])
		arms.append([sh, el, wr, jaw, s])
	# legs: front pair fold back at the knee; rear pair have a knee and a hock
	for i in 4:
		var s := 1.0 if i % 2 else -1.0; var fr := i < 2; var L := { side = s, front = fr, z = ZF if fr else ZR, rest = 1.27 if fr else -1.43, foot = Vector3.ZERO, from = Vector3.ZERO, to = Vector3.ZERO, k = 1.0, parts = [] }
		if fr: L.parts = [_mi(limb(1.02, 0.3, 0.25, 0.2, 190), self), _mi(limb(1.04, 0.25, 0.19, 0.12, 191), self)]
		else: L.parts = [_mi(limb(0.96, 0.3, 0.25, 0.21, 192), self), _mi(limb(0.93, 0.24, 0.19, 0.17, 193), self), _mi(limb(0.88, 0.22, 0.16, 0.12, 194), self)]
		L.pad = _mi(foot(195), self); legs.append(L)
	var beam := SpotLight3D.new(); beam.position = Vector3(-0.84, 2.8, 1.35); beam.rotation = Vector3(-0.2, PI, 0); beam.spot_range = 17; beam.spot_angle = 36; beam.light_color = Color(1, 0.64, 0.32); beam.light_energy = 4; beam.light_volumetric_fog_energy = 1.4; body.add_child(beam)
	settle()

func settle() -> void: # stand at the start of a new path
	body.position = local(path.call(run)); body.rotation.y = heading(run); for L in legs: L.foot = home(L); L.from = L.foot; L.to = L.foot; L.k = 1.0

func local(p: Vector3) -> Vector3: return p / S
func heading(d: float) -> float: var q: Vector3 = path.call(d + 0.6) - path.call(d - 0.6); return atan2(q.x, q.z)
func home(L: Dictionary, ahead := 0.0) -> Vector3: var p: Vector3 = path.call(run + ahead) + Basis(Vector3.UP, heading(run + ahead)) * Vector3(L.side * HIPX, 0, L.rest) * S; p.y = main.floor_at(p) - 0.05; return local(p)

func blocked() -> bool: # stops for anyone crossing in front
	var a: Vector3 = path.call(run + 3.4); for f: Dictionary in main.folk: if (f.act == 0 or f.act == 3) and Vector2(f.pos.x - a.x, f.pos.z - a.z).length_squared() < 7.5: return true
	return false

func _bone(n: Node3D, a: Vector3, b: Vector3) -> void: var y := (a - b).normalized(); var x := body.basis.x; var z := x.cross(y).normalized(); x = y.cross(z); n.transform = Transform3D(Basis(x, y, z), a)
func _knee(a: Vector3, b: Vector3, l1: float, l2: float, way: Vector3) -> Vector3: var d := b - a; var n := clampf(d.length(), 0.2, l1 + l2 - 0.005); var u := d.normalized(); var c := clampf((l1 * l1 + n * n - l2 * l2) / (2 * l1 * n), -1, 1); return a + u * l1 * c + (way - u * way.dot(u)).normalized() * l1 * sqrt(1 - c * c)

func _process(dt: float) -> void:
	if legs.is_empty(): return
	go = move_toward(go, 0.0 if blocked() else 1.0, dt * 1.4); t += dt; var walk := smoothstep(-0.45, -0.1, sin(t * 0.17)) * go; var v: float = speed * walk * (1.0 - 0.35 * main.storm); run += v * dt; var busy := 0
	for L in legs: if L.k < 1.0: busy += 1
	if busy == 0:
		var L: Dictionary = legs[[2, 0, 3, 1][gait]]; if home(L).distance_to(L.foot) > (0.3 if walk > 0.5 else 0.06): L.from = L.foot; L.to = home(L, 0.75 * walk); L.k = 0.0
		if home(L).distance_to(L.foot) > 0.06 or walk > 0.5: gait = (gait + 1) % 4 if L.k == 0.0 else gait
		else: gait = (gait + 1) % 4
	for L in legs:
		if L.k >= 1.0: continue
		L.k = minf(1.0, L.k + dt * maxf(2.6, 3.1 * v)); var e: float = L.k * L.k * (3 - 2 * L.k); L.foot = L.from.lerp(L.to, e) + Vector3(0, 0.36 * sin(PI * pow(L.k, 0.85)), 0)
		if L.k >= 1.0: sink = 0.05; L.foot = L.to; stepped.emit(L.foot * S); main.trails.stamp(L.foot * S, Vector2(0.62, 1.0), body.rotation.y, 0.85)
	sink = move_toward(sink, 0.0, dt * 0.16); var p: Vector3 = path.call(run); p.y = main.floor_at(p) - 0.05; var y: float = (legs[0].foot.y + legs[1].foot.y + legs[2].foot.y + legs[3].foot.y) * 0.25; var q := local(p); q.y = lerpf(q.y, y, 0.35) - sink; body.position = body.position.lerp(q, minf(1, dt * 8))
	var fr: float = (legs[0].foot.y + legs[1].foot.y - legs[2].foot.y - legs[3].foot.y) * 0.5; var ro: float = (legs[1].foot.y + legs[3].foot.y - legs[0].foot.y - legs[2].foot.y) * 0.5; body.rotation = Vector3(-fr * 0.13 + 0.008 * sin(t * 2.2), lerp_angle(body.rotation.y, heading(run), dt * 3.5), ro * 0.12 + 0.01 * sin(t * 1.7) + 0.0015 * sin(t * 31.0))
	var B := body.basis
	for L in legs:
		var hip := body.transform * Vector3(L.side * HIPX, HIPY, L.z); var an: Vector3 = L.foot + Vector3(0, 0.3, 0); var swing: float = sin(PI * L.k) if L.k < 1.0 else 0.0
		if L.front: var kn := _knee(hip, an, 1.02, 1.04, -B.z); _bone(L.parts[0], hip, kn); _bone(L.parts[1], kn, an)
		else: var hk: Vector3 = an + (B.y * 0.82 - B.z * (0.33 + 0.18 * swing)).normalized() * 0.88; var kn := _knee(hip, hk, 0.96, 0.93, B.z); _bone(L.parts[0], hip, kn); _bone(L.parts[1], kn, hk); _bone(L.parts[2], hk, an)
		L.pad.transform = Transform3D(Basis(Vector3.UP, body.rotation.y) * Basis(Vector3.RIGHT, swing * 0.45), an)
	spin.rotation.y += dt * (3.0 + 6.0 * walk); for g in gears: g[0].rotation.x += dt * g[1] * (0.7 + 1.9 * walk)
	var idle := 1.0 - walk
	for a in arms: var s: float = a[4]; var w := sin(t * 0.8 + (0.0 if s > 0 else 1.9)); a[0].rotation = Vector3(-0.78 - 0.4 * idle * (0.5 + 0.5 * w), 0, s * (0.5 - 0.16 * idle * w)); a[1].rotation = Vector3(-0.42 - 0.45 * idle * (0.5 + 0.5 * sin(t * 0.8 + 1.0)), 0, -s * 0.62); a[2].rotation.y = 0.35 * s + 0.7 * idle * sin(t * 0.55 + s); for j in a[3]: j[0].rotation.z = j[1] * (0.06 + 0.3 * idle * (0.5 + 0.5 * sin(t * 1.6 + s)))
