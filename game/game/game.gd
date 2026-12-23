class_name Game
extends Node
## Runs the clock, takes the player's orders, saves, and keeps the scene and the panels in step with the rules in sim.gd.
const DAY_SECONDS := 180.0 ## one day at normal speed
const SAVE := "user://emberhold.save"
var main: Node3D; var town: Town; var hud: Hud; var S: Dictionary = {}; var playing := false; var speed := 0; var last := 1; var acc := 0.0; var sel := {}; var screen := ""; var tray := false; var cat := "Homes"; var site := ""; var press := Vector2.ZERO; var queue_seen := false

func _ready() -> void:
	hud = Hud.new(); hud.g = self; add_child(hud); to_title()
	var a := OS.get_cmdline_user_args(); if "shot" in a or "paths" in a: hud.visible = false; playing = false
	if "new" in a: begin(Sim.new_game(1)); Story.choose(S, 0)

# ---------- starting, saving, ending ----------
func staged(full := true) -> Dictionary: # a small evening city behind the title, also used for captures
	var s := Sim.new_game(7); s.queue = []; s.k = 192; s.tech = { r2 = 1, p2 = 1 }; s.kiln.range = 2; s.kiln.power = 2; s.oxen = 1; var i := 0; var types := ["bunk", "house", "cook", "bunk", "medic", "house", "shop", "song", "tent", "steelw", "tent", "hall", "bunk", "hothouse", "tent", "watch", "school", "scouts", "depot", "infirm", "lodge", "yard", "gather", "cairn", "post", "foundry"]
	for p in main.plots:
		if i >= types.size() or not Sim.can_place(s, "tent", p.i, 0).ok: continue
		s.b.append({ id = 900 + i, type = types[i], q = p.i, r = 0, done = true, want = 5, on = true, heater = false, prog = 1.0, need = 1.0, shift = 0, ox = 0 }); i += 1
	for n in s.nodes: if n.kind in ["seam", "grove"] and full: s.b.append({ id = 900 + i, type = "saw" if n.kind == "grove" else ("mine" if i % 2 else "drill"), q = n.q, r = 0, done = true, want = 5, on = true, heater = false, prog = 1.0, need = 1.0, shift = 0, ox = 0 }); i += 1
	for id in [1, 7]: Sim.set_want(s, s.nodes[id - 1], 14)
	for p in s.p: for b in s.b: if Sim.D.B[b.type].has("cap") and s.p.filter(func(q: Dictionary) -> bool: return q.h == b.id).size() < 10 and p.h == 0: p.h = b.id
	return s
func to_title() -> void: S = staged(); playing = false; speed = 1; sel = {}; screen = ""; tray = false; main.tour = true; town.placing = ""; town.heat = false; town.show_state(S); clock_look(true)
func begin(s: Dictionary) -> void:
	S = s; playing = true; speed = 0; last = 1; sel = {}; screen = ""; tray = false; site = ""; main.tour = false; main.focus_g = Vector3(4, 4, 10); main.yaw_g = -0.35; main.pitch_g = -0.62; main.dist_g = 72.0; town.placing = ""; town.heat = false; town.show_state(S); clock_look(true)
func has_save() -> bool: return FileAccess.file_exists(SAVE)
func save() -> bool:
	var f := FileAccess.open(SAVE, FileAccess.WRITE); if f == null: return false
	f.store_var(S); return f.get_error() == OK
func load_save() -> bool:
	var f := FileAccess.open(SAVE, FileAccess.READ); if f == null: return false
	var v: Variant = f.get_var(); if not v is Dictionary or not v.has("kiln") or v.get("v", 0) != 1: return false
	begin(v); return true
func wipe() -> void: if has_save(): DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))

# ---------- time ----------
func _process(dt: float) -> void:
	if S.is_empty(): return
	var held: bool = playing and (not S.queue.is_empty() or S.over != null or screen != ""); var v := 0 if held else speed; town.pace = [0.0, 1.0, 1.7, 1.7, 2.8][v] if playing else 1.0
	if playing and v > 0:
		acc += dt * 240.0 / DAY_SECONDS * v; var n := 0
		while acc >= 1.0 and n < 12:
			acc -= 1.0; n += 1; Sim.tick(S); if int(S.k) % 240 == 60: save()
			if S.over != null: wipe()
			if not S.queue.is_empty() or S.over != null: acc = 0.0; break
	if playing and not queue_seen and not S.queue.is_empty(): main.ui_sound("whistle")
	queue_seen = not S.queue.is_empty(); clock_look(false)
	if not sel.is_empty() and sel.k != "f" and thing() == null: sel = {}
	town.chosen = -1 if sel.get("k", "") == "f" else (int(thing().q) if thing() != null else 0)
func clock_look(now: bool) -> void: # the sky follows the clock and the storm follows the cold
	if not main.shots.is_empty(): return
	var h := Sim.hour(S); var look := "night" if h < 5.5 or h >= 20.0 else ("dusk" if h < 7.0 or h >= 17.0 else "day"); if main.look_name != look: main.look_name = look; main.look_goal = main.LOOK[look]
	main.storm_goal = clampf((-52.0 - Sim.outside(S)) / 34.0, 0.0, 1.0); if now: main.look = main.look_goal.duplicate(); main.storm = main.storm_goal

# ---------- choosing things ----------
func thing() -> Variant:
	if sel.is_empty() or sel.k == "f": return null
	for o in (S.b if sel.k == "b" else S.nodes): if o.id == sel.id: return o
	return null
func ground(at: Vector2) -> Vector3: var o: Vector3 = main.cam.project_ray_origin(at); var d: Vector3 = main.cam.project_ray_normal(at); return o + d * ((o.y - 0.6) / maxf(0.001, -d.y)) if d.y < -0.001 else Vector3(999, 0, 999)
func _unhandled_input(e: InputEvent) -> void:
	if not playing: return
	if e is InputEventMouseMotion: var q: int = town.plot_at(ground(e.position)); town.hover = q if hud.modal == "" else 0
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.pressed: click(town.plot_at(ground(e.position)))
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_RIGHT:
		if e.pressed: press = e.position
		elif press.distance_to(e.position) < 6: town.placing = ""; sel = {}
	elif e is InputEventKey and e.pressed and not e.echo:
		if hud.modal in ["event", "end"]: return
		match e.keycode:
			KEY_SPACE: act("sp:%d" % (0 if speed else last))
			KEY_1: act("sp:1")
			KEY_2: act("sp:2")
			KEY_3: act("sp:4")
			KEY_B: act("build")
			KEY_K: act("furnace")
			KEY_L: act("open:law")
			KEY_R: act("open:tech")
			KEY_F: act("open:map")
			KEY_H: act("heat")
			KEY_M: act("sound")
			KEY_ESCAPE: act("back")
func click(q: int) -> void:
	if hud.modal != "": return
	if town.placing != "":
		if q <= 0: return
		var r := Sim.build(S, town.placing, q, 0); if tell(r, "thud"): town.beat = 0.0; if not Input.is_key_pressed(KEY_SHIFT) and (not Sim.avail(S, town.placing).ok or not Sim.can(S, Sim.D.B[town.placing].cost)): town.placing = ""
		return
	if q == -1: sel = { k = "f" }; main.ui_sound("click"); return
	var o: Variant = town.thing_at(q) if q else null; sel = {} if o == null else { k = "b" if o.has("type") else "n", id = o.id }; if o != null: main.ui_sound("click")

# ---------- orders: every button in the interface sends one of these ----------
func tell(r: Dictionary, good := "click") -> bool:
	if r.ok: main.ui_sound(good)
	else: main.ui_sound("no"); hud.toast(r.msg)
	return r.ok
func act(a: String) -> void:
	var w := a.split(":"); var x := w[1] if w.size() > 1 else ""; var o: Variant = thing() if not S.is_empty() else null
	match w[0]:
		"sp": speed = int(x); last = speed if speed else last; main.ui_sound("click")
		"open": screen = x if screen != x else ""; town.placing = ""; main.ui_sound("click")
		"x": screen = ""; main.ui_sound("click")
		"close": sel = {}
		"back":
			if screen != "": screen = ""
			elif town.placing != "": town.placing = ""
			elif tray: tray = false
			elif not sel.is_empty(): sel = {}
			else: screen = "menu"
		"build": tray = not tray; town.placing = ""; main.ui_sound("click")
		"cat": cat = x
		"put": town.placing = "" if town.placing == x else x; sel = {}; main.ui_sound("click")
		"heat": town.heat = not town.heat; main.ui_sound("click")
		"furnace": sel = {} if sel.get("k", "") == "f" else { k = "f" }; main.ui_sound("click")
		"w": if o != null: tell(Sim.set_want(S, o, 0 if x == "0" else (Sim.slots(o) if x == "max" else int(o.want) + (1 if x == "+" else -1) * (5 if Input.is_key_pressed(KEY_SHIFT) else 1))))
		"fire": tell(Sim.set_furnace(S, { on = not S.kiln.on }), "hiss")
		"p": tell(Sim.set_furnace(S, { power = int(x) }), "hiss")
		"r": tell(Sim.set_furnace(S, { range = int(x) }), "hiss")
		"over": tell(Sim.set_furnace(S, { over = not S.kiln.over }), "hiss")
		"sh": o.shift = int(x); main.ui_sound("click")
		"heater": o.heater = not o.heater; main.ui_sound("click")
		"post": o.on = not o.on; main.ui_sound("hiss")
		"ox": tell(Sim.set_ox(S, o, not o.ox), "thud")
		"mkox": tell(Sim.build_ox(S), "thud")
		"up": tell(Sim.upgrade(S, o), "thud")
		"raze": Sim.demolish(S, o); sel = {}; main.ui_sound("thud")
		"law": tell(Sim.sign_law(S, x), "whistle")
		"tech": if tell(Sim.research(S, x), "thud"): screen = ""
		"site": site = x; main.ui_sound("click")
		"team": tell(Sim.new_team(S))
		"send":
			for t in S.teams: if t.id == int(x): tell(Sim.send(S, t, w[2]))
		"outpost": tell(Sim.open_out(S, x))
		"recall": tell(Sim.recall(S, x))
		"ch": Story.choose(S, int(x)); main.ui_sound("click"); town.beat = 0.0
		"save": hud.toast("Saved." if save() else "The game could not be saved."); screen = ""
		"sound": AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
		"new": wipe(); begin(Sim.new_game(int(Time.get_unix_time_from_system()) % 1000000000))
		"load": if not load_save(): hud.toast("That save could not be read."); wipe()
		"title": if S.over == null: save()
		"quit": get_tree().quit()
	if w[0] == "title": to_title()
	if w[0] in ["put", "build", "heat", "furnace", "close"]: town.beat = 0.0
	hud.refresh(true)
