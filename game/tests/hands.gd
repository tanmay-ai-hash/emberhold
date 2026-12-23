extends SceneTree
## Plays with a real mouse and keyboard: pushes input events into the window and checks what the game does with them.
## Godot --path . --windowed --resolution 1920x1080 --script res://tests/hands.gd
var m: Node; var g: Game; var bad := 0
func ok(what: String, yes: bool) -> void: bad += int(not yes); print("HANDS ", "PASS " if yes else "FAIL ", what)
func rest(n := 6) -> void: for i in n: await process_frame
func mouse(at: Vector2, b := MOUSE_BUTTON_LEFT) -> void:
	var mv := InputEventMouseMotion.new(); mv.position = at; mv.global_position = at; root.push_input(mv, true); await rest(3)
	for down in [true, false]: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = down; e.position = at; e.global_position = at; e.button_mask = MOUSE_BUTTON_MASK_LEFT if down and b == MOUSE_BUTTON_LEFT else 0; root.push_input(e, true); await rest(3)
	await rest(16)
func key(k: int) -> void: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = true; root.push_input(e); await rest(2); e = InputEventKey.new(); e.keycode = k; e.pressed = false; root.push_input(e); await rest(16)
func press(a: String) -> bool:
	for x in g.hud.root.find_children("*", "Button", true, false): if x.get_meta("a", "") == a and x.is_visible_in_tree() and not x.disabled: await mouse(x.get_global_rect().get_center()); return true
	print("HANDS   no button for ", a); return false
func at(q: int) -> Vector2: var p: Vector3 = Sim.map.at[q]; return m.cam.unproject_position(Vector3(p.x, 0.6, p.z))
func _initialize() -> void:
	m = load("res://main.tscn").instantiate(); root.add_child(m); await rest(10); g = m.game; g.wipe(); g.hud.refresh(true); await rest(10)
	ok("title is showing", g.hud.modal == "title"); await press("new"); ok("New city starts a game", g.playing and g.S.k == 70); ok("the opening message shows", g.hud.modal == "event"); await press("ch:0"); ok("Begin closes it", g.hud.modal == ""); await rest(90)
	await key(KEY_SPACE); ok("Space starts the clock", g.speed == 1); await key(KEY_SPACE); ok("Space stops it", g.speed == 0)
	await mouse(at(101)); ok("clicking the great coal heap selects it", g.sel.get("k", "") == "n" and g.sel.get("id", 0) == 1); await press("w:max"); ok("Full sends 15 people", Sim.crews(g.S).get("n1", { all = 0 }).all == 15); await press("w:-"); ok("minus takes one away", g.S.nodes[0].want == 14)
	await press("build"); ok("Build opens the tray", g.tray); await press("put:tent"); ok("a lodge is chosen", m.town.placing == "tent"); var spot := 0
	for p in m.plots: var s: Vector2 = at(p.i); if spot == 0 and Sim.can_place(g.S, "tent", p.i, 0).ok and s.x > 420 and s.x < 1450 and s.y > 420 and s.y < 760 and p.pos.z > 0: spot = p.i
	var wood: float = g.S.res.wood; await mouse(at(spot)); ok("clicking a marked plot builds there", g.S.b.size() == 1 and g.S.b[0].q == spot); ok("and costs ten timber", g.S.res.wood == wood - 10); await mouse(at(spot)); ok("the same plot refuses a second", g.S.b.size() == 1); await mouse(Vector2(960, 500), MOUSE_BUTTON_RIGHT); ok("right-click stops placing", m.town.placing == "")
	await press("build"); await mouse(at(spot)); ok("clicking the site selects it", g.sel.get("k", "") == "b"); await press("raze"); ok("Cancel returns the timber", g.S.b.is_empty() and g.S.res.wood == wood)
	await key(KEY_L); ok("L opens the laws", g.hud.modal == "law"); await press("law:soup"); ok("a law can be signed", g.S.laws.has("soup")); await key(KEY_ESCAPE); ok("Esc closes the book", g.hud.modal == ""); await key(KEY_K); ok("K shows the Furnace", g.sel.get("k", "") == "f"); await press("fire"); ok("the fire can be put out", not g.S.kiln.on); await press("fire"); ok("and lit again", g.S.kiln.on and g.S.kiln.lit)
	for k in [[KEY_R, "tech"], [KEY_F, "map"]]: await key(k[0]); ok("key opens " + k[1], g.hud.modal == k[1]); await key(k[0]); ok("and closes it", g.hud.modal == "")
	await key(KEY_H); ok("H colours the ground by warmth", m.town.heat and m.town.marks.get_instance_custom_data(3).a > 0); await key(KEY_H)
	# every panel fits the window
	for s in ["law", "tech", "map", "mood", "menu", "help"]: g.act("open:" + s); await rest(20); ok(s + " fits the window", Rect2(Vector2.ZERO, g.hud.root.size).encloses(g.hud.P.modal.box.get_global_rect())); ok(s + " has a focused button", root.gui_get_focus_owner() != null); g.act("x"); await rest(8)
	# saving
	await key(KEY_ESCAPE); g.sel = {}; for i in 300: (Bot.good(g.S) if g.S.k % 10 == 0 else null); Sim.tick(g.S); if g.S.queue.size(): Story.choose(g.S, 0)
	g.act("save"); await rest(6); var a: Dictionary = g.S.duplicate(true); g.to_title(); await rest(10); ok("Continue is offered", g.has_save()); await press("load"); ok("the save comes back whole", var_to_str(g.S) == var_to_str(a)); var b: Dictionary = g.S
	for i in 900: for S in [a, b]: Bot.good(S); Sim.tick(S); if S.queue.size(): Story.choose(S, 0)
	ok("and plays on identically for four more days", var_to_str(a) == var_to_str(b)); await rest(40); ok("the city shows every building", m.town.views.size() == g.S.b.size()); ok("and every person", m.folk.size() == g.S.p.size())
	# losing
	g.S.hope = 0.0; g.S.over = { win = false, reason = "The city has lost all hope." }; g.S.queue.clear(); await rest(20); ok("defeat shows the end", g.hud.modal == "end"); await press("title"); ok("and leads back to the title", g.hud.modal == "title" and not g.playing); g.wipe()
	print("HANDS RESULT ", "all passed" if bad == 0 else "%d failed" % bad); quit(1 if bad else 0)
