class_name Geo
extends RefCounted
## Builds meshes from parts. Every part goes into one surface per material, so a whole building is a few draw calls.

var tools := {}
var tone := Color.WHITE ## multiplies every colour, so each building weathers differently
var accent := Color(0.55, 0.75, 0.75) ## painted doors and shutters
var rng := RandomNumberGenerator.new()

func _init(s := 1) -> void:
	rng.seed = s
	if s >= 40 and s < 60: # houses
		accent = [Color(0.45, 0.8, 0.8), Color(1.25, 0.8, 0.32), Color(1.05, 0.34, 0.26), Color(0.62, 0.8, 0.5), Color(0.55, 0.62, 0.95)][s % 5]
		tone = [Color(1, 1, 1), Color(0.8, 0.84, 0.9), Color(1.12, 0.98, 0.86), Color(0.86, 0.8, 0.76)][(s * 3) % 4]

func st(kind: String) -> SurfaceTool:
	if not tools.has(kind):
		var t := SurfaceTool.new()
		t.begin(Mesh.PRIMITIVE_TRIANGLES)
		tools[kind] = t
	return tools[kind]

func vary(c: Color, k := 0.12) -> Color:
	var f := 1.0 + rng.randf_range(-k, k)
	return Color(c.r * f, c.g * f, c.b * f, c.a)

func _v(t: SurfaceTool, p: Vector3, n: Vector3, uv: Vector2, c: Color, part: float) -> void:
	t.set_normal(n); t.set_uv(uv); t.set_uv2(Vector2(part, 0)); t.set_color(Color(c.r * tone.r, c.g * tone.g, c.b * tone.b, c.a)); t.add_vertex(p)

## Corners run counter-clockwise when seen from outside.
func quad(kind: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col := Color.WHITE, part := 0.0, uv0 := Vector2.ZERO) -> void:
	var t := st(kind)
	var n := (b - a).cross(d - a)
	if n.length_squared() < 1e-12: n = (c - b).cross(d - b)
	n = n.normalized()
	var w := a.distance_to(b); var h := a.distance_to(d)
	var ua := uv0; var ub := uv0 + Vector2(w, 0); var uc := uv0 + Vector2(w, h); var ud := uv0 + Vector2(0, h)
	for q in [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]: _v(t, q[0], n, q[1], col, part)

func tri(kind: String, a: Vector3, b: Vector3, c: Vector3, col := Color.WHITE) -> void:
	var t := st(kind); var n := (b - a).cross(c - a).normalized(); var ux := (b - a).normalized(); var uy := n.cross(ux)
	for p: Vector3 in [a, c, b]: _v(t, p, n, Vector2((p - a).dot(ux), (p - a).dot(uy)), col, 0)

const PLAIN := ["glow", "ice", "snowflat", "snow", "gauge", "teal", "rail"]
const GRAIN := ["timber", "timberv", "plankphoto", "bark", "board"]
func box(kind: String, x: Transform3D, s: Vector3, col := Color.WHITE, part := 0.0) -> void: # worn edges: six faces, twelve rounded edges, eight corners
	var h := s * 0.5; var o := Vector2(rng.randf() * 9.0, rng.randf() * 9.0); var m := minf(s.x, minf(s.y, s.z)); var b := clampf(m * 0.14, 0.0, 0.035)
	if m < 0.035 or kind in PLAIN:
		var p: Array[Vector3] = []
		for i in 8: p.append(x * Vector3(h.x if i & 1 else -h.x, h.y if i & 2 else -h.y, h.z if i & 4 else -h.z))
		for f in [[4, 5, 7, 6], [1, 0, 2, 3], [5, 1, 3, 7], [0, 4, 6, 2], [6, 7, 3, 2], [0, 1, 5, 4]]: quad(kind, p[f[0]], p[f[1]], p[f[2]], p[f[3]], col, part, o)
		return
	var t := st(kind); var nb := x.basis.orthonormalized(); var i3 := h - Vector3(b, b, b); var grain := kind in GRAIN
	var P := func(ax: int, i: int) -> Vector3: # corner i, pushed out along one axis only
		var v := Vector3(i3.x if i & 1 else -i3.x, i3.y if i & 2 else -i3.y, i3.z if i & 4 else -i3.z); v[ax] = h[ax] if i & (1 << ax) else -h[ax]; return x * v
	var N := func(ax: int, i: int) -> Vector3: var v := Vector3.ZERO; v[ax] = 1.0 if i & (1 << ax) else -1.0; return nb * v
	var flip := x.basis.determinant() < 0
	var U := func(i: int, a1: int, a2: int) -> Vector2: var v := Vector2(h[a1] * (1.0 if i & (1 << a1) else -1.0), h[a2] * (1.0 if i & (1 << a2) else -1.0)); return o + (Vector2(v.y, v.x) if grain and s[a2] > s[a1] else v)
	for f in [[2, 4, 5, 7, 6, 0, 1], [2, 1, 0, 2, 3, 0, 1], [0, 5, 1, 3, 7, 2, 1], [0, 0, 4, 6, 2, 2, 1], [1, 6, 7, 3, 2, 0, 2], [1, 0, 1, 5, 4, 0, 2]]:
		var ax: int = f[0]; var n: Vector3 = N.call(ax, f[1])
		for k: int in ([1, 2, 3, 1, 3, 4] if flip else [1, 3, 2, 1, 4, 3]): _v(t, P.call(ax, f[k]), n, U.call(f[k], f[5], f[6]), col, part)
	var light := Color(col.r * 1.12, col.g * 1.12, col.b * 1.12, col.a)
	for ax in 3: # edges running along ax, between faces e and g
		var e := (ax + 1) % 3; var g := (ax + 2) % 3
		for q in 4:
			var c := ((q & 1) << e) | ((q >> 1) << g); var d := c | (1 << ax); var A: Vector3 = P.call(e, c); var B: Vector3 = P.call(e, d); var C: Vector3 = P.call(g, d); var D: Vector3 = P.call(g, c); var ne: Vector3 = N.call(e, c); var ng: Vector3 = N.call(g, c)
			var L := s[ax]; var W := [[A, ne, o], [B, ne, o + Vector2(L, 0)], [C, ng, o + Vector2(L, b * 1.5)], [D, ng, o + Vector2(0, b * 1.5)]]
			for k: int in ([0, 2, 1, 0, 3, 2] if (B - A).cross(D - A).dot(ne + ng) > 0 else [0, 1, 2, 0, 2, 3]): _v(t, W[k][0], W[k][1], W[k][2], light, part)
	for i in 8:
		var A: Vector3 = P.call(0, i); var B: Vector3 = P.call(1, i); var C: Vector3 = P.call(2, i); var V := [A, B, C]; var n0: Vector3 = N.call(0, i) + N.call(1, i) + N.call(2, i)
		for k: int in ([0, 2, 1] if (B - A).cross(C - A).dot(n0) > 0 else [0, 1, 2]): _v(t, V[k], N.call(k, i), o + Vector2(k * b, b), light, part)

func at(kind: String, pos: Vector3, s: Vector3, col := Color.WHITE, yaw := 0.0, part := 0.0) -> void:
	box(kind, Transform3D(Basis(Vector3.UP, yaw), pos), s, col, part)

## Square beam between two points. The long axis carries the grain.
func beam(kind: String, a: Vector3, b: Vector3, w: float, h: float, col := Color.WHITE) -> void:
	var x := (b - a).normalized(); var up := Vector3.UP if absf(x.y) < 0.95 else Vector3.FORWARD
	var z := x.cross(up).normalized(); var y := z.cross(x)
	box(kind, Transform3D(Basis(x, y, z), (a + b) * 0.5), Vector3(a.distance_to(b), h, w), col)

## Turn a profile of (radius, height) points about an axis.
func lathe(kind: String, x: Transform3D, prof: PackedVector2Array, seg := 24, col := Color.WHITE, part := 0.0, from := 0.0, sweep := TAU) -> void:
	var t := st(kind); var run := 0.0; var nb := x.basis.orthonormalized()
	for i in prof.size() - 1:
		var p := prof[i]; var q := prof[i + 1]; var d := q - p; var l := d.length()
		if l < 1e-5: continue
		var nn := Vector2(d.y, -d.x) / l
		var avg := maxf(p.x, q.x)
		for k in seg:
			var a0 := from + sweep * k / seg; var a1 := from + sweep * (k + 1) / seg
			var f := func(a: float, v: Vector2) -> Vector3: return x * Vector3(sin(a) * v.x, v.y, cos(a) * v.x)
			var g := func(a: float) -> Vector3: return nb * Vector3(sin(a) * nn.x, nn.y, cos(a) * nn.x)
			var A: Vector3 = f.call(a0, p); var B: Vector3 = f.call(a1, p); var C: Vector3 = f.call(a1, q); var E: Vector3 = f.call(a0, q)
			var n0: Vector3 = g.call(a0); var n1: Vector3 = g.call(a1)
			var ua := Vector2(a0 * avg, run); var ub := Vector2(a1 * avg, run); var uc := Vector2(a1 * avg, run + l); var ue := Vector2(a0 * avg, run + l)
			if q.x > 1e-4:
				_v(t, A, n0, ua, col, part); _v(t, C, n1, uc, col, part); _v(t, B, n1, ub, col, part) if p.x > 1e-4 else _v(t, B, n1, ub, col, part)
				_v(t, A, n0, ua, col, part); _v(t, E, n0, ue, col, part); _v(t, C, n1, uc, col, part)
			else:
				_v(t, A, n0, ua, col, part); _v(t, E, n0, ue, col, part); _v(t, B, n1, ub, col, part)
		run += l

## Skin a stack of oval rings [x, y, z, half-width, half-depth] with normals that run smoothly over the whole form.
func loft(kind: String, rings: Array, seg := 14, col := Color.WHITE, part := 0.0, from := 0.0, sweep := TAU, folds := 0.0) -> void:
	var t := st(kind); var P := []; var closed := sweep > TAU - 0.01; var nr := rings.size()
	for i in nr:
		var r: Array = rings[i]; var row := []
		for k in seg + 1:
			var a := from + sweep * k / seg; var f := 1.0 + folds * (float(i) / maxf(1, nr - 1)) * sin(a * 7.0 + 0.6 * sin(a * 3.0)); row.append(Vector3(r[0] + sin(a) * r[3] * f, r[1], r[2] + cos(a) * r[4] * f))
		P.append(row)
	var N := []
	for i in nr:
		var row := []
		for k in seg + 1:
			var kn := k + 1; var kp := k - 1
			if closed: kn = (k % seg) + 1; kp = (k - 1 + seg) % seg
			else: kn = mini(k + 1, seg); kp = maxi(k - 1, 0)
			var u: Vector3 = P[i][kn] - P[i][kp]; var v: Vector3 = P[mini(i + 1, nr - 1)][k] - P[maxi(i - 1, 0)][k]; var n := v.cross(u)
			var out: Vector3 = P[i][k] - Vector3(rings[i][0], rings[i][1], rings[i][2])
			if n.length_squared() < 1e-14: n = Vector3.UP if rings[i][1] >= rings[maxi(i - 1, 0)][1] and rings[i][1] >= rings[mini(i + 1, nr - 1)][1] else Vector3.DOWN
			elif n.dot(out) < 0: n = -n
			row.append(n.normalized())
		N.append(row)
	for i in nr - 1:
		for k in seg:
			var q := [[i, k], [i, k + 1], [i + 1, k + 1], [i + 1, k]]
			for tr in [[0, 1, 2], [0, 2, 3]]:
				var a: Vector3 = P[q[tr[0]][0]][q[tr[0]][1]]; var b: Vector3 = P[q[tr[1]][0]][q[tr[1]][1]]; var c: Vector3 = P[q[tr[2]][0]][q[tr[2]][1]]; var g := (b - a).cross(c - a)
				if g.length_squared() < 1e-16: continue
				var avg: Vector3 = N[q[tr[0]][0]][q[tr[0]][1]] + N[q[tr[1]][0]][q[tr[1]][1]] + N[q[tr[2]][0]][q[tr[2]][1]]
				var ord: Array = [tr[0], tr[2], tr[1]] if g.dot(avg) > 0 else tr
				for w: int in ord: var e: Array = q[w]; var p: Vector3 = P[e[0]][e[1]]; _v(t, p, N[e[0]][e[1]], Vector2(float(e[1]) / seg * sweep * rings[e[0]][3], p.y), col, part)

func pipe(kind: String, a: Vector3, b: Vector3, r: float, col := Color.WHITE, r2 := -1.0, seg := 12, part := 0.0) -> void:
	var y := (b - a).normalized(); var up := Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP; var z := up.cross(y).normalized()
	lathe(kind, Transform3D(Basis(y.cross(z), y, z), a), PackedVector2Array([Vector2(0, 0), Vector2(r, 0), Vector2(r if r2 < 0 else r2, a.distance_to(b)), Vector2(0, a.distance_to(b))]), seg, col, part)

func ball(kind: String, c: Vector3, r: Vector3, col := Color.WHITE, part := 0.0, seg := 12) -> void:
	var p := PackedVector2Array()
	for i in 9: p.append(Vector2(maxf(0.0, sin(PI * i / 8.0)), -cos(PI * i / 8.0)))
	lathe(kind, Transform3D(Basis.from_scale(r), c), p, seg, col, part)

## A thick, lumpy blanket of snow lying on the plane a-b-c-d (counter-clockwise from above).
func snow(a: Vector3, b: Vector3, c: Vector3, d: Vector3, thick := 0.3) -> void:
	var t := st("snow"); var nu := maxi(4, int(a.distance_to(b) / 0.45)); var nv := maxi(4, int(a.distance_to(d) / 0.45))
	var up := (b - a).cross(d - a).normalized(); var P := []; var s := rng.randf() * 50.0
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu; var v := float(j) / nv
			var e := minf(minf(u, 1 - u) * nu, minf(v, 1 - v) * nv); var k := sqrt(clampf(e / 1.6, 0, 1))
			var base := a.lerp(b, u).lerp(d.lerp(c, u), v)
			P.append(base + up * (thick * k * (0.8 + 0.35 * sin(u * 7.0 + s) * cos(v * 5.0 + s * 2.0)) - 0.02) + Vector3.DOWN * 0.1 * (1.0 - k))
	for j in nv:
		for i in nu:
			var q := [P[j * (nu + 1) + i], P[j * (nu + 1) + i + 1], P[(j + 1) * (nu + 1) + i + 1], P[(j + 1) * (nu + 1) + i]]
			t.set_smooth_group(0)
			for w: int in [0, 2, 1, 0, 3, 2]: t.set_uv(Vector2.ZERO); t.set_color(Color.WHITE); t.set_uv2(Vector2.ZERO); t.add_vertex(q[w])

func icicles(a: Vector3, b: Vector3, n: int) -> void:
	for i in n:
		var p := a.lerp(b, rng.randf()); var l := rng.randf_range(0.15, 0.7)
		lathe("ice", Transform3D(Basis(), p + Vector3.DOWN * l), PackedVector2Array([Vector2(0.004, 0), Vector2(0.045, l)]), 5)

func mesh(mats: Dictionary) -> ArrayMesh: # shared corners, and lighter versions of anything big for use at a distance
	var big := ImporterMesh.new(); var heavy := false
	for k: String in tools:
		var t: SurfaceTool = tools[k]; t.index()
		if k == "snow": t.generate_normals()
		var a := t.commit_to_arrays(); if a[Mesh.ARRAY_VERTEX] == null or a[Mesh.ARRAY_VERTEX].is_empty(): continue
		if a[Mesh.ARRAY_INDEX].size() > 6000: heavy = true
		big.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mats[k])
	if heavy: big.generate_lods(60.0, 25.0, [])
	return big.get_mesh()
