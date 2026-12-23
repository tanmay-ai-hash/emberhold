class_name Town
extends Node3D
## Shows the state of the game (S) in the 3D gorge: buildings, piles, planks, people, automatons and the furnace. It never changes S.
var m: Node3D; var S: Dictionary = {}; var views := {}; var piles := {}; var cache := {}; var ways := {}; var A := {}; var todo: Array = []; var walkers: Array = []; var pace := 1.0
var marks: MultiMesh; var ghost: MeshInstance3D; var ghost_type := ""; var reach: MeshInstance3D; var chosen := -1; var hover := -1; var heat := false; var placing := ""; var beat := 0.0; var forge := Vector3.ZERO; var rng := RandomNumberGenerator.new()
const GATE := Vector3(11, 0, 68)
const OUTDOORS := ["gather", "saw", "yard", "depot", "drill", "mine", "foundry", "steelw"]

func setup(main: Node3D) -> void:
	m = main; rng.seed = 5; m.add_child(self); marks = MultiMesh.new(); marks.transform_format = MultiMesh.TRANSFORM_3D; marks.use_custom_data = true; var q := PlaneMesh.new(); q.size = Vector2(8.6, 8.6); marks.mesh = q; marks.instance_count = m.plots.size() + 4
	var mi := MultiMeshInstance3D.new(); mi.multimesh = marks; mi.material_override = m._sm("mark"); mi.custom_aabb = AABB(Vector3(-70, -3, -90), Vector3(140, 10, 180)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	for i in marks.instance_count: marks.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for i in m.plots.size(): var p: Vector3 = m.plots[i].pos; marks.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, m.ground_base(p.x, p.z) + 0.62, p.z)))
	ghost = MeshInstance3D.new(); ghost.visible = false; ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var gm := StandardMaterial3D.new(); gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; gm.albedo_color = Color(0.6, 0.85, 1.0, 0.45); gm.emission_enabled = true; gm.emission = Color(0.25, 0.4, 0.5); ghost.material_override = gm; add_child(ghost)
	reach = MeshInstance3D.new(); reach.visible = false; reach.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var rm := StandardMaterial3D.new(); rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; rm.albedo_color = Color(1.0, 0.5, 0.18, 0.55); reach.material_override = rm; add_child(reach)

func plot(q: int) -> Dictionary: return m.plots[q - 1] if q > 0 and q <= m.plots.size() else {}
func spot(q: int) -> Vector3: return Sim.map.at[q]

func show_state(state: Dictionary) -> void: # a new game, a loaded one, or the small city behind the title
	for id in views.keys(): _drop(id)
	for id in piles: piles[id].queue_free()
	for w in walkers: w.queue_free()
	for q in ways: ways[q].queue_free()
	if ways.size(): ways.clear(); m.reset_boards()
	piles.clear(); walkers.clear(); A.clear(); todo.clear(); m.folk.clear(); S = state; chosen = -1; placing = ""; m.walker = null
	for n in S.nodes: _pile(n)
	sync(); for p in S.p: var f: Dictionary = A[p.i]; _arrive_now(f)

# ---------- buildings ----------
func model(type: String, v: int) -> Dictionary: # built once, then shared
	var k := type if type in ["tent", "medic"] and false else "%s%d" % [type, v]
	if not cache.has(k):
		var g: Geo = Builds.site(v) if type == "site" else Builds.make(type, v * 7); var L := Models.lamps.duplicate(); var mv := []; for q in Builds.moving(type): mv.append([q[0].mesh(m.mats), q[1], q[2], q[3]])
		Models.lamps.clear(); cache[k] = { mesh = g.mesh(m.mats), lamps = L, moving = mv }
	return cache[k]
func _view(b: Dictionary, look: String) -> void:
	_drop(b.id); var p := plot(b.q); if p.is_empty(): return
	var type: String = b.type if b.done else "site"; var ratio: float = b.prog / b.need; var M := model(type, (b.id % 2) if b.done else (0 if ratio < 0.3 else (1 if ratio < 0.7 else 2))); var n := Node3D.new(); var s: float = Builds.size(b.type) if b.done else 1.0
	n.position = p.pos + Vector3(sin(p.yaw), 0, cos(p.yaw)) * 0.4 + Vector3(0, m.ground_base(p.pos.x, p.pos.z) + 0.06, 0); n.rotation.y = p.yaw; add_child(n); var k := Node3D.new(); k.scale = Vector3.ONE * s; n.add_child(k); var mi := MeshInstance3D.new(); mi.mesh = M.mesh; k.add_child(mi); var v := { node = n, look = look, type = b.type, spin = [], lamp = null, smoke = null }
	for q in M.moving: var w := MeshInstance3D.new(); w.mesh = q[0]; w.position = q[1]; k.add_child(w); v.spin.append([w, q[2], q[3]])
	for i in M.lamps.size(): var l := MeshInstance3D.new(); l.mesh = m.prop_mesh("Lantern_01", 0.5, 1.6); l.position = M.lamps[i] - Vector3(0, 0.13, 0); l.scale = Vector3.ONE * 1.5 / s; k.add_child(l)
	if M.lamps.size(): m._light(k.global_transform * M.lamps[0], 9.0, 2.0, Color(1.0, 0.6, 0.27)); v.lamp = m.lamps[-1]
	if b.done and Builds.SMOKE.has(b.type): var c: Array = Builds.SMOKE[b.type]; v.smoke = m.smoke(n, c[0], 26, c[1], 4.2, 2.2, Color(0.78, 0.78, 0.82, 0.36), 0.0)
	views[b.id] = v
func _drop(id: int) -> void:
	if not views.has(id): return
	var v: Dictionary = views[id]; if v.lamp != null: m.lamps.erase(v.lamp); v.lamp.n.queue_free()
	if v.smoke != null: m.smokes.erase(v.smoke.process_material); m.smoke_mats.erase(v.smoke.draw_pass_1.material)
	v.node.queue_free(); views.erase(id)
func open_way(q: int) -> void: # planks to the door, laid before the first builder comes
	var p := plot(q); if p.is_empty() or ways.has(q): return
	var w: Dictionary = m.spurs[q - 1]; ways[q] = m._place(Camp.boardwalk(w.fine, 200 + q, m, w.half, 5), Vector3(0, -m.ground_base(0, 0), 0)); m.raise_boards(w); m.show_boards(); for id in m.spur_ids[q - 1]: m.net.set_point_disabled(id, false)

# ---------- resource piles ----------
func _pile(n: Dictionary) -> void:
	var c := Node3D.new(); var at := spot(n.q); c.position = Vector3(at.x, m.ground_base(at.x, at.z), at.z); add_child(c); piles[n.id] = c; var p := plot(n.q); if not p.is_empty(): c.rotation.y = p.yaw
	var mesh := func(g: Geo, x := Transform3D()) -> void: Models.lamps.clear(); var i := MeshInstance3D.new(); i.mesh = g.mesh(m.mats); i.transform = x; c.add_child(i)
	var thing := func(slug: String, x: Transform3D, mat: Material = null) -> void: var i := MeshInstance3D.new(); i.mesh = m.prop_mesh(slug) if mat == null else load("res://meshes/props/%s.res" % slug); i.material_override = mat; i.transform = x; c.add_child(i)
	var B := func(yw: float, s: float) -> Basis: return Basis(Vector3.UP, yw).scaled(Vector3.ONE * s)
	match n.kind:
		"coal":
			var big: bool = n.id == 1; var heaps: Array = Camp.HEAPS if big else [[Vector3(-0.6, 0, 0.2), 2.7, 1.9], [Vector3(1.9, 0, -0.9), 1.9, 1.2]]; mesh.call(Camp.coal_field(8 + n.id, heaps, big)); m._coal(c, heaps, 3 + n.id)
		"wood": mesh.call(Camp.timber_yard(9 + n.id), Transform3D(B.call(0.25, 1.0 if n.id == 7 else 0.72), Vector3.ZERO))
		"steel": mesh.call(Camp.steel_pile(10 + n.id), Transform3D(B.call(-0.4, 1.0 if n.id == 10 else 0.9), Vector3.ZERO))
		"seam":
			thing.call("namaqualand_cliff_01", Transform3D(B.call(PI + n.id * 0.4, 0.62), Vector3(0, -0.4, -0.6)), m.mats.coalrock); thing.call("namaqualand_boulder_04", Transform3D(B.call(n.id, 0.7), Vector3(2.4, -0.1, 1.6)), m.mats.coalrock); var g := Geo.new(n.id); for i in 60: Camp.lump(g, Vector3(g.rng.randfn(0, 1.6), 0.15, 1.9 + g.rng.randfn(0, 0.6)), g.rng.randf_range(0.08, 0.24))
			mesh.call(g)
		"grove":
			for q in [[-1.9, 0.3, 0.2, 1.2], [0.6, 0.5, 0.9, 1.35], [1.7, 0.2, -1.1, 1.1], [-0.6, 0.9, -1.4, 1.2]]: thing.call("dead_tree_trunk_02", Transform3D(B.call(q[2] * 1.7 + n.id, q[3]), Vector3(q[0], q[1], q[2])))
			thing.call("tree_stump_01", Transform3D(B.call(1.0, 0.8), Vector3(2.6, 0, 1.7))); var tr := MeshInstance3D.new(); tr.mesh = Dress.tree(350 + n.id).mesh(m.mats); tr.position = Vector3(-2.4, 0, -1.8); c.add_child(tr); thing.call("namaqualand_boulder_03", Transform3D(B.call(0.4, 1.3), Vector3(0.2, -0.9, -0.4)), m.icy_mat)
		"lode": thing.call("namaqualand_boulder_03", Transform3D(B.call(n.id * 1.3, 1.7), Vector3(-0.6, -0.4, -0.5)), m.mats.rustphoto); thing.call("namaqualand_boulder_04", Transform3D(B.call(n.id, 0.9), Vector3(2.0, -0.2, 1.2)), m.mats.rustphoto)

# ---------- keeping up with the game ----------
func sync() -> void:
	var live := {}; var built := {}; forge = Vector3.ZERO
	for b in S.b:
		live[b.id] = 1; built[b.q] = b; var r: float = b.prog / b.need; var look: String = b.type + ("" if b.done else ":%d" % (0 if r < 0.3 else (1 if r < 0.7 else 2))); if not views.has(b.id) or views[b.id].look != look: open_way(b.q); _view(b, look)
		if b.done and b.type in ["steelw", "foundry", "shop"]: forge = spot(b.q)
		var v: Dictionary = views[b.id]; if v.smoke != null: v.smoke.emitting = b.want > 0 or b.ox > 0 or Sim.D.B[b.type].has("cap") or (b.type == "post" and b.on and S.kiln.lit)
	for id in views.keys(): if not live.has(id): _drop(id)
	for n in S.nodes:
		var c: Node3D = piles[n.id]; c.visible = not built.has(n.q) and (n.max == 0 or n.amt > 0); if n.max > 0: var k := pow(maxf(0.02, n.amt / n.max), 0.4); c.scale = Vector3(lerpf(0.45, 1, k), k, lerpf(0.45, 1, k))
		if n.want > 0: open_way(n.q)
	var K: Dictionary = S.kiln; var power := Sim.furnace_power(S) + (1.2 if K.over else 0.0)
	for f in m.hearth.flames: f.visible = K.lit; f.scale = Vector3.ONE * (0.62 + 0.16 * power)
	for s in m.hearth.smokes: s.emitting = K.lit
	for l in m.hearth.lamps: l.e = l.full * ((0.45 + 0.2 * power) if K.lit else 0.02)
	m.mats.grate.set_shader_parameter("lamp", 1.0 + 0.3 * power if K.lit else 0.05); if m.play.has("kiln"): m.play.kiln.volume_db = 0.0 + power if K.lit else -40.0
	_automatons(); _people()

func _automatons() -> void:
	while walkers.size() < S.oxen:
		var w := Automaton.new(); m.add_child(w); w.setup(m, m.mats, _round.bind(walkers.size())); w.stepped.connect(m._walker_step); w.set_meta("job", 0); walkers.append(w); m.smoke(w.body, Vector3(0.52, 3.76, -0.5), 30, 0.2, 1.6, 1.5, Color(0.86, 0.87, 0.9, 0.5), 0.0)
	while walkers.size() > S.oxen: walkers.pop_back().queue_free()
	m.walker = walkers[0] if walkers.size() else null; var jobs: Array = S.b.filter(func(b: Dictionary) -> bool: return b.ox > 0)
	for i in walkers.size():
		var w: Automaton = walkers[i]; var job: int = jobs[i].id if i < jobs.size() else 0; if w.get_meta("job") == job: continue
		w.set_meta("job", job); if job == 0: w.path = _round.bind(i); w.speed = 1.3
		else:
			var p := plot(jobs[i].q); var u := Vector3(sin(p.yaw + 1.2), 0, cos(p.yaw + 1.2)); var o: Vector3 = p.door + Vector3(sin(p.yaw), 0, cos(p.yaw)).cross(Vector3.UP) * 2.6; var r0: float = w.run; w.path = func(d: float) -> Vector3: return o + u * (d - r0)
			w.speed = 0.0
		w.settle()
func _round(d: float, i: int) -> Vector3: var a := d / 17.6 + i * 1.7; return Vector3(sin(a) * 20.0, 0, -1.2 + cos(a) * 15.4)

# ---------- people ----------
func _people() -> void:
	var live := {}; var crews := {}; var sites: Array = S.b.filter(func(b: Dictionary) -> bool: return not b.done or b.has("upTo")); var h := Sim.hour(S); var place := {}; var nth := {}
	for o in S.b: place["b%d" % o.id] = o
	for o in S.nodes: place["n%d" % o.id] = o
	for p in S.p:
		live[p.i] = 1; if not A.has(p.i): _born(p)
		var f: Dictionary = A[p.i]; var w := _want(p, h, place, sites, nth); if f.key != w.key: f.next = w; f.key = w.key; if not f.queued: f.queued = true; todo.append(f)
	for i in A.keys(): if not live.has(i): m.folk.erase(A[i]); A.erase(i)
func _born(p: Dictionary) -> void:
	var type: int = { w = 0, e = 1, c = 2 }[p.k]; var H: float = [1.0, 0.95, 0.7][type]; var sd := fposmod(p.i * 0.618034, 1.0); var f := { id = p.i, type = type, H = H, item = 0.0, act = 4, seed = sd, ph = sd * TAU, pos = GATE + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-3, 3)), yaw = PI, side = rng.randf_range(-0.62, 0.62), wv = rng.randf_range(1.35, 1.7) * (0.8 if type == 2 else 1.0), v = 1.0, foot = 0.0, lr = 1.0, size = rng.randf_range(0.95, 1.05), path = PackedVector3Array(), at = 0, key = "", next = {}, queued = false, hide = false, going = false, goal = {} }
	A[p.i] = f; m.folk.append(f)
func _ring(c: Vector3, n: int, r: float, act: int, key: String) -> Dictionary: var a := n * 2.39996; var q := c + Vector3(sin(a), 0, cos(a)) * r; return { key = key, to = q, act = act, face = a + PI, hide = false }
func _inside(q: int, key: String) -> Dictionary: var p := plot(q); return { key = key, to = p.door, act = 4, face = p.yaw + PI, hide = true }
func _want(p: Dictionary, h: float, place: Dictionary, sites: Array, nth: Dictionary) -> Dictionary:
	var home: Variant = place.get("b%d" % p.h) if p.h else null; var bed: Variant = place.get("b%d" % p.bed) if p.bed else null
	if p.away: return { key = "away", to = GATE, act = 4, face = 0.0, hide = true }
	if bed != null: return _inside(bed.q, "bed%d" % bed.id)
	if p.s > 0: return _inside(home.q, "h%d" % home.id) if home != null else _by_furnace(p.i)
	var o: Variant = place.get(p.j) if p.j != "" else null
	if o != null and Sim.on_shift(S, o, h) and (not o.has("type") or o.done):
		var i: int = nth.get(p.j, 0); nth[p.j] = i + 1
		if not o.has("type"):
			var c := spot(o.q); if o.id == 1: var q: Array = Camp.HEAPS[i % 4]; return _ring(c + q[0], i * 3 + (i % 4), q[1] * 1.1 + 0.55, 1, "n1:%d" % i)
			return _ring(c, i, { coal = 3.3, wood = 3.5, steel = 3.5 }.get(o.kind, 3.3) + (1.2 if o.id == 7 or o.id == 10 else 0.0), 1, "n%d:%d" % [o.id, i])
		if o.type in OUTDOORS and i < 3: var pl := plot(o.q); var u := Vector3(sin(pl.yaw), 0, cos(pl.yaw)); return { key = "w%d:%d" % [o.id, i], to = pl.door + u.cross(Vector3.UP) * [-2.4, 2.2, 3.2][i] - u * [0.0, 0.3, 1.0][i], act = [1, 4, 1][i], face = pl.yaw + PI + [0.5, -0.6, -0.9][i], hide = false }
		return _inside(o.q, "w%d" % o.id)
	if p.k != "c" and sites.size() and ((h >= 7 and h < 18 and p.j == "") or (h >= 18 and h < 21.5 and p.i % 3 == 0)):
		var b: Dictionary = sites[p.i % mini(3, sites.size())]; var i: int = nth.get(b.id, 0); nth[b.id] = i + 1; if i < 8: return _ring(spot(b.q), i, 4.3, 1, "s%d:%d" % [b.id, i])
	if p.k == "c" and S.laws.has("school") and h >= 8 and h < 17: var sc := Sim.done(S, "school"); if sc.size(): return _inside(sc[p.i % sc.size()].q, "sch%d" % sc[p.i % sc.size()].id)
	if h >= 21 or h < 6: return _inside(home.q, "h%d" % home.id) if home != null else _by_furnace(p.i)
	var mood_: int = (p.i * 7 + int(h / 3.0) * 5 + Sim.day(S)) % 10
	if mood_ < 3 and home != null: return _inside(home.q, "h%d" % home.id)
	if mood_ < 5: var k: int = p.i % m.fires.size(); return _ring(m.fires[k], p.i, 1.55 + 0.35 * (p.i % 3), 2, "f%d" % k)
	if mood_ < 7 and Sim.day(S) < 3: return _by_furnace(p.i)
	return { key = "stroll", to = Vector3.INF, act = 0, face = 0.0, hide = false }
func _by_furnace(i: int) -> Dictionary: var a := deg_to_rad(-88 + (i * 37) % 176); var r := 10.7 + 0.45 * ((i * 13) % 3); return { key = "fur", to = Vector3(sin(a) * r, 0, cos(a) * r), act = 2, face = a + PI, hide = false }

func _arrive_now(f: Dictionary) -> void: # everyone starts where they belong
	todo.erase(f); f.queued = false; f.goal = f.next; if f.goal.is_empty(): return
	if f.goal.key == "stroll": f.pos = m.net.get_point_position(m.doors[rng.randi() % m.doors.size()]); _go(f)
	else: f.pos = f.goal.to; _settle(f)
func _settle(f: Dictionary) -> void: f.going = false; f.act = f.goal.act; f.yaw = f.goal.face; f.hide = f.goal.hide; f.v = 1.9 + f.seed * 0.7; f.item = 1.0 if f.type == 1 and f.act == 4 else 0.0
func _go(f: Dictionary) -> void:
	var to: Vector3 = f.goal.to; if to == Vector3.INF: to = m.net.get_point_position(m.doors[rng.randi() % m.doors.size()])
	var P: PackedVector3Array = m.net.get_point_path(m.net.get_closest_point(f.pos), m.net.get_closest_point(to)); P.append(to); if P.size() < 2: P.insert(0, f.pos)
	f.path = P; f.at = 0; f.going = true; f.hide = false; f.act = 0; f.item = 1.0 if f.type > 0 or f.seed < 0.45 or m.look_name == "night" else 0.0
func step(f: Dictionary, dt: float) -> void: # called for every person, every frame
	if f.going:
		dt *= pace; if dt == 0.0: return
		var last: bool = f.at >= f.path.size() - 1; var goal: Vector3 = f.path[f.at]; var side := Vector3.ZERO; if f.at > 0 and not last: var along: Vector3 = goal - f.path[f.at - 1]; along.y = 0; side = along.normalized().cross(Vector3.UP) * f.side
		var to: Vector3 = goal + side - f.pos; to.y = 0; var near := 0.95 if not last else 0.25; var v: float = f.wv * (1.0 - 0.38 * m.storm); if to.length() < near + v * dt:
			f.at += 1; if f.at >= f.path.size():
				if f.goal.key == "stroll": _go(f)
				else: f.pos = f.goal.to; _settle(f)
				return
		if f.pos.x * f.pos.x + f.pos.z * f.pos.z < 700.0 and _by_automaton(f, to): return
		f.yaw = lerp_angle(f.yaw, atan2(to.x, to.z), minf(1.0, dt * (3.5 if not last else 9.0))); var fw := Vector3(sin(f.yaw), 0, cos(f.yaw)); f.pos += fw * v * dt; f.ph = fmod(f.ph + v * dt / (1.36 * f.H) * TAU, TAU); f.foot += v * dt
		if f.foot > 0.68: f.foot = 0.0; f.lr = -f.lr; if m.on_boards(f.pos) < 0.5: m.trails.stamp(f.pos + fw.cross(Vector3.UP) * 0.13 * f.lr, Vector2(0.2, 0.36), f.yaw, 0.55)
	elif f.act == 1: f.ph = fmod(f.ph + dt * f.v * minf(pace, 2.0), TAU)

func _by_automaton(f: Dictionary, to: Vector3) -> bool: # let it pass, unless it has already stopped for us
	for w: Automaton in walkers:
		var c: Vector3 = w.body.position * Automaton.S - f.pos; c.y = 0; if c.length_squared() > 9.0 or c.dot(to) <= 0.0: continue
		var a: Vector3 = w.path.call(w.run + 3.4) - f.pos; if a.x * a.x + a.z * a.z > 7.5: return true
	return false

func _process(dt: float) -> void:
	if S.is_empty(): return
	beat -= dt; if beat < 0: beat = 0.3; sync(); _marks()
	for i in mini(todo.size(), 10): var f: Dictionary = todo.pop_front(); f.queued = false; f.goal = f.next; _go(f)
	for id in views: var v: Dictionary = views[id]; if v.spin.size() and pace > 0: var b: Variant = Sim.bld(S, id); if b != null and b.done and (b.want > 0 or b.ox > 0) and Sim.on_shift(S, b): for q in v.spin: q[0].rotate_object_local(q[1], dt * q[2] * TAU * pace)

# ---------- pointing at things ----------
func plot_at(p: Vector3) -> int: # 0 none, -1 the furnace, else the plot or pile number
	if Vector2(p.x, p.z).length() < 11.5: return -1
	var best := 0; var bd := 5.0
	for q in Sim.map.at: if q != 0: var d: float = Vector2(Sim.map.at[q].x - p.x, Sim.map.at[q].z - p.z).length() - (4.5 if q > 100 else 0.0); if d < bd: bd = d; best = q
	return best
func thing_at(q: int) -> Variant: # the building or pile standing there
	for b in S.b: if b.q == q: return b
	var n: Variant = Sim.node_at(S, q, 0); return n if n != null and (n.max == 0 or n.amt > 0) else null
func _marks() -> void:
	var T := Sim.outside(S)
	for i in m.plots.size():
		var q: int = i + 1; var c := Color(0, 0, 0, 0); var o: Variant = thing_at(q) if heat or q == chosen or q == hover else null
		if placing != "":
			if Sim.can_place(S, placing, q, 0).ok: c = Color(0.45, 0.85, 1.0, 0.75)
		elif heat:
			var warm := Sim.warmth(S, o, T) if o != null and o.has("type") else T + (Sim.furnace_heat(S) if Sim.heated(S, q, 0) else 0.0); c = Color.html(Sim.D.BANDS[Sim.band(warm)].c); c.a = 1.0 if o != null else 0.7
		if q == hover: c = Color(1.0, 0.92, 0.7, 0.9) if placing == "" or c.a > 0 else Color(1.0, 0.3, 0.2, 0.8)
		if q == chosen: c = Color(1.0, 0.72, 0.3, 1.0)
		if q == hover and placing == "" and o == null: c.a = 0.0
		marks.set_instance_custom_data(i, c)
	ghost.visible = placing != "" and hover > 0 and hover <= m.plots.size() and Sim.can_place(S, placing, hover, 0).ok
	if ghost.visible: var p := plot(hover); if ghost_type != placing: ghost_type = placing; ghost.mesh = model(placing, 0).mesh
	if ghost.visible: var p := plot(hover); ghost.scale = Vector3.ONE * Builds.size(placing); ghost.position = p.pos + Vector3(0, m.ground_base(p.pos.x, p.pos.z) + 0.06, 0); ghost.rotation.y = p.yaw
	reach.visible = chosen == -1 or placing != ""
	if reach.visible:
		var r: float = Sim.D.KILN.radius[S.kiln.range] * Plots.STEP + Plots.SQUARE; if reach.get_meta("r", 0.0) != r:
			reach.set_meta("r", r); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for i in 200:
				for w in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: var a: float = TAU * (i + w[0]) / 200.0; var q: Vector3 = Vector3(sin(a), 0, cos(a)) * (r + w[1] * 0.35); q.y = m.ground_base(q.x, q.z) + 0.75; st.add_vertex(q)
			reach.mesh = st.commit()
