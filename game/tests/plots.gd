extends SceneTree
## Is there enough room at each distance from the furnace, and can the careful scripted player still win in the gorge?
func lanes() -> Array:
	var out := []; for L: Array in load("res://scripts/main.gd").get_script_constant_map().LANES:
		var c := Curve3D.new(); var P: Array = L.map(func(v: Vector2) -> Vector3: return Vector3(v.x, 0, v.y)); for k in P.size(): var tn: Vector3 = ((P[mini(k + 1, P.size() - 1)] - P[maxi(k - 1, 0)]) as Vector3) * 0.17; c.add_point(P[k], -tn, tn)
		out.append({ fine = c.tessellate_even_length(5, 0.6) })
	return out
func _initialize() -> void:
	Sim.load_rules(); Story.load_text(); var tune := OS.get_environment("TUNE"); if tune != "": var v := tune.split_floats(","); Plots.GAP = v[0]; Plots.LANE = v[1]; Plots.WALL = v[2]; Plots.INNER = v[3]; Plots.ROOM = v[4]
	var P := Plots.lay(lanes()); Sim.map = Plots.rules_map(P); var a := OS.get_cmdline_user_args()
	if a.is_empty():
		var taken := {}; for n in Sim.map.nodes: taken[n.q] = 1
		var c := [0, 0, 0, 0]; for p in P: if not taken.has(p.i): for k in 4: c[k] += int(Sim.dist(p.i, 0) <= Sim.D.KILN.radius[k + 1])
		print("PLOTS ", P.size(), " free after resources, within furnace range 1-4: ", c); for n in Sim.map.nodes: print("PLOTS node ", n.kind, " at ", Sim.map.at[n.q].round(), " steps ", snappedf(Sim.dist(n.q, 0), 0.1))
		var M: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/oldmap.json")); var u := {}; for n in M.nodes: u[Sim.key(n.q, n.r)] = 1
		var o := [0, 0, 0, 0]; for t in M.tiles: if t.floor and not t.kiln and not u.has(Sim.key(t.q, t.r)): for k in 4: o[k] += int(Sim.hex_dist(t.q, t.r) <= Sim.D.KILN.radius[k + 1])
		print("PLOTS browser map had ", o)
	else:
		var S := Sim.new_game(int(a[1])); while S.over == null:
			while not S.queue.is_empty(): Story.choose(S, mini(int(a[2]), Story.current(S).ch.size() - 1))
			Bot.play(a[0], S); Sim.tick(S)
		print("PLAY ", a[0], " seed ", a[1], " choice ", a[2], ": ", "won" if S.over.win else "lost, " + S.over.reason, " day ", Sim.day(S), " living ", S.p.size(), " dead ", S.stats.dead, " hope ", roundi(S.hope), " unrest ", roundi(S.disc), " buildings ", S.b.size())
	quit()
