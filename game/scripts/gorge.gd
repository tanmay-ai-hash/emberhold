class_name Gorge
extends RefCounted
## A natural ravine that bends through the ice, open at both ends. Two cliff walls are swept along hand-drawn lines and broken up with noise.
const WEST := [Vector2(95, 190), Vector2(30, 162), Vector2(-4, 122), Vector2(-5, 74), Vector2(-15, 57), Vector2(-31, 46), Vector2(-39, 27), Vector2(-35, 8), Vector2(-43, -10), Vector2(-38, -28), Vector2(-26, -42), Vector2(-10, -54), Vector2(0, -74), Vector2(20, -112), Vector2(62, -140), Vector2(130, -150)]
const EAST := [Vector2(130, 140), Vector2(70, 128), Vector2(32, 104), Vector2(25, 70), Vector2(38, 56), Vector2(54, 42), Vector2(62, 24), Vector2(57, 6), Vector2(63, -14), Vector2(54, -34), Vector2(41, -46), Vector2(35, -60), Vector2(45, -78), Vector2(70, -100), Vector2(130, -108)]
const ROWS := 64

static func line(P: Array) -> PackedVector3Array:
	var c := Curve3D.new()
	for k in P.size(): var t: Vector2 = (P[mini(k + 1, P.size() - 1)] - P[maxi(k - 1, 0)]) * 0.17; c.add_point(Vector3(P[k].x, 0, P[k].y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	var o := PackedVector3Array(); var n := int(c.get_baked_length() / 0.46)
	for i in n + 1: o.append(c.sample_baked(c.get_baked_length() * i / n))
	return o

static func wall(P: Array, east: bool, sd: int) -> ArrayMesh:
	var big := FastNoiseLite.new(); big.seed = sd; big.frequency = 0.03; big.fractal_octaves = 4
	var rough := FastNoiseLite.new(); rough.seed = sd + 1; rough.frequency = 0.11; rough.fractal_type = FastNoiseLite.FRACTAL_RIDGED; rough.fractal_octaves = 4
	var crack := FastNoiseLite.new(); crack.seed = sd + 2; crack.noise_type = FastNoiseLite.TYPE_CELLULAR; crack.frequency = 0.13; crack.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var L := line(P); var n := L.size(); var V := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array(); var out := PackedVector3Array()
	for i in n: # smoothed outward direction, so tight bends do not fold
		var t := (L[mini(i + 12, n - 1)] - L[maxi(i - 12, 0)]).normalized(); out.append(Vector3.UP.cross(t) * (-1.0 if east else 1.0))
	for i in n:
		var s := i * 0.46; var B := L[i]; var N := out[i]; var H := 27.0 + 9.0 * big.get_noise_2d(s * 0.9, 50) + 4.0 * big.get_noise_2d(s * 3.5, 90); H *= lerpf(0.8, 1.0, smoothstep(118.0, 60.0, absf(B.z)))
		var tal := 0.75 + 0.9 * big.get_noise_2d(s * 2.2, 10); var run := big.get_noise_2d(s * 1.5, 200); var ice := smoothstep(0.1, 0.17, run)
		for j in ROWS + 1:
			var off := 0.0; var y := 0.0; var w := 0.0
			if j <= 8: # scree and drifted snow banked against the foot
				var f := j / 8.0; off = -4.5 + 8.5 * f; y = -0.7 + (6.0 * tal + 1.2) * pow(f, 1.7) + 0.5 * big.get_noise_3d(B.x * 3, 0, B.z * 3 + f * 12) * f
			elif j <= 54: # rock face: buttresses, ledges and fractures; frozen falls hang in front
				var f := (j - 8) / 46.0; w = 1.0; y = lerpf(6.0 * tal + 0.5, H, f); var q := B + Vector3(0, y, 0); var but := big.get_noise_3d(q.x * 1.6, y * 0.35, q.z * 1.6) * 7.5; var rid := rough.get_noise_3d(q.x, y * 0.7, q.z) * 1.7; var cr := crack.get_noise_3d(q.x, y * 0.45, q.z) * 2.4
				var led := f * 3.6 + big.get_noise_2d(s * 1.2, 300) * 1.6; var shelf := (floorf(led) + smoothstep(0.7, 1.0, led - floorf(led))) * 1.15; off = 4.0 + f * 1.4 + shelf + (but - rid - cr) * smoothstep(0.0, 0.12, f)
				var flute := absf(sin(s * 1.15 + 2.0 * big.get_noise_2d(s * 4.0, y * 0.4))) * 1.1 + absf(sin(s * 2.9 + 1.0)) * 0.45; off = lerpf(off, 3.2 + f * 2.8 + but * 0.35 - flute * (1.25 - 0.55 * f), ice)
			else: # snow cornice, then the open ice sheet above
				var f := (j - 54) / 10.0; var d: float = [0.5, 1.6, 4.0, 8.0, 15.0, 28.0, 48.0, 78.0, 115.0, 160.0][j - 55]; var fl := 0.0
				off = 9.5 + d + big.get_noise_3d(B.x * 1.6, H * 0.35, B.z * 1.6) * 7.5 * (1 - f) - (1.6 if j == 55 else 0.0); fl = big.get_noise_2d((B.x + N.x * off) * 1.1, (B.z + N.z * off) * 1.1); y = H + [0.45, 1.0, 1.35, 1.5, 1.6, 1.7, 1.9, 2.1, 2.3, 2.0][j - 55] + fl * minf(d * 0.18, 6.0)
			V.append(B + N * off + Vector3(0, y, 0)); C.append(Color(ice * w, w, 0)); U.append(Vector2(s, y))
	for i in n - 1:
		for j in ROWS: var a := i * (ROWS + 1) + j; var b := a + ROWS + 1; I.append_array([a, a + 1, b, b, a + 1, b + 1] if not east else [a, b, a + 1, b, b + 1, a + 1])
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in V.size(): st.set_color(C[i]); st.set_uv(U[i]); st.add_vertex(V[i])
	for i in I: st.add_index(i)
	st.generate_normals(); return st.commit()

static func rock(sd: int, cuts := 13, seg := 12, chip := 0.0) -> ArrayMesh: # a ball sliced by random planes with worn edges; chip adds fracture ripples and bedding
	var r := RandomNumberGenerator.new(); r.seed = sd; var K := []; var n := FastNoiseLite.new(); n.seed = sd; n.frequency = 1.6; n.fractal_octaves = 3; var c2 := FastNoiseLite.new(); c2.seed = sd + 9; c2.noise_type = FastNoiseLite.TYPE_CELLULAR; c2.frequency = 1.9; c2.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	for i in cuts: K.append([Vector3(r.randfn(), r.randfn() * 0.8, r.randfn()).normalized(), r.randf_range(0.56, 0.86)])
	var sc := Vector3(r.randf_range(0.85, 1.25), r.randf_range(0.7, 0.95), r.randf_range(0.8, 1.1)); var bed := Vector3(r.randfn() * 0.3, 1, r.randfn() * 0.3).normalized(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var P := []
	for i in seg + 1:
		for k in seg * 2 + 1:
			var a := PI * i / seg; var b := TAU * (k % (seg * 2)) / (seg * 2); var u := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b)); var p := u
			for q in 2: for c: Array in K: var o: float = p.dot(c[0]) - c[1]; p -= c[0] * (0.5 * (o + sqrt(o * o + 0.0016 * (1.0 if chip > 0 else 0.0))) if chip > 0 else maxf(0.0, o))
			if chip > 0.0: var y := p.dot(bed) * 7.0; p -= u * chip * (0.5 * absf(n.get_noise_3dv(p * 2.0)) + 0.45 * smoothstep(0.12, 0.0, absf(y - roundf(y))) * smoothstep(-0.1, 0.3, n.get_noise_3dv(p + bed)) + 0.55 * maxf(0.0, 0.25 - c2.get_noise_3dv(p) - 0.9))
			st.set_uv(Vector2(b, a)); st.add_vertex(p * sc)
	for i in seg: for k in seg * 2: var a := i * (seg * 2 + 1) + k; var b := a + seg * 2 + 1; for w: int in [a, b, a + 1, b, b + 1, a + 1]: st.add_index(w)
	st.generate_normals(); return st.commit()
