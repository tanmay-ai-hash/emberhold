class_name Plots
extends RefCounted
## Where things can stand in the gorge. Replaces the browser game's hexagons: sites strung along the streets, each with its own door and spur of planks.
## Distances the rules care about are counted in steps of ten metres, measured from the edge of the furnace square.
const STEP := 10.0; const SQUARE := 12.0; static var GAP := 9.0; static var LANE := 5.8; static var WALL := 4.0; static var INNER := 24.0; static var ROOM := 2.5
const BIG := { 1: [Vector3(-12.5, 0, 41), 11.5], 7: [Vector3(29.5, 0, 43), 8.5], 10: [Vector3(44, 0, -21), 7.0] } ## node id: the great coal heap, the timber yard, the scrap pile
const KEEP_OFF := [[Vector3(20.5, 0, 31.5), 3.0], [Vector3(-11, 0, 28.5), 3.0], [Vector3(34, 0, 8.5), 3.0], [Vector3(18, 0, -28), 3.0], [Vector3(-29, 0, 39), 4.5], [Vector3(33, 0, -44), 4.5]] ## fires and scaffolds

static func wall_gap(p: Vector3, walls: Array) -> float: # metres to the nearer cliff foot; negative outside the gorge
	var best := 1e9
	for w in walls.size():
		var L: PackedVector3Array = walls[w]; var at := 0; var bd := 1e9
		for i in range(0, L.size(), 4): var d := L[i].distance_squared_to(p); if d < bd: bd = d; at = i
		var a := L[maxi(at - 4, 0)]; var b := L[mini(at + 4, L.size() - 1)]; var side := (b - a).normalized().cross(p - L[at]).y * (-1.0 if w == 0 else 1.0); best = minf(best, sqrt(bd) * signf(side))
	return best

static func lay(lanes: Array) -> Array: # [{ i, pos, yaw, door, way }], nearest to the furnace first
	var walls := [Gorge.line(Gorge.WEST), Gorge.line(Gorge.EAST)]; var cand := []
	for zi in range(-72, 73): for xi in range(-50, 63):
		var p := Vector3(xi, 0, zi); if Vector2(p.x * 0.93, p.z).length() < INNER: continue
		var ok := true
		for id in BIG: if p.distance_to(BIG[id][0]) < BIG[id][1] + ROOM: ok = false; break
		for k in KEEP_OFF: if p.distance_to(k[0]) < k[1] + ROOM: ok = false; break
		if not ok: continue
		var bd := 1e9; var way := Vector3.ZERO; for L in lanes: for q: Vector3 in L.fine: var d := q.distance_squared_to(p); if d < bd: bd = d; way = q
		bd = sqrt(bd); if bd < LANE or bd > 26.0 or wall_gap(p, walls) < WALL: continue
		cand.append([absf(bd - LANE - 0.2) * 0.55 + p.length() * 0.10, p, way])
	cand.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0]); var out := []
	for c in cand:
		var free := true; for o in out: if o.pos.distance_to(c[1]) < GAP: free = false; break
		if free: var d: Vector3 = (c[2] - c[1]).normalized(); out.append({ pos = c[1], yaw = atan2(d.x, d.z), way = c[2], door = c[1] + d * 4.0 })
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.pos.length() < b.pos.length()); for i in out.size(): out[i].i = i + 1
	return out

static func rules_map(plots: Array) -> Dictionary: # the shape Sim expects: q is the plot's number, r is always 0
	var at := { 0: Vector3.ZERO }; var tiles := { "0,0": { q = 0, r = 0, floor = false, kiln = true } }; var nodes := []; var taken := {}; var walls := [Gorge.line(Gorge.WEST), Gorge.line(Gorge.EAST)]
	for p in plots: at[p.i] = p.pos; tiles[Sim.key(p.i, 0)] = { q = p.i, r = 0, floor = true, kiln = false }
	var n := 100
	for id in BIG: at[n + id] = BIG[id][0]; tiles[Sim.key(n + id, 0)] = { q = n + id, r = 0, floor = false, kiln = false } # the great piles are never built on
	for i in Sim.D.NODES.size():
		var q: Array = Sim.D.NODES[i]; var id: int = i + 1; var kind: String = q[0]; var spot: int = n + id
		if not BIG.has(id): # the free plot nearest to where the browser map had it; seams, groves and lodes hug the cliffs
			var a := deg_to_rad(q[1]); var want: Vector3 = Vector3(cos(a) * 1.05, 0, sin(a) * 1.35) * (q[2] * STEP + 2.0); var bd := 1e9
			for p in plots:
				if taken.has(p.i) or p.pos.length() < 33.0: continue
				var d: float = p.pos.distance_to(want) + (wall_gap(p.pos, walls) * 1.6 if kind in ["seam", "grove", "lode"] else 0.0); if d < bd: bd = d; spot = p.i
			taken[spot] = 1
		nodes.append({ id = id, kind = kind, q = spot, r = 0, amt = float(q[3]), max = float(q[3]), want = 0 })
	return { tiles = tiles, nodes = nodes, at = at, dist = func(q1: int, _r1: int, q2: int, _r2: int) -> float: return maxf(0.0, at[q1].length() - SQUARE) / STEP if q2 == 0 else at[q1].distance_to(at[q2]) / STEP }
