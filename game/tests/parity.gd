extends SceneTree
## Plays the same seeded games as the browser version did (tests/runs.json) and compares every game hour, number for number.
## Godot --headless --path . --script res://tests/parity.gd [-- first count]
const WHAT := ["tick", "random state", "people", "ill", "dead", "hope", "unrest", "coal", "timber", "steel", "raw food", "meals", "hearts", "buildings", "technologies", "strain", "automatons"]
func _initialize() -> void:
	Sim.load_rules(); Story.load_text(); var M: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/oldmap.json")); var tiles := {}
	for t in M.tiles: tiles[Sim.key(int(t.q), int(t.r))] = { q = int(t.q), r = int(t.r), floor = t.floor, kiln = t.kiln }
	Sim.map = { tiles = tiles, nodes = M.nodes.map(func(n: Dictionary) -> Dictionary: return { id = int(n.id), kind = n.kind, q = int(n.q), r = int(n.r), amt = float(n.amt), max = float(n.max), want = 0 }), dist = Sim.hex_dist }
	var bad := 0; var hours := 0; var runs: Array = JSON.parse_string(FileAccess.get_file_as_string("res://tests/runs.json")); var a := OS.get_cmdline_user_args(); if a.size() > 1: runs = runs.slice(int(a[0]), int(a[0]) + int(a[1]))
	for run in runs:
		var S := Sim.new_game(int(run.seed)); var row := 0; var wrong := ""; var t0 := Time.get_ticks_msec()
		while S.over == null and wrong == "":
			while not S.queue.is_empty(): Story.choose(S, mini(int(run.choice), Story.current(S).ch.size() - 1))
			Bot.play(run.bot, S); Sim.tick(S)
			if S.k % 10: continue
			var ill := 0; for p in S.p: ill += int(p.s > 0)
			var now := [S.k, S.rs, S.p.size(), ill, S.stats.dead, S.hope, S.disc, S.res.coal, S.res.wood, S.res.steel, S.res.raw, S.res.meals, S.res.hearts, S.b.size(), S.tech.size(), S.kiln.stress, S.oxen]
			if row >= run.rows.size(): wrong = "ran longer than the original"; break
			for i in now.size():
				var want: float = run.rows[row][i]; if i == 1 and want < 0: want += 4294967296.0
				if absf(now[i] - want) > 1e-6 * maxf(1.0, absf(want)): wrong = "day %d, tick %d: %s is %s, should be %s" % [Sim.day(S), S.k, WHAT[i], now[i], want]; break
			row += 1; hours += 1
		if wrong == "" and (S.over.win != run.win or row != run.rows.size()): wrong = "different ending"
		if wrong == "" and Array(S.laws.keys()) != run.laws: wrong = "different laws"
		bad += int(wrong != ""); print("PARITY ", run.bot, " seed ", run.seed, " choice ", run.choice, ": ", "identical, %d hours, %s, %d living, %d dead (%d ms)" % [row, "won" if S.over.win else "lost", S.p.size(), S.stats.dead, Time.get_ticks_msec() - t0] if wrong == "" else "DIFFERS " + wrong)
	print("PARITY RESULT ", runs.size() - bad, " of ", runs.size(), " runs identical over ", hours, " game hours"); quit(1 if bad else 0)
