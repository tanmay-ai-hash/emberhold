class_name Panels
extends RefCounted
## What each panel says, as plain rows for hud.gd to draw. Reads the state, never changes it.
static func n0(v: float) -> String:
	var s := str(int(floorf(v))); var o := ""; for i in s.length(): o += ("," if i and (s.length() - i) % 3 == 0 and s[i - 1] != "-" else "") + s[i]
	return o
static func sg(v: float) -> String: return ("+" if v >= 0.5 else ("−" if v <= -0.5 else "")) + n0(absf(roundf(v)))
static func res(r: String) -> String: return Sim.D.RES[r].to_lower()
static func cost(S: Dictionary, c: Dictionary) -> Array: # [text, colour]
	var t: Array = c.keys().filter(func(r: String) -> bool: return c[r] > 0).map(func(r: String) -> String: return "%d %s" % [c[r], ("hearts" if c[r] > 1 else "heart") if r == "hearts" else res(r)]); return [", ".join(t), Hud.DIM if Sim.can(S, c) else Hud.BAD]
static func flows(S: Dictionary) -> Dictionary: # expected change over the next day as things stand
	var C := Sim.crews(S); var f := { coal = -24.0 * (Sim.coal_use(S) if S.kiln.on else 0.0), wood = 0.0, steel = 0.0, raw = 0.0, meals = 0.0, hearts = 0.0 }; var cook := 0.0; for p in S.p: f.meals -= int(p.away == 0)
	for o in S.nodes + S.b:
		if not o.get("done", true) or (not o.has("type") and o.want == 0): continue
		var h := 24.0 if o.get("ox", 0) or o.get("shift", 0) == 2 else (14.0 if o.get("shift", 0) == 1 else 10.0); var r := Sim.rate_of(S, o, C); cook += r.get("cook", 0.0) * h; r.erase("cook"); for k in r: f[k] += r[k] * h
		if o.get("type", "") == "lodge" and C.has("b%d" % o.id) and Sim.outside(S) > -55: f.raw += Sim.trap_yield(S) * C["b%d" % o.id].fit / 10.0
	for s in S.out: if S.out[s].left <= 0 and not S.out[s].back: f[Sim.D.SITES[s].out.res] += Sim.D.SITES[s].out.amt
	var used := minf(cook, S.res.raw + maxf(0, f.raw)); f.raw -= used; f.meals += used * Sim.meals_per(S); return f
static func top(g: Game) -> Array:
	var S := g.S; var D := Sim.D; var f := flows(S); var R := []; var T := Sim.outside(S); var h := Sim.hour(S)
	for r in D.RES: var full: bool = r != "hearts" and S.res[r] >= Sim.cap(S, r) - 1; R.append({ k = r, n = n0(S.res[r]), s = "full" if full else ("hearts" if r == "hearts" and f[r] == 0 else sg(f[r]) + "/day"), c = Hud.BAD if not full and f[r] < -0.5 and S.res[r] < -f[r] * 1.2 else Hud.DIM, tip = "%s. The stores hold %s.\nThe small figure is the expected change in a day." % [D.RES[r], n0(Sim.cap(S, r))] })
	var w := 0; var e := 0; for p in S.p: if Sim.idle(p): w += int(p.k == "w"); e += int(p.k == "e")
	R.append({ k = "people", n = str(S.p.size()), s = "%dw %de free" % [w, e], c = Hud.DIM, tip = "Everyone alive, and how many healthy workers and engineers have no job." })
	var t := Sim.time(S); var span: float = maxf(48, D.END_HOUR - t) if S.flags.has("mast") else 72.0; var pts := []; for i in 25: var x := t + span * i / 24.0; pts.append(Sim.temp_at(S, floorf(x / 24) * 24 + 12 + fmod(x, 24) * 0.01))
	var d := Sim.day(S); var sky := { day = "Before dawn, day 21" if d > D.LAST_DAY else "Day %d of %d" % [d, D.LAST_DAY], clock = "%02d:00  %s" % [int(h), "Paused" if g.speed == 0 else ("work hours" if h >= 8 and h < 18 else "off shift")], paused = g.speed == 0, temp = "%d°" % T, col = Color.html(D.BANDS[Sim.band(T + 10)].c), pts = pts, days = roundi(span / 24) }
	return [["top", R, sky, [g.hud.b("sp:0", "Pause", { on = g.speed == 0, tip = "Space" }), g.hud.b("sp:1", "1×", { on = g.speed == 1, tip = "1" }), g.hud.b("sp:2", "2×", { on = g.speed == 2, tip = "2" }), g.hud.b("sp:4", "4×", { on = g.speed == 4, tip = "3" }), g.hud.b("open:menu", "Menu")]]]

static func steps(S: Dictionary) -> Array:
	var N := func(kind: String) -> bool: return S.nodes.any(func(n: Dictionary) -> bool: return n.kind == kind and n.want > 0)
	var B := func(types: Array) -> bool: return S.b.any(func(b: Dictionary) -> bool: return b.type in types)
	var dn := func(t: String) -> bool: return not Sim.done(S, t).is_empty()
	var L := [["The clock is paused. Give orders, then press Space", S.k > 72], ["Click a coal heap and send workers to it", N.call("coal") or B.call(["drill", "mine", "gather"])], ["Send workers to the timber and scrap piles", N.call("wood") or B.call(["saw"])], ["Build Canvas Lodges until everyone has a bed", S.p.all(func(p: Dictionary) -> bool: return p.h or p.away or p.bed)], ["Build a Cookhouse", dn.call("cook")], ["Build Trappers' Lodges for raw food", dn.call("lodge")], ["Sign a law", not S.laws.is_empty()], ["Build a Drafting Shop and start research", S.rs2 != null or not S.tech.is_empty()], ["Build a Medic Post", dn.call("medic") or dn.call("infirm")], ["Research and build a Seam Drill", dn.call("drill") or dn.call("mine")], ["Research Pathfinders and explore the Frontier", S.sites.convoy.done], ["Bring home an automaton from Heron Lock", S.flags.has("ox")], ["Set up a Caravan Yard outpost", S.flags.has("outpost") or S.flags.has("recall")], ["Stockpile coal, meals and better homes for the Hollow Night", S.flags.has("recall")], ["Keep the Furnace burning until dawn on day 21", not S.flags.has("recall")]]
	return L.filter(func(x: Array) -> bool: return not x[1]).slice(0, 3).map(func(x: Array) -> String: return x[0])
static func alerts(S: Dictionary) -> Array:
	var L := []; var use := Sim.coal_use(S); var none := 0; var sick := 0; var grave := 0; var nobed := 0; var hungry := 0; var t := Sim.time(S)
	for p in S.p: if p.away == 0: none += int(p.h == 0 and p.bed == 0); sick += int(p.s > 0); grave += int(p.s == 2); nobed += int(p.s > 0 and p.bed == 0); hungry += int(p.f > 34)
	if not S.kiln.lit: L.append(["The Furnace is out", 1])
	elif use > 0 and S.res.coal / use < 24: L.append(["Coal for %d hours" % int(S.res.coal / use), 1])
	if none: L.append(["%d without a bed" % none, 1])
	if hungry: L.append(["%d going hungry" % hungry, 1])
	if sick: L.append(["%d ill, %d gravely%s" % [sick, grave, ", %d untreated" % nobed if nobed else ""], int(nobed > 0)])
	if S.kiln.stress > 60: L.append(["Furnace strain %d%%" % roundi(S.kiln.stress), 1])
	if S.kiln.crack > 0: L.append(["Furnace weakened for %d hours" % ceili(S.kiln.crack), 1])
	for k in S.ult: L.append(["%s within %d hours" % ["Restore hope" if k == "hope" else "Calm the city", maxi(0, ceili(S.ult[k] - t))], 1])
	for q in S.promises: L.append(["Promised: %s, %d hours left" % [Story.T.promises[q.id], ceili(q.by - t)], 0])
	if S.rs2 != null: L.append(["Researching %s: %d%%" % [Sim.D.T[S.rs2.id].n, int(100 - S.rs2.left / Sim.D.T[S.rs2.id].hrs * 100)], 0])
	if Sim.ox_free(S) > 0: L.append(["%d automaton%s free" % [Sim.ox_free(S), "" if Sim.ox_free(S) == 1 else "s"], 0])
	return L
static func left(g: Game) -> Array:
	var S := g.S; var o := [["bar", "Hope", S.hope, Hud.ICE, 300.0], ["bar", "Unrest", S.disc, Color(0.93, 0.48, 0.40), 300.0], ["btns", [g.hud.b("open:mood", "What moves these", { size = 15 })]]]
	for a in alerts(S): o.append(["p", a[0], Hud.BAD if a[1] else Hud.INK, 300.0, 17])
	o.append(["h", "Next steps"]); for s in steps(S): o.append(["p", "• " + s, Hud.INK, 300.0, 16])
	if S.log.size(): o.append(["h", "News"]); for i in mini(5, S.log.size()): var l: Dictionary = S.log[-1 - i]; o.append(["p", l.text, Hud.BAD if l.tone == "bad" else (Hud.GOOD if l.tone == "good" else Hud.DIM), 300.0, 15])
	return o
static func dock(g: Game) -> Array:
	var S := g.S; var law: bool = Sim.time(S) >= S.lawAt and Sim.D.L.keys().any(func(l: String) -> bool: return Sim.law_state(S, l) == "open"); var idle: bool = not Sim.done(S, "shop").is_empty() and S.rs2 == null
	return [["btns", [g.hud.b("build", "Build", { on = g.tray, tip = "B", size = 20 }), g.hud.b("furnace", "Furnace", { on = g.sel.get("k", "") == "f", tip = "K", size = 20 }), g.hud.b("open:law", "Laws", { dot = law, tip = "L", size = 20 }), g.hud.b("open:tech", "Research", { dot = idle, tip = "R", size = 20 }), g.hud.b("open:map", "Frontier", { dot = S.teams.any(func(t: Dictionary) -> bool: return t.to == ""), tip = "F", size = 20 }), g.hud.b("heat", "Warmth", { on = g.town.heat, tip = "H: colour the ground by temperature", size = 20 })]]]
static func tray(g: Game) -> Array:
	if not g.tray: return []
	var S := g.S; var D := Sim.D; var items := []
	for t in D.B:
		var d: Dictionary = D.B[t]; if d.cat != g.cat: continue
		var a := Sim.avail(S, t); var c := cost(S, d.cost); items.append({ a = "put:" + t, t = d.n, on = g.town.placing == t, off = not a.ok, tip = d.d, lines = [c if a.ok else [a.msg, Hud.DIM]] })
	var o := [["btns", D.CATS.map(func(c: String) -> Dictionary: return g.hud.b("cat:" + c, c, { on = c == g.cat }))], ["cards", 5, 214.0, items]]
	if g.town.placing != "": o.append(["p", D.B[g.town.placing].d + " Click a marked plot to build. Right-click to stop.", Hud.DIM, 1080.0, 16])
	return o

static func warmth(T: float) -> Array: var q: Dictionary = Sim.D.BANDS[Sim.band(T)]; return ["p", "%s, %d°" % [q.n, roundi(T)], Color.html(q.c).lightened(0.15)]
static func crew(g: Game, o: Dictionary, C: Dictionary) -> Array:
	var S := g.S; var c: Dictionary = C.get(Sim.ref(o), { all = 0, fit = 0 }); var eng: bool = o.has("type") and Sim.D.B[o.type].get("role", "") == "e"; var R := [["row", "%s  %d of %d" % ["Engineers" if eng else "Crew", c.fit, Sim.slots(o)], [g.hud.b("w:0", "None"), g.hud.b("w:-", "−", { tip = "Fewer. Hold Shift for five" }), g.hud.b("w:+", "+", { tip = "More. Hold Shift for five" }), g.hud.b("w:max", "Full")]]]
	if c.all > c.fit: R.append(["p", "%d of them ill." % (c.all - c.fit), Hud.BAD])
	if o.want > c.all: R.append(["p", "Short of %d free %s." % [o.want - c.all, "engineers" if eng else "people"], Hud.BAD])
	return R
static func right(g: Game) -> Array:
	if g.sel.is_empty(): return []
	var S := g.S; var D := Sim.D; var C := Sim.crews(S); var B: Callable = g.hud.b
	if g.sel.k == "f":
		var K: Dictionary = S.kiln; var use := Sim.coal_use(S); var lv := func(cur: int, n: String) -> Array: return [1, 2, 3, 4].map(func(v: int) -> Dictionary: return B.call("%s:%d" % [n, v], str(v), { on = cur == v, off = v > 1 and not S.tech.has("%s%d" % [n, v]), tip = "Needs research" if v > 1 and not S.tech.has("%s%d" % [n, v]) else "" }))
		return [["title", "The Furnace", "close"], ["p", "Burning %.1f coal an hour. The store lasts %s." % [use, "%.1f days" % (S.res.coal / use / 24) if use > 0 else "for ever"] if K.lit else "Dark and cold.", Hud.INK if K.lit else Hud.BAD], ["row", "Fire", [B.call("fire", "Lit" if K.on else "Out", { on = K.on })]], ["row", "Power  +%d°" % Sim.furnace_heat(S), lv.call(K.power, "p")], ["row", "Reach  %d m" % (D.KILN.radius[K.range] * Plots.STEP + Plots.SQUARE), lv.call(K.range, "r")], ["row", "Overdrive  +10°, 30% more coal", [B.call("over", "On" if K.over else "Off", { on = K.over })]], ["bar", "Strain", K.stress, Hud.BAD if K.stress > 60 else Hud.BRASS, 368.0], ["p", "At 100 the Furnace cracks: six are burned and it runs weaker for a day.", Hud.DIM, 370.0, 16]]
	var o: Dictionary = g.thing(); var R := []
	if not o.has("type"):
		var i: Dictionary = D.NODE_INFO[o.kind]; R = [["title", i.n, "close"], ["p", i.d, Hud.DIM, 370.0, 16]]; if not i.has("res"): return R
		R.append(["p", "%s %s left." % [n0(o.amt), res(i.res)]]); R.append(warmth(Sim.warmth(S, o))); R.append_array(crew(g, o, C)); R.append(["p", "About %d %s a day." % [roundi(Sim.rate_of(S, o, C).get(i.res, 0.0) * 10), res(i.res)], Hud.DIM]); return R
	var d: Dictionary = D.B[o.type]; R = [["title", d.n, "close"], ["p", d.d, Hud.DIM, 370.0, 16]]
	if not o.done: R.append(["bar", "Under construction, percent", o.prog / o.need * 100, Hud.BRASS, 368.0]); R.append(["p", "Free hands build by day. Everyone helps after work.", Hud.DIM, 370.0, 16])
	else:
		if d.has("cap") or d.has("slots"): R.append(warmth(Sim.warmth(S, o))); if not Sim.heated(S, o.q, o.r): R.append(["p", "Outside the Furnace's reach.", Hud.BAD, 370.0, 16])
		if d.has("cap"): R.append(["p", "%d of %d beds taken." % [S.p.filter(func(p: Dictionary) -> bool: return p.h == o.id).size(), d.cap]])
		if d.has("beds"): var u: Array = S.p.filter(func(p: Dictionary) -> bool: return p.bed == o.id); var gr := u.filter(func(p: Dictionary) -> bool: return p.s == 2).size(); R.append(["p", "%d of %d patients%s. Care %d%%." % [u.size(), Sim.beds(S, o), ", %d gravely ill" % gr if gr else "", roundi(o.get("eff", 0.0) * 100)]])
		if d.has("slots") and not o.ox: R.append_array(crew(g, o, C))
		var r := Sim.rate_of(S, o, C); for k in r: R.append(["p", "Cooks up to %d raw food a day." % roundi(r[k] * 10) if k == "cook" else "About %d %s a day." % [roundi(r[k] * (24 if o.ox or o.shift == 2 else (14 if o.shift == 1 else 10))), res(k)], Hud.DIM])
		if o.type == "lodge": R.append(["p", "A full crew brings back about %d raw food each evening." % roundi(Sim.trap_yield(S)), Hud.DIM])
		if d.has("slots") and not d.has("beds") and not o.ox and S.laws.has("longshift"): var L := [B.call("sh:0", "10h", { on = o.shift == 0 }), B.call("sh:1", "14h", { on = o.shift == 1 })]; R.append(["row", "Shift", L]); if S.laws.has("allhours"): L.append(B.call("sh:2", "24h", { on = o.shift == 2 }))
		if d.has("slots") and not d.has("noheat"): R.append(["row", "Heater  +20°", [B.call("heater", "On" if o.heater else "Off", { on = o.heater, off = not S.tech.has("heater"), tip = "" if S.tech.has("heater") else "Needs research: Stove Pipes" })]])
		if d.has("ox") and S.oxen: R.append(["row", "Automaton  %d free" % Sim.ox_free(S), [B.call("ox", "Send away" if o.ox else "Put to work", { on = o.ox > 0 })]])
		if o.type == "post": R.append(["row", "Steam", [B.call("post", "On" if o.on else "Off", { on = o.on })]])
		if o.type == "foundry" and S.oxJob != null: R.append(["bar", "Building an automaton, percent", 100 - S.oxJob.left / D.OX.hrs * 100, Hud.BRASS, 368.0])
		elif o.type == "foundry": var c := cost(S, D.OX.cost); R.append(["row", c[0], [B.call("mkox", "Build one", { main = true })], c[1]])
		if o.type in ["scouts", "yard"]: R.append(["btns", [B.call("open:map", "Open the Frontier", { main = true })]])
		if o.type == "shop": R.append(["btns", [B.call("open:tech", "Open research", { main = true })]])
		if o.has("upTo"): R.append(["bar", "Becoming a %s, percent" % D.B[o.upTo].n, o.prog / o.need * 100, Hud.BRASS, 368.0])
		elif d.has("up"): var a := Sim.avail(S, d.up); var c := cost(S, D.B[d.up].cost); R.append(["p", c[0] if a.ok else a.msg, c[1] if a.ok else Hud.DIM, 370.0, 16]); R.append(["btns", [B.call("up", "Make it a %s" % D.B[d.up].n, { off = not a.ok })]])
	R.append(["btns", [B.call("raze", "Demolish" if o.done else "Cancel", { size = 15, tip = "Returns half the materials, and any heart" if o.done else "Returns all the materials" })]]); return R

# ---------- full screens ----------
static func modal(g: Game, n: String) -> Array:
	if n == "": return []
	var S := g.S; var D := Sim.D; var B: Callable = g.hud.b
	match n:
		"title":
			var L := []; if g.has_save(): L.append(B.call("load", "Continue", { main = true, size = 24, w = 220 }))
			L.append(B.call("new", "New city", { main = L.is_empty(), size = 24, w = 220 })); L.append(B.call("open:help", "How to survive", { size = 24, w = 220 })); L.append(B.call("quit", "Quit", { size = 24, w = 120 })); return [["title", "Emberhold", "", 76], ["p", "Eighty people, one fire, and twenty days until the Hollow Night.", Hud.INK, 560.0, 23], ["gap", 10], ["btns", L]]
		"event":
			var e := Story.current(S); var o := [["title", e.title, "", 34]]; for p in e.text.split("\n\n"): o.append(["p", p, Hud.INK, 720.0, 20])
			var C := []; for i in e.ch.size(): C.append({ a = "ch:%d" % i, t = e.ch[i].l, lines = [[e.ch[i].h, Hud.BRASS]] if e.ch[i].h != "" else [] })
			o.append(["gap", 6]); o.append(["cards", 1, 720.0, C]); return o
		"end":
			var w: bool = S.over.win; var d: int = S.stats.dead; var line := ("Every name you wrote down on the first day is still being answered." if d == 0 else ("The wind stopped just before dawn. People came out and stood about, not sure what to do with quiet." if d < 15 else "The wind stopped. It took a long time for anyone to open a door.")) if w else "The fire at the bottom of the gorge went out, and the snow came down to see what had been there."
			var o := [["title", "The city held" if w else "The city fell", "", 46]]; if S.over.reason != "": o.append(["p", S.over.reason, Hud.BAD, 720.0, 21])
			o.append(["p", line, Hud.INK, 720.0, 21]); for q in [["Reached", "Day %d" % mini(21, Sim.day(S))], ["Living", str(S.p.size())], ["Dead", str(d)], ["Coal mined", n0(S.stats.mined)], ["Technologies", str(S.tech.size())], ["Hope and unrest", "%d and %d" % [roundi(S.hope), roundi(S.disc)]], ["Laws signed", ", ".join(S.laws.keys().map(func(l: String) -> String: return D.L[l].n)) if S.laws.size() else "None"]]: o.append(["p", "%s:  %s" % q, Hud.DIM, 720.0, 18])
			o.append(["btns", [B.call("new", "Begin again", { main = true, size = 21 }), B.call("title", "Title screen", { size = 21 })]]); return o
		"law":
			var wait := ceili(S.lawAt - Sim.time(S)); var col := func(b: String, w: float, c: int) -> Array:
				return [["h", b], ["cards", c, w, D.L.keys().filter(func(l: String) -> bool: return D.L[l].b == b).map(func(id: String) -> Dictionary:
					var L: Dictionary = D.L[id]; var st := Sim.law_state(S, id); var why: String = { signed = "Signed", closed = "Ruled out by %s" % D.L[L.x].n if L.has("x") else "", locked = "Needs %s" % D.L[L.req].n if L.has("req") else "", later = "From day %d" % L.get("day", 0), open = "" }[st]
					var ln := [[L.d, Hud.DIM], [L.e, Hud.INK if st != "closed" else Hud.DIM]]; if why != "": ln.append([why, Hud.BRASS])
					return { a = "law:" + id, t = L.n, on = st == "signed", off = st != "open" or wait > 0, lines = ln })]]
			return [["title", "The Book of Laws", "x", 32], ["p", "The next law can be signed in %d hours." % wait if wait > 0 else "You may sign one law now. It cannot be undone.", Hud.DIM, 900.0], ["scroll", Vector2(1330, 690), [["cols", [col.call("Survival", 290.0, 3), col.call("Covenant", 340.0, 1)]]]]]
		"tech":
			var k: int = S.tech.size(); var nxt := -1; for i in D.TIER_NEED.size(): if nxt < 0 and D.TIER_NEED[i] > k: nxt = i
			var rate := Sim.lab_rate(S); var info := ("Working at %d%% speed%s. " % [roundi(rate * 100), "" if rate > 0 else " (off shift)"] if Sim.done(S, "shop").size() else "Build a Drafting Shop to begin. ") + "%d known%s." % [k, ", tier %d opens at %d" % [nxt, D.TIER_NEED[nxt]] if nxt > 0 else ""]; var cols := []
			for c in D.TCATS: cols.append([["h", c], ["cards", 1, 300.0, D.T.keys().filter(func(t: String) -> bool: return D.T[t].cat == c).map(func(id: String) -> Dictionary:
				var T: Dictionary = D.T[id]; var st := Sim.tech_state(S, id); var now: bool = S.rs2 != null and S.rs2.id == id; var ln := [[T.d, Hud.DIM]]
				if now: ln.append(["In progress: %d%%" % int(100 - S.rs2.left / T.hrs * 100), Hud.BRASS])
				elif st == "open": ln.append(cost(S, T.cost))
				elif st != "known": ln.append([{ tier = "Tier %d: needs %d technologies" % [T.tier, D.TIER_NEED[int(T.tier)]], locked = "Needs %s" % D.T[T.req].n if T.has("req") else "", ox = "Recover an automaton first" }[st], Hud.DIM])
				return { a = "tech:" + id, t = T.n, on = st == "known" or now, off = st != "open" or S.rs2 != null, lines = ln })]])
			return [["title", "Research", "x", 32], ["p", info, Hud.DIM, 1200.0], ["scroll", Vector2(1310, 700), [["cols", cols]]]]
		"map": return [["title", "The Frontier", "x", 32], ["p", "Teams must bring goods home before the city can use them.", Hud.DIM, 900.0], ["cols", [[["chart"]], frontier(g)]]]
		"mood":
			var F := Sim.factors(S); var col := func(name: String, v: float, A: Array) -> Array:
				var o := [["h", "%s %d" % [name, roundi(v)]]]; A.sort_custom(func(a: Array, b: Array) -> bool: return absf(a[1]) > absf(b[1])); for x in A: o.append(["row", x[0], [], Hud.INK]); o[-1] = ["p", "%s   %s" % [sg(x[1]), x[0]], Hud.INK, 380.0]
				o.append(["p", "Heading towards %d" % roundi(Sim.total(A)), Hud.BRASS, 380.0, 20]); return o
			return [["title", "The mood of the city", "x", 32], ["p", "Hope and unrest drift towards the total of their causes over about a day.", Hud.DIM, 800.0], ["cols", [col.call("Hope", S.hope, F.hope), col.call("Unrest", S.disc, F.disc)]]]
		"help":
			var o := [["title", "How to survive", "x", 32]]; for p in ["You have twenty days. The Hollow Night arrives on day 18 and is at its worst on day 20. Be standing at dawn on day 21.", "Heat is everything. A building's warmth is the outside temperature, plus the Furnace if it is in reach, plus its walls and heater. Cold homes and workplaces make people ill. Press Warmth to see it on the ground.", "Coal feeds the Furnace day and night, and burns faster at higher power and reach. Surface heaps run out. Seam Drills and Deep Mines do not.", "Trappers bring raw food, a Cookhouse turns it into meals, and everyone eats once a day.", "The sick need beds and engineers. The gravely ill need an Infirmary, or a hard law.", "Pressure hearts are rare. Deep Mines, Infirmaries, Glasshouses and automatons each need one. Look for more in the Frontier.", "Keys: Space pauses. 1, 2 and 3 set the speed. B build, K Furnace, L laws, R research, F Frontier, H warmth, M sound, Esc closes. WASD moves, Q and E or right-drag turn, the wheel zooms."]: o.append(["p", p, Hud.INK, 820.0, 19])
			return o
		"menu":
			return [["title", "Emberhold", "x", 34], ["cards", 1, 440.0, [{ a = "save", t = "Save", lines = [["The game also saves itself every morning.", Hud.DIM]] }, { a = "open:help", t = "How to survive" }, { a = "sound", t = "Sound: %s" % ("off" if AudioServer.is_bus_mute(0) else "on") }, { a = "title", t = "Leave for the title screen", lines = [["Saves first.", Hud.DIM]] }]]]
	return []
static func frontier(g: Game) -> Array:
	var S := g.S; var D := Sim.D; var B: Callable = g.hud.b; var o := []; var yards := Sim.done(S, "yard").size()
	if g.site != "":
		var d: Dictionary = D.SITES[g.site]; var st: Dictionary = S.sites[g.site]; o.append(["h", d.n]); o.append(["p", d.d, Hud.INK, 400.0]); if st.done: o.append(["p", "Explored.", Hud.GOOD, 400.0])
		for i in S.teams.size(): var t: Dictionary = S.teams[i]; if t.to == "" and t.at != g.site and not st.done: o.append(["btns", [B.call("send:%d:%s" % [t.id, g.site], "Send team %d (%d hours)" % [i + 1, ceili(Sim.travel(S, t.at, g.site))], { main = true })]])
		if d.has("out") and st.done:
			if S.out.has(g.site): var q: Dictionary = S.out[g.site]; o.append(["p", "Crew returning, %d hours." % ceili(q.left) if q.back else ("Crew arrives in %d hours." % ceili(q.left) if q.left > 0 else "Outpost working: %s." % d.out.n), Hud.INK, 400.0]); if not q.back: o.append(["btns", [B.call("recall:" + g.site, "Recall the crew")]])
			if not S.out.has(g.site): o.append(["p", "Can hold an outpost: %s. It uses a Caravan Yard (%d free) and ten people." % [d.out.n, maxi(0, yards - S.out.size())], Hud.INK, 400.0]); o.append(["btns", [B.call("outpost:" + g.site, "Send a crew", { main = true, off = yards <= S.out.size() })]])
	else: o.append(["p", "Choose a place on the chart.", Hud.DIM, 400.0])
	o.append(["h", "Pathfinders"]); for i in S.teams.size():
		var t: Dictionary = S.teams[i]; var L := ", ".join(t.loot.keys().map(func(r: String) -> String: return "%d %s" % [t.loot[r], res(r)])); var at: String = "heading for %s, %d hours" % ["home" if t.to == "home" else D.SITES[t.to].n, ceili(t.left)] if t.to != "" else ("ready at home" if t.at == "home" else "waiting at %s" % D.SITES[t.at].n)
		o.append(["p", "Team %d: %s.%s" % [i + 1, at, " Carrying %s." % L if L else ""], Hud.INK, 400.0]); if t.to == "" and t.at != "home": o.append(["btns", [B.call("send:%d:home" % t.id, "Call home")]])
	var mt := Sim.max_teams(S); if S.teams.is_empty(): o.append(["p", "No teams yet.", Hud.DIM, 400.0])
	if S.teams.size() < mt: o.append(["btns", [B.call("team", "Raise a team of five", { main = true })]])
	elif mt == 0: o.append(["p", "Research Pathfinders, then build a Pathfinder Station.", Hud.DIM, 400.0])
	return o
