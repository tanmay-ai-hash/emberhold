extends SceneTree
## Films the real game with the interface hidden. Works on its own copy of a played city and never touches the player's save.
## Godot --path . --windowed --resolution 960x540 --fixed-fps 60 --disable-vsync --audio-driver Dummy --script res://tools/film/film.gd -- <out folder> state
##   ... -- <out folder> scout [shot ...]        five small pictures of each shot
##   ... -- <out folder> film [shot ...]         every second frame of each shot, 3840x2160
##   ... -- <out folder> still [shot ...]        3840x2160 pictures
class Rig extends Node: # runs after the game, so it sees the finished camera
	var f: SceneTree
	func _process(_dt: float) -> void: f.after()

var m: Node; var g: Game; var rig: Rig; var vp: SubViewport; var cam: Camera3D; var out := ""; var shot := {}; var at := 0.0; var clock := 0.0; var SHOTS := {}; var jobs := []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); out = a[0]; var mode := a[1]; var names := a.slice(2)
	m = load("res://main.tscn").instantiate(); root.add_child(m); await process_frame; await process_frame
	g = m.game; g.set_process(false); g.hud.visible = false; g.playing = false; m.tour = false; AudioServer.set_bus_mute(0, true)
	if mode == "state": make_states(); quit(); return
	SHOTS = load("res://tools/film/shots.gd").new().LIST
	if names.is_empty(): names = PackedStringArray(SHOTS.keys())
	studio({ scout = Vector2i(1280, 720), film = Vector2i(3840, 2160), still = Vector2i(3840, 2160) }[mode])
	for n in names: await call(mode, n)
	flush(); print("FILM done"); quit()

func make_states() -> void:
	seed(1); var S := Sim.new_game(1); var want := [["noon", 16.55], ["dusk", 16.72], ["evening", 16.845], ["night", 17.86], ["gale", 18.72], ["storm", 19.50], ["stormnight", 19.86]]
	while S.over == null and want.size():
		while not S.queue.is_empty(): Story.choose(S, 0)
		if Sim.time(S) / 24.0 + 1.0 >= want[0][1]:
			var f := FileAccess.open(out + "/%s.city" % want[0][0], FileAccess.WRITE); f.store_var(S); f.close()
			var c := {}; for b in S.b: c[b.type] = c.get(b.type, 0) + 1
			print("STATE ", want[0][0], " day ", Sim.day(S), " hour ", Sim.hour(S), " outside ", Sim.outside(S), " people ", S.p.size(), " automatons ", S.oxen, " furnace ", S.kiln, " buildings ", S.b.size(), " ", c); want.pop_front()
		if S.k % 10 == 0: Bot.good(S)
		Sim.tick(S)

func studio(size: Vector2i) -> void: # a separate, larger picture of the same world
	root.disable_3d = true; vp = SubViewport.new(); vp.size = size; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; vp.use_taa = true; vp.positional_shadow_atlas_size = 4096; vp.mesh_lod_threshold = 1.0; vp.use_debanding = true; root.add_child(vp)
	cam = Camera3D.new(); cam.near = 0.3; cam.far = 950; cam.attributes = m.lens; vp.add_child(cam); cam.make_current(); m.cam.make_current()
	var l := CanvasLayer.new(); vp.add_child(l); var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.material = m.frost; l.add_child(r)
	RenderingServer.directional_shadow_atlas_set_size(8192, false); RenderingServer.environment_set_volumetric_fog_volume_size(128, 96); RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, false, 0.5, 2, 50, 300)
	rig = Rig.new(); rig.f = self; rig.process_priority = 1000; root.add_child(rig)

func open(n: String) -> void:
	shot = SHOTS[n]; at = 0.0; clock = 0.0; var f := FileAccess.open(out + "/%s.city" % shot.city, FileAccess.READ); var S: Dictionary = f.get_var(); f.close(); seed(7); m.town.rng.seed = 5
	if shot.has("furnace"): S.kiln.merge(shot.furnace, true)
	if shot.has("free"): for b in S.b: b.ox = 0 # the automaton off its drill, walking its round of the furnace
	g.S = S; m.town.heat = false; m.town.placing = ""; m.town.hover = -1; m.town.show_state(S); m.town.pace = 1.0; m.town.chosen = 0 # -1 would draw the heat ring
	m.look_name = shot.look; m.look_goal = m.LOOK[shot.look].duplicate(); if shot.has("light"): for k in shot.light: m.look_goal[k] = shot.light[k]
	m.look = m.look_goal.duplicate(); if shot.has("run"): m.walker.run = shot.run; m.walker.t = 1.0; m.walker.go = 1.0; m.walker.settle()
	m.storm = shot.get("storm", 0.0); m.storm_goal = m.storm; place()
	for w in m.folk: # people have been walking for a while, so they are not all setting out together
		if w.going and shot.get("mix", false): for k in randi() % 90: m.town.step(w, 0.1)

func path(P: Array, u: float) -> Vector3:
	if P.size() == 2: return P[0].lerp(P[1], u)
	var x := clampf(u, 0, 1) * (P.size() - 1); var i := mini(int(x), P.size() - 2); return P[i].cubic_interpolate(P[i + 1], P[maxi(i - 1, 0)], P[mini(i + 2, P.size() - 1)], x - i)
func place() -> void:
	var u: float = at / shot.dur; var p := path(shot.eye, u); var q := path(shot.aim, u)
	if shot.has("follow") and m.walker != null: var w: Vector3 = m.walker.body.position * Automaton.S; w.y = 0; var b := Basis(Vector3.UP, m.walker.body.rotation.y); p = w + b * p; q = w + b * q
	var d := p - q; m.focus = q; m.dist = d.length(); d = d.normalized(); m.yaw = atan2(d.x, d.z); m.pitch = -asin(d.y); m.focus_g = m.focus; m.dist_g = m.dist; m.yaw_g = m.yaw; m.pitch_g = m.pitch; m.shake = 0.0; m.cam.fov = shot.get("fov", 38.0)
func after() -> void:
	if shot.is_empty(): return
	place(); m._camera(0.0); cam.global_transform = m.cam.global_transform; cam.fov = m.cam.fov
	var blur: float = shot.get("blur", 0.0); m.lens.dof_blur_far_enabled = blur > 0; m.lens.dof_blur_amount = blur; m.lens.dof_blur_far_distance = m.dist * shot.get("deep", 1.8); m.lens.dof_blur_far_transition = m.dist * 1.5

func step(dt := 1.0 / 60.0) -> void: # one frame of game and camera
	at += dt; clock += dt * 240.0 / Game.DAY_SECONDS
	while clock >= 1.0: clock -= 1.0; Sim.tick(g.S); g.S.queue.clear() # events would stop the city
	await process_frame
func shoot(to: String) -> void: await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); jobs.append(WorkerThreadPool.add_task(write.bind(im, to))); if jobs.size() > 5: WorkerThreadPool.wait_for_task_completion(jobs.pop_front())
func write(im: Image, to: String) -> void: im.convert(Image.FORMAT_RGB8); im.save_png(to)
func flush() -> void: while jobs.size(): WorkerThreadPool.wait_for_task_completion(jobs.pop_front())

func warm(s: float) -> void:
	at = -s; var n := 0
	while at < -0.001:
		await step(); n += 1
		if n % 30 == 1: print("FILM warm ", n, " frame ", Engine.get_process_frames())
var sheet: Image; var row := 0
func scout(n: String) -> void: # plays each shot in full and keeps five moments of it, six shots to a sheet
	if row % 6 == 0: sheet = Image.create(2400, 1620, false, Image.FORMAT_RGB8)
	open(n); await warm(shot.get("wait", 2.5)); var N := int(shot.dur * 60.0)
	for i in N + 1:
		if i % (N / 4) == 0: await RenderingServer.frame_post_draw; var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(480, 270, Image.INTERPOLATE_LANCZOS); sheet.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i(i / (N / 4) * 480, row % 6 * 270))
		await step()
	row += 1; sheet.save_png(out + "/sheet_%d.png" % ((row - 1) / 6)); print("FILM scout ", n)
func film(n: String) -> void:
	open(n); await warm(shot.get("wait", 2.5)); DirAccess.make_dir_recursive_absolute(out + "/" + n); var t0 := Time.get_ticks_msec(); var N := int(round(shot.dur * 30.0))
	for i in N: await step(); await step(); await shoot(out + "/%s/%04d.png" % [n, i]); if i % 40 == 0: print("FILM at ", n, " ", i)
	print("FILM ", n, " day ", Sim.day(g.S), " ", Sim.hour(g.S), " ", Sim.outside(g.S), " ", N, " frames in ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
func still(n: String) -> void:
	open(n); await warm(shot.get("wait", 2.0)); at = shot.dur * shot.get("pick", 0.5); var h := at
	for k in 24: at = h - 1.0 / 60.0; await step() # hold the camera so the picture settles
	await shoot(out + "/still_%s.png" % n); print("FILM still ", n)
