class_name Hud
extends CanvasLayer
## Everything drawn over the scene. Each panel is described as a short list of rows; a panel is rebuilt only when its description changes.
const INK := Color(0.93, 0.90, 0.83); const DIM := Color(0.66, 0.70, 0.74); const BAD := Color(1.0, 0.52, 0.42); const GOOD := Color(0.62, 0.86, 0.66); const BRASS := Color(0.86, 0.64, 0.34); const ICE := Color(0.62, 0.82, 0.90)
const TINT := { coal = Color(0.36, 0.40, 0.46), wood = Color(0.72, 0.51, 0.33), steel = Color(0.62, 0.69, 0.75), raw = Color(0.86, 0.55, 0.45), meals = Color(0.89, 0.71, 0.40), hearts = Color(1.0, 0.54, 0.27), people = Color(0.55, 0.66, 0.76) }
var g: Game; var root: Control; var P := {}; var modal := ""; var beat := 0.0; var note: Label; var note_t := 0.0; var serif: SystemFont; var veil: ColorRect; var said := -1

class Icon extends Control: # small drawn signs for the stores
	var kind := "coal"; var c := Color.WHITE
	func _init(k: String, col: Color, s := 26.0) -> void: kind = k; c = col; custom_minimum_size = Vector2(s, s); mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_vertical = Control.SIZE_SHRINK_CENTER
	func poly(a: Array, col: Color) -> void: var k := size.x / 20.0; draw_colored_polygon(PackedVector2Array(a.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]) * k)), col)
	func _draw() -> void:
		var k := size.x / 20.0; var L := c.lightened(0.35); var D := c.darkened(0.4)
		match kind:
			"coal": poly([[3, 13], [6, 6], [12, 3], [17, 8], [16, 15], [9, 17]], c); poly([[6, 6], [12, 3], [11, 9]], L); poly([[11, 9], [17, 8], [16, 15]], D)
			"wood": poly([[2, 13], [13, 5], [18, 8], [7, 16]], c); draw_circle(Vector2(4.8, 14.2) * k, 3.0 * k, L); draw_circle(Vector2(4.8, 14.2) * k, 1.4 * k, c)
			"steel": poly([[2, 14], [6, 7], [15, 7], [18, 14]], c); poly([[6, 7], [15, 7], [14, 9], [6.5, 9]], L)
			"raw": poly([[2, 10], [7, 5], [13, 7], [18, 4], [18, 15], [13, 12], [7, 15]], c); draw_circle(Vector2(6, 9) * k, 1.1 * k, D)
			"meals": poly([[2, 9], [18, 9], [16, 14], [12, 17], [8, 17], [4, 14]], c); draw_line(Vector2(7, 7) * k, Vector2(8, 3) * k, L, 1.4 * k); draw_line(Vector2(12, 7) * k, Vector2(13, 3) * k, L, 1.4 * k)
			"hearts":
				draw_circle(Vector2(10, 10) * k, 7.5 * k, Color(0.66, 0.48, 0.24)); draw_circle(Vector2(10, 10) * k, 4.2 * k, c); for i in 4: draw_line(Vector2(10, 10) * k + Vector2.from_angle(i * PI / 2) * 7 * k, Vector2(10, 10) * k + Vector2.from_angle(i * PI / 2) * 9.6 * k, Color(0.8, 0.66, 0.4), 2.4 * k)
			"people": draw_circle(Vector2(10, 5.5) * k, 3.4 * k, Color(0.88, 0.76, 0.63)); poly([[3.5, 18], [5, 11.5], [10, 9.5], [15, 11.5], [16.5, 18]], c)
class Forecast extends Control:
	var pts: Array = []; var days := 3; var font: Font
	func _init() -> void: custom_minimum_size = Vector2(250, 56); mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		if pts.is_empty(): return
		var lo := minf(-40.0, pts.min()); var hi := maxf(-20.0, pts.max()); var y := func(v: float) -> float: return 8.0 + (hi - v) / maxf(1.0, hi - lo) * 28.0
		var L := PackedVector2Array(); for i in pts.size(): L.append(Vector2(i * 196.0 / (pts.size() - 1), y.call(pts[i])))
		draw_polyline(L, Color(0.62, 0.82, 0.9), 2.5, true); draw_string(font, Vector2(202, y.call(pts[-1]) + 6), "%d°" % pts[-1], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(0.93, 0.9, 0.83)); draw_string(font, Vector2(0, 54), "now", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.66, 0.7, 0.74)); draw_string(font, Vector2(150, 54), "%d days" % days, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.66, 0.7, 0.74))
class Chart extends Control: # the Frontier
	var g: Game; var font: Font
	func _init(game: Game, f: Font) -> void: g = game; font = f; custom_minimum_size = Vector2(760, 690)
	func at(p: Array) -> Vector2: return Vector2(p[0], p[1]) * 7.5
	func _process(_d: float) -> void: queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: for s in Sim.D.SITES: if g.S.sites[s].seen and at(Sim.D.SITES[s].p).distance_to(e.position) < 26: g.act("site:" + s)
	func _draw() -> void:
		var S := g.S; var D := Sim.D; var ink := Color(0.16, 0.20, 0.25); draw_rect(Rect2(Vector2.ZERO, size), Color(0.80, 0.82, 0.82)); var home := at(D.HOME)
		draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(290, 0), Vector2(268, 60), Vector2(205, 110), Vector2(178, 180), Vector2(172, 250), Vector2(105, 330), Vector2(92, 420), Vector2(50, 520), Vector2(44, 640), Vector2(0, 690)]), Color(0.60, 0.70, 0.77))
		for q in [[64, 20, 9], [84, 30, 7], [47, 14, 6], [74, 50, 7], [50, 64, 6], [28, 82, 8], [78, 78, 11]]: for i in range(1, 4): draw_arc(at(q), q[2] * 7.5 * i / 2.6, 0, TAU, 48, Color(0.45, 0.52, 0.58, 0.45), 1.2, true)
		for s in D.SITES: if S.sites[s].done: for t in D.SITES[s].reveals: draw_dashed_line(at(D.SITES[s].p), at(D.SITES[t].p), Color(0.4, 0.46, 0.52), 2.0, 7.0)
		for s in S.out: draw_line(home, at(D.SITES[s].p), Color(0.75, 0.38, 0.18), 4.0, true)
		draw_circle(home, 15, Color(0.77, 0.38, 0.17)); draw_circle(home, 7, Color(1.0, 0.8, 0.45)); _name("Emberhold", home + Vector2(0, 38), ink)
		if g.site != "": draw_arc(at(D.SITES[g.site].p), 21, 0, TAU, 40, Color(0.77, 0.38, 0.17), 4.0, true)
		for s in D.SITES: if S.sites[s].seen: draw_circle(at(D.SITES[s].p), 13, ink); draw_circle(at(D.SITES[s].p), 10, Color(0.30, 0.44, 0.50) if S.sites[s].done else Color(0.95, 0.74, 0.30)); _name(D.SITES[s].n, at(D.SITES[s].p) + Vector2(0, -23), ink)
		for i in S.teams.size():
			var t: Dictionary = S.teams[i]; var a := at(Sim.pos(t.at)); var b := at(Sim.pos(t.to)) if t.to != "" else a; var c := a.lerp(b, 1.0 - t.left / t.total if t.to != "" else 0.0) + Vector2(20, 14 + i * 16)
			if t.to != "": draw_dashed_line(a, b, ink, 2.5, 9.0)
			draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 8), c + Vector2(9, 8), c + Vector2(0, -10)]), Color(0.62, 0.16, 0.10)); draw_string(font, c + Vector2(12, 8), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, ink)
	func _name(s: String, p: Vector2, c: Color) -> void: var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x; draw_string(font, Vector2(clampf(p.x - w / 2, 4, size.x - w - 4), p.y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, c)

# ---------- look ----------
func box(bg: Color, edge := Color(0, 0, 0, 0), pad := 14.0, r := 5) -> StyleBoxFlat: var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = edge; s.set_border_width_all(1 if edge.a > 0 else 0); s.set_corner_radius_all(r); s.set_content_margin_all(pad); s.anti_aliasing = true; return s
func _ready() -> void:
	layer = 5; root = Control.new(); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sans := SystemFont.new(); sans.font_names = PackedStringArray(["Segoe UI", "Noto Sans", "Arial"]); serif = SystemFont.new(); serif.font_names = PackedStringArray(["Georgia", "Cambria", "Noto Serif", "Times New Roman"]); var th := Theme.new(); th.default_font = sans; th.default_font_size = 18; root.theme = th
	th.set_color("font_color", "Label", INK); th.set_stylebox("panel", "PanelContainer", box(Color(0.045, 0.06, 0.08, 0.88), Color(0.55, 0.43, 0.26, 0.55)))
	for q in [["normal", Color(0.13, 0.165, 0.21, 0.96), Color(0.42, 0.40, 0.36, 0.6)], ["hover", Color(0.20, 0.25, 0.31, 1.0), BRASS], ["pressed", Color(0.56, 0.37, 0.15, 1.0), BRASS], ["hover_pressed", Color(0.64, 0.43, 0.18, 1.0), BRASS], ["disabled", Color(0.09, 0.11, 0.14, 0.8), Color(0.3, 0.3, 0.3, 0.4)]]: var s := box(q[1], q[2], 7, 4); s.content_margin_left = 13; s.content_margin_right = 13; th.set_stylebox(q[0], "Button", s)
	var f := box(Color(0, 0, 0, 0), Color(1.0, 0.86, 0.55), 7, 4); f.set_border_width_all(2); f.draw_center = false; th.set_stylebox("focus", "Button", f); for q in [["font_color", INK], ["font_hover_color", Color.WHITE], ["font_pressed_color", Color.WHITE], ["font_hover_pressed_color", Color.WHITE], ["font_focus_color", INK], ["font_disabled_color", Color(0.55, 0.57, 0.60)]]: th.set_color(q[0], "Button", q[1])
	th.set_stylebox("panel", "TooltipPanel", box(Color(0.03, 0.04, 0.06, 0.97), BRASS, 9)); th.set_font_size("font_size", "TooltipLabel", 17)
	veil = ColorRect.new(); veil.color = Color(0.02, 0.03, 0.05, 0.62); veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); veil.visible = false
	for q in ["top", "left", "right", "tray", "dock"]: _panel(q)
	root.add_child(veil); _panel("modal"); note = Label.new(); note.add_theme_stylebox_override("normal", box(Color(0.30, 0.10, 0.07, 0.95), BAD, 12)); note.add_theme_font_size_override("font_size", 21); note.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(note); note.visible = false
func _panel(n: String) -> void:
	var c := PanelContainer.new(); root.add_child(c); P[n] = { box = c, sig = "", held = false }; c.visible = false
	c.grow_horizontal = Control.GROW_DIRECTION_BEGIN if n == "right" else (Control.GROW_DIRECTION_BOTH if n in ["dock", "tray", "modal"] else Control.GROW_DIRECTION_END); c.grow_vertical = Control.GROW_DIRECTION_BEGIN if n in ["dock", "tray"] else (Control.GROW_DIRECTION_BOTH if n == "modal" else Control.GROW_DIRECTION_END)
	if n == "top": c.add_theme_stylebox_override("panel", box(Color(0.045, 0.06, 0.08, 0.88), Color(0.55, 0.43, 0.26, 0.0), 10, 0))
	if n == "modal": c.add_theme_stylebox_override("panel", box(Color(0.05, 0.065, 0.085, 0.97), BRASS.darkened(0.2), 28, 6))
	_seat(n)
const SEAT := { top = [0, 0, 1, 0, 0, 0, 0, 0], left = [0, 0, 0, 0, 16, 92, 16, 92], right = [1, 0, 1, 0, -416, 92, -16, 92], dock = [0.5, 1, 0.5, 1, 0, -14, 0, -14], tray = [0.5, 1, 0.5, 1, 0, -92, 0, -92], modal = [0.5, 0.5, 0.5, 0.5, 0, 0, 0, 0] }
func _seat(n: String) -> void: # anchors, then offsets; the panel then grows from there to fit what it holds
	var c: Control = P[n].box; var q: Array = SEAT[n] if n != "modal" or modal != "title" else [0, 0.5, 0, 0.5, 90, 130, 90, 130] # the title sits to the left, clear of the furnace
	if n == "modal": c.grow_horizontal = Control.GROW_DIRECTION_END if modal == "title" else Control.GROW_DIRECTION_BOTH
	c.anchor_left = q[0]; c.anchor_top = q[1]; c.anchor_right = q[2]; c.anchor_bottom = q[3]; c.offset_left = q[4]; c.offset_top = q[5]; c.offset_right = q[6]; c.offset_bottom = q[7]
func toast(s: String) -> void: note.text = s; note.visible = true; note_t = 2.6; await get_tree().process_frame; note.position = Vector2((root.size.x - note.size.x) / 2, root.size.y - 260)

# ---------- building panels from descriptions ----------
func b(a: String, t: String, o := {}) -> Dictionary: var d := { a = a, t = t }; d.merge(o); return d
func _button(d: Dictionary) -> Button:
	var n := Button.new(); n.text = d.t; n.toggle_mode = true; n.button_pressed = d.get("on", false); n.disabled = d.get("off", false); n.tooltip_text = d.get("tip", ""); n.set_meta("a", d.a); n.add_theme_font_size_override("font_size", d.get("size", 18)); if d.has("w"): n.custom_minimum_size.x = d.w
	if d.get("main", false) and not n.disabled: n.add_theme_stylebox_override("normal", box(Color(0.44, 0.28, 0.11, 1.0), BRASS, 7, 4))
	if d.get("dot", false): n.add_theme_color_override("font_color", Color(1.0, 0.78, 0.38)); n.text = "● " + d.t
	n.pressed.connect(func() -> void: n.set_pressed_no_signal(d.get("on", false)); g.act(d.a)); return n
func label(s: String, c := INK, size := 18, wrap := 0.0) -> Label:
	var l := Label.new(); l.text = s; l.add_theme_color_override("font_color", c); l.add_theme_font_size_override("font_size", size); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; if wrap > 0: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = wrap
	return l
func _card(d: Dictionary, w: float) -> Control: # a button with a heading and a few lines under it
	var c := PanelContainer.new(); c.custom_minimum_size.x = w; var off: bool = d.get("off", false); c.add_theme_stylebox_override("panel", box(Color(0.42, 0.28, 0.12, 0.95) if d.get("on", false) else (Color(0.08, 0.10, 0.13, 0.85) if off else Color(0.13, 0.165, 0.21, 0.96)), BRASS if d.get("on", false) else Color(0.42, 0.40, 0.36, 0.35 if off else 0.7), 0, 4)); var pad := MarginContainer.new(); pad.mouse_filter = Control.MOUSE_FILTER_IGNORE; var v := VBoxContainer.new(); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 2)
	var n := _button({ a = d.a, t = "", off = off, tip = d.get("tip", "") }); for k in ["normal", "disabled", "pressed"]: n.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	n.add_theme_stylebox_override("hover", box(Color(1, 1, 1, 0.07), BRASS, 7, 4)); for k in ["left", "right", "top", "bottom"]: pad.add_theme_constant_override("margin_" + k, 10)
	c.add_child(n); c.add_child(pad); pad.add_child(v); v.add_child(label(d.t, (DIM if off and not d.get("on", false) else INK), 18, w - 24)); for q in d.get("lines", []): v.add_child(label(q[0], q[1], 15, w - 24))
	return c
func _rows(into: Container, spec: Array) -> void:
	for r in spec:
		match r[0]:
			"title": var h := HBoxContainer.new(); var l := label(r[1], INK, r[3] if r.size() > 3 else 25); l.add_theme_font_override("font", serif); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); into.add_child(h); if r[2] != "": h.add_child(_button(b(r[2], "Close", { size = 16 })))
			"h": var l := label(r[1], BRASS, 19); l.add_theme_font_override("font", serif); into.add_child(l)
			"p": into.add_child(label(r[1], r[2] if r.size() > 2 else INK, r[4] if r.size() > 4 else 18, r[3] if r.size() > 3 else 370.0))
			"row":
				var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); var l := label(r[1], r[3] if r.size() > 3 else INK); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l); for d in r[2]: h.add_child(_button(d))
				into.add_child(h)
			"btns":
				var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 6); for d in r[1]: h.add_child(_button(d))
				into.add_child(h)
			"bar":
				var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 3); v.add_child(label("%s  %d" % [r[1], roundi(r[2])], INK, 18)); var t := ProgressBar.new(); t.show_percentage = false; t.custom_minimum_size = Vector2(r[4] if r.size() > 4 else 260.0, 9); t.value = r[2]; t.add_theme_stylebox_override("background", box(Color(0.12, 0.15, 0.19), Color(0, 0, 0, 0), 0, 3)); t.add_theme_stylebox_override("fill", box(r[3], Color(0, 0, 0, 0), 0, 3)); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(t); into.add_child(v)
			"cards":
				var gr := GridContainer.new(); gr.columns = r[1]; gr.add_theme_constant_override("h_separation", 8); gr.add_theme_constant_override("v_separation", 8); for d in r[3]: gr.add_child(_card(d, r[2]))
				into.add_child(gr)
			"cols":
				var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); for q in r[1]: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); _rows(v, q); h.add_child(v)
				into.add_child(h)
			"scroll": var s := ScrollContainer.new(); s.custom_minimum_size = r[1]; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 8); _rows(v, r[2]); s.add_child(v); into.add_child(s)
			"chart": into.add_child(Chart.new(g, root.theme.default_font))
			"gap": var c := Control.new(); c.custom_minimum_size.y = r[1]; into.add_child(c)
			"top": _top(into, r)
func put(n: String, spec: Array, force := false) -> void:
	var q: Dictionary = P[n]; q.box.visible = not spec.is_empty(); var sig := var_to_str(spec); if sig == q.sig: return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not force: return
	q.sig = sig; var had := ""; var fo := get_viewport().gui_get_focus_owner(); if fo != null and q.box.is_ancestor_of(fo) and fo.has_meta("a"): had = fo.get_meta("a")
	var scroll := 0; for s in q.box.find_children("*", "ScrollContainer", true, false): scroll = s.scroll_vertical
	for c in q.box.get_children(): q.box.remove_child(c); c.queue_free()
	if spec.is_empty(): return
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 7 if n != "modal" else 11); q.box.add_child(v); _rows(v, spec); _seat(n); _seat.call_deferred(n)
	if had != "": for x in q.box.find_children("*", "Button", true, false): if x.get_meta("a", "") == had: x.grab_focus()
	if scroll: await get_tree().process_frame; for s in q.box.find_children("*", "ScrollContainer", true, false): s.scroll_vertical = scroll

func _process(dt: float) -> void:
	beat -= dt; note_t -= dt; if note_t < 0: note.visible = false
	if beat < 0: refresh(false)
func refresh(force: bool) -> void:
	beat = 0.2; if g.S.is_empty(): return
	var want := "end" if g.playing and g.S.over != null else ("event" if g.playing and not g.S.queue.is_empty() else (g.screen if g.screen != "" else ("" if g.playing else "title"))); var fresh := want != modal; modal = want; veil.visible = want != "" and want != "title"
	if g.playing: put("top", Panels.top(g), force); put("left", Panels.left(g), force); put("right", Panels.right(g) if want == "" else [], force); put("tray", Panels.tray(g) if want == "" else [], force); put("dock", Panels.dock(g), force)
	else: for n in ["top", "left", "right", "tray", "dock"]: put(n, [], force)
	if fresh: P.modal.box.add_theme_stylebox_override("panel", box(Color(0.03, 0.04, 0.06, 0.45), Color(0, 0, 0, 0), 28, 6) if want == "title" else box(Color(0.05, 0.065, 0.085, 0.97), BRASS.darkened(0.2), 28, 6))
	put("modal", Panels.modal(g, want), force or fresh); if fresh and want != "": _first_focus()

func _first_focus() -> void: # the first real choice, or Close when there is none, so the keyboard always has a place to start
	var L: Array = P.modal.box.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return not x.disabled); if L.is_empty(): return
	var best: Button = L[0]
	for x: Button in L: if x.get_meta("a", "") != "x": best = x; break
	best.grab_focus()

func _top(into: Container, r: Array) -> void: # stores on the left, the sky in the middle, time on the right
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 20); into.add_child(h)
	for q in r[1]:
		var c := HBoxContainer.new(); c.add_theme_constant_override("separation", 7); c.tooltip_text = q.tip; c.mouse_filter = Control.MOUSE_FILTER_STOP; c.add_child(Icon.new(q.k, TINT[q.k])); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", -4); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_child(label(q.n, INK, 21)); v.add_child(label(q.s, q.c, 14)); c.add_child(v); h.add_child(c)
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sp.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(sp); var d := VBoxContainer.new(); d.add_theme_constant_override("separation", -4); var l := label(r[2].day, INK, 21); l.add_theme_font_override("font", serif); d.add_child(l); d.add_child(label(r[2].clock, BAD if r[2].paused else DIM, 15)); h.add_child(d)
	var t := label(r[2].temp, r[2].col, 36); t.add_theme_font_override("font", serif); h.add_child(t); var f := Forecast.new(); f.pts = r[2].pts; f.days = r[2].days; f.font = root.theme.default_font; h.add_child(f)
	var bt := HBoxContainer.new(); bt.size_flags_vertical = Control.SIZE_SHRINK_CENTER; bt.add_theme_constant_override("separation", 5); for x in r[3]: bt.add_child(_button(x))
	h.add_child(bt)
