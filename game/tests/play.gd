extends SceneTree
## Plays the real game window with the careful scripted player and takes pictures on the way.
## Godot --path . --resolution 1920x1080 --script res://tests/play.gd -- <ticks a frame> <day:screen ...>   screens: none law tech map mood menu help build furnace pile home heat
func snap(n: String) -> void: await RenderingServer.frame_post_draw; root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://shots/%s.png" % n))
func rest(s: float) -> void: await create_timer(s).timeout
func _initialize() -> void:
	var m: Node = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame; var g: Game = m.game; var a := OS.get_cmdline_user_args(); var per := int(a[0]); var plan := []
	for i in range(1, a.size()): var q := a[i].split(":"); plan.append([float(q[0]), q[1]])
	if plan.size() and plan[0][1] == "title": await rest(3.0); await snap("ui_title"); plan.pop_front()
	seed(1); g.begin(Sim.new_game(1)); var S: Dictionary = g.S; var worst := 0.0; var t0 := Time.get_ticks_msec(); var frames := 0
	while S.over == null or plan.size():
		var d := Sim.time(S) / 24.0 + 1.0
		if plan.size() and (d >= plan[0][0] or S.over != null):
			var w: String = plan[0][1]; plan.pop_front(); g.speed = 0
			if w == "event": await rest(1.5); await snap("ui_event"); continue
			while not S.queue.is_empty(): Story.choose(S, 0)
			match w:
				"law", "tech", "map", "mood", "menu", "help": g.act("open:" + w); if w == "map": g.site = "lock"
				"build": g.act("build"); g.act("put:bunk" if S.tech.has("bunk") else "put:tent"); m.town.hover = 12
				"furnace": g.act("furnace")
				"heat": g.act("heat")
				"pile": g.sel = { k = "n", id = 1 }
				"home": for b in S.b: if b.done and b.type in ["medic", "bunk", "drill"]: g.sel = { k = "b", id = b.id }
			await rest(2.2); await snap("ui_%02d_%s" % [int(d), w]); print("PLAYED picture day ", snappedf(d, 0.1), " ", w, " fps ", Engine.get_frames_per_second(), " people ", S.p.size(), " drawn ", m.folk.filter(func(f: Dictionary) -> bool: return not f.hide).size(), " buildings ", S.b.size())
			g.screen = ""; g.tray = false; m.town.placing = ""; m.town.heat = false; g.sel = {}; continue
		if S.over != null: break
		for i in per:
			while not S.queue.is_empty() and not (plan.size() and plan[0][1] == "event" and d >= plan[0][0]): Story.choose(S, 0)
			Bot.good(S) if S.k % 10 == 0 else null; Sim.tick(S)
		m.town.pace = 2.8; frames += 1; await process_frame
	print("PLAYED ", "won" if S.over != null and S.over.win else ("stopped" if S.over == null else "lost: " + S.over.reason), " day ", Sim.day(S), " living ", S.p.size(), " dead ", S.stats.dead, " frames ", frames, " in ", (Time.get_ticks_msec() - t0) / 1000.0, " s"); await rest(2.5); await snap("ui_end"); quit()
