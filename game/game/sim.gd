class_name Sim
extends RefCounted
## The 20-day game itself: no drawing, no input. A faithful port of js/sim.js, checked against it by tests/parity.gd.
## S, the state, is plain dictionaries, arrays and numbers, so it can be saved whole. One tick is a tenth of a game hour.
const DT := 0.1
static var D: Dictionary = {}
static var map: Dictionary = {} ## tiles { "q,r": { q, r, floor, kiln } }, nodes [..], dist Callable(q, r, q2, r2)

static func load_rules() -> void:
	if D.is_empty(): D = JSON.parse_string(FileAccess.get_file_as_string("res://data/rules.json"))
static func key(q: int, r: int) -> String: return "%d,%d" % [q, r]
static func hex_dist(q: float, r: float, q2 := 0.0, r2 := 0.0) -> float: var a := q - q2; var b := r - r2; return (absf(a) + absf(b) + absf(a + b)) / 2.0
static func dist(q: int, r: int, q2 := 0, r2 := 0) -> float: return map.dist.call(q, r, q2, r2)
static func jround(v: float) -> float: return floorf(v + 0.5)
static func ssort(a: Array, less: Callable) -> Array: # stable, like JavaScript's sort. less(x, y) gives a number: below zero puts x first
	var w := []; for i in a.size(): w.append([a[i], i])
	w.sort_custom(func(x: Array, y: Array) -> bool: var c: float = less.call(x[0], y[0]); return c < 0 if c != 0 else x[1] < y[1]); return w.map(func(x: Array) -> Variant: return x[0])

# ---------- helpers ----------
static func imul(a: int, b: int) -> int: return ((a & 0xffffffff) * (b & 0xffffffff)) & 0xffffffff
static func rnd(S: Dictionary) -> float: # mulberry32
	S.rs = (S.rs + 0x6d2b79f5) & 0xffffffff; var s: int = S.rs; var t := imul(s ^ (s >> 15), 1 | s); t = ((t + imul(t ^ (t >> 7), 61 | t)) & 0xffffffff) ^ t; return ((t ^ (t >> 14)) & 0xffffffff) / 4294967296.0
static func time(S: Dictionary) -> float: return S.k * DT
static func day(S: Dictionary) -> int: return int(S.k) / 240 + 1
static func hour(S: Dictionary) -> float: return (int(S.k) % 240) * DT
static func bld(S: Dictionary, id: int) -> Variant:
	for b in S.b: if b.id == id: return b
	return null
static func done(S: Dictionary, type: String) -> Array: return S.b.filter(func(b: Dictionary) -> bool: return b.done and b.type == type)
static func say(S: Dictionary, text: String, tone := "") -> void: S.log.append({ t = S.k, text = text, tone = tone }); S.said += 1; if S.log.size() > 80: S.log.pop_front()
static func can(S: Dictionary, cost: Dictionary) -> bool:
	for r in cost: if S.res[r] < cost[r]: return false
	return true
static func pay(S: Dictionary, cost: Dictionary) -> void: for r in cost: S.res[r] -= cost[r]
static func gain(S: Dictionary, r: String, n: float) -> void: S.res[r] = clampf(S.res[r] + n, 0.0, maxf(cap(S, r), S.res[r]))
static func cap(S: Dictionary, r: String) -> float:
	if r == "hearts": return 99.0
	return D.START.caps[r] + done(S, "depot").size() * (1.5 if S.tech.has("depotx") else 1.0) * (1200.0 if r == "coal" else 250.0)
static func mood(S: Dictionary, h: float, d := 0.0) -> void: S.hope = clampf(S.hope + h, 0, 100); S.disc = clampf(S.disc + d, 0, 100)
static func lack(S: Dictionary, cost: Dictionary) -> String: return " and ".join(cost.keys().filter(func(r: String) -> bool: return S.res[r] < cost[r]).map(func(r: String) -> String: return D.RES[r].to_lower()))
static func no(msg: String) -> Dictionary: return { ok = false, msg = msg }
static func yes() -> Dictionary: return { ok = true, msg = "" }
static func low(id: String) -> String: return D.NODE_INFO[id].n.to_lower()

static func add_people(S: Dictionary, w: int, e: int, c: int, sick := 0) -> Array:
	var fresh := []
	for q in [["w", w], ["e", e], ["c", c]]: for i in q[1]:
		var p := { i = S.nid, k = q[0], h = 0, j = "", s = 0, tr = 0.0, bed = 0, f = 0, amp = 0, away = 0, n = "" }; S.nid += 1
		p.f = int(rnd(S) * 16); p.n = D.FIRST[int(rnd(S) * D.FIRST.size())]; p.n += " " + D.LAST[int(rnd(S) * D.LAST.size())]; S.p.append(p); fresh.append(p)
	for i in sick: if fresh.size() > 0: var p: Dictionary = fresh[int(rnd(S) * fresh.size())]; p.s = 2 if rnd(S) < 0.25 else 1
	return fresh

static func new_game(sd: int) -> Dictionary:
	load_rules(); var res := {}; for r in D.START.res: res[r] = float(D.START.res[r])
	var S := { v = 1, seed = sd, rs = sd & 0xffffffff, k = 70, nid = 1, res = res, kiln = { on = true, lit = true, power = 1, range = 1, over = false, stress = 0.0, crack = 0.0 }, b = [], nodes = map.nodes.map(func(n: Dictionary) -> Dictionary: return n.duplicate()), p = [], laws = {}, lawAt = 0.0, tech = {}, rs2 = null,
		hope = 55.0, disc = 12.0, oxen = 0, oxJob = null, flags = {}, teams = [], sites = {}, out = {}, arrive = [], log = [], said = 0, deaths = [], queue = [], promises = [], stats = { dead = 0, mined = 0.0, meals = 0 }, ult = {}, over = null, ev = {} }
	for id in D.SITES: S.sites[id] = { seen = D.SITES[id].has("start"), done = false }
	add_people(S, int(D.START.workers), int(D.START.engineers), int(D.START.children)); S.queue.append({ id = "intro" }); return S

# ---------- temperature ----------
static func temp_at(S: Dictionary, t: float) -> float:
	var d := t / 24.0 + 1.0; var K: Array = D.TEMPS; var v: float = K[-1][1]
	for i in K.size() - 1: if d >= K[i][0] and d < K[i + 1][0]: v = K[i][1] + (K[i + 1][1] - K[i][1]) * (d - K[i][0]) / (K[i + 1][0] - K[i][0]); break
	var h := fmod(t, 24.0); return jround(v - (3.0 if h < 6 or h > 21 else 0.0))
static func outside(S: Dictionary) -> float: return temp_at(S, time(S))
static func band(T: float) -> int:
	for i in D.BANDS.size(): if T >= D.BANDS[i].min: return i
	return 5
static func furnace_power(S: Dictionary) -> int: return maxi(1, S.kiln.power - (1 if S.kiln.crack > 0 else 0))
static func furnace_heat(S: Dictionary) -> float: return furnace_power(S) * 10.0 + (10.0 if S.kiln.over else 0.0) if S.kiln.lit else 0.0
static func heated(S: Dictionary, q: int, r: int) -> bool:
	if not S.kiln.lit: return false
	if dist(q, r) <= D.KILN.radius[S.kiln.range]: return true
	for b in S.b: if b.type == "post" and b.done and b.on and dist(q, r, b.q, b.r) <= D.KILN.postRadius: return true
	return false
static func warmth(S: Dictionary, b: Dictionary, T := INF) -> float: # inside a building, or at a pile
	var t := (outside(S) if T == INF else T) + (furnace_heat(S) if heated(S, b.q, b.r) else 0.0); if not b.has("type"): return t
	var def: Dictionary = D.B[b.type]; t += def.ins * 10
	if def.has("cap") and S.tech.has("insul"): t += 10
	if b.heater and S.kiln.lit: t += 20
	return t
static func coal_use(S: Dictionary) -> float:
	var K: Dictionary = D.KILN; var c := 0.0
	if S.kiln.on:
		c = K.burn[S.kiln.power] * K.rangeCost[S.kiln.range] * (1.3 if S.kiln.over else 1.0); var posts := 0; var heat := 0
		for b in S.b: if b.done: posts += int(b.type == "post" and b.on); heat += int(b.heater)
		c += posts * K.postBurn * S.kiln.power * 0.7; c += heat * K.heaterBurn; if S.tech.has("eff"): c *= 0.8
	var ox := 0; for b in S.b: ox += int(b.ox > 0)
	return c + ox * K.oxBurn

# ---------- jobs ----------
static func ref(o: Dictionary) -> String: return ("b" if o.has("type") else "n") + str(o.id)
static func fit(p: Dictionary) -> bool: return p.s == 0 and p.amp == 0
static func idle(p: Dictionary) -> bool: return p.s == 0 and p.amp == 0 and p.j == ""
static func suits(S: Dictionary, p: Dictionary, o: Dictionary) -> bool:
	if p.k == "c": return S.laws.has("kidwork") and o.has("type") and D.B[o.type].has("kids")
	if o.has("type") and D.B[o.type].get("role", "") == "e": return p.k == "e"
	return true
static func slots(o: Dictionary) -> int: return int(D.B[o.type].get("slots", 0)) if o.has("type") else int(D.NODE_INFO[o.kind].get("slots", 0))
static func crews(S: Dictionary) -> Dictionary:
	var m := {}
	for p in S.p:
		if p.j == "": continue
		if not m.has(p.j): m[p.j] = { all = 0, fit = 0, kids = 0 }
		var c: Dictionary = m[p.j]; c.all += 1; c.fit += int(fit(p)); c.kids += int(p.k == "c")
	return m
static func fill(S: Dictionary, o: Dictionary) -> void:
	var id := ref(o); var mine: Array = S.p.filter(func(p: Dictionary) -> bool: return p.j == id); var n := mine.size()
	while n > o.want:
		var at := 0; for i in mine.size(): if mine[i].s > 0: at = i; break
		mine[at].j = ""; mine.remove_at(at); n -= 1
	if n < o.want:
		var def: Dictionary = D.B[o.type] if o.has("type") else {}; var order := ["e"] if def.get("role", "") == "e" else (["c", "w", "e"] if def.has("kids") else ["w", "e"])
		for k in order: for p in S.p:
			if n >= o.want: return
			if p.k == k and idle(p) and suits(S, p, o): p.j = id; n += 1
static func set_want(S: Dictionary, o: Dictionary, n: int) -> Dictionary:
	if o.get("ox", 0): return no("An automaton works here.")
	o.want = clampi(n, 0, slots(o)); fill(S, o); return yes()
static func on_shift(S: Dictionary, o: Dictionary, h := -1.0) -> bool:
	if h < 0: h = hour(S)
	if o.has("type") and (o.ox > 0 or o.shift == 2 or D.B[o.type].has("beds")): return true
	return h >= 6 and h < 20 if o.get("shift", 0) == 1 else h >= 8 and h < 18
static func eff_of(S: Dictionary, o: Dictionary, C: Dictionary) -> float:
	if o.has("type") and not o.done: return 0.0
	if o.get("ox", 0): return D.OX.eff * (1.35 if S.tech.has("oxx") else 1.0)
	if not C.has(ref(o)): return 0.0
	var c: Dictionary = C[ref(o)]; if c.fit == 0: return 0.0
	var e: float = (c.fit - c.kids * 0.3) / slots(o); e *= D.BANDS[band(warmth(S, o))].eff
	if S.laws.has("volunteers"): e *= 1.12
	if S.laws.has("quota"): e *= 1.2
	return e
static func piles_near(S: Dictionary, b: Dictionary) -> Array: return S.nodes.filter(func(n: Dictionary) -> bool: return n.amt > 0 and dist(n.q, n.r, b.q, b.r) <= 2)
static func rate_of(S: Dictionary, o: Dictionary, C: Dictionary) -> Dictionary: # per hour while on shift
	var e := eff_of(S, o, C); var out := {}; var t: Dictionary = S.tech; if e == 0: return out
	if not o.has("type"):
		if o.amt > 0: var i: Dictionary = D.NODE_INFO[o.kind]; out[i.res] = i.rate * i.slots * e * (1.25 if t.has("gatherx") else 1.0)
		return out
	var def: Dictionary = D.B[o.type]
	if o.type == "gather":
		var P := piles_near(S, o); for n in P: var i: Dictionary = D.NODE_INFO[n.kind]; out[i.res] = out.get(i.res, 0.0) + i.rate * 1.55 * 10 * e * (1.25 if t.has("gatherx") else 1.0) / P.size()
	elif def.has("make"):
		var v: float = def.make[1] * e
		if o.type in ["drill", "mine"] and t.has("drillx"): v *= 1.25
		if o.type in ["saw", "steelw"] and t.has("sawx"): v *= 1.3
		if o.type == "hothouse" and band(warmth(S, o)) >= 3: v = 0
		out[def.make[0]] = v
	elif o.type == "cook": out.cook = 13 * e
	return out
static func meals_per(S: Dictionary) -> float: return 2.5 if S.laws.has("soup") else (3.2 if S.laws.has("sawdust") else 2.0)
static func trap_yield(S: Dictionary) -> float: return 17 * (1.3 if S.tech.has("gear") else 1.0)
static func beds(S: Dictionary, b: Dictionary) -> int: return 9 if b.type == "medic" and S.laws.has("crowd") else int(D.B[b.type].get("beds", 0))

# ---------- commands ----------
static func node_at(S: Dictionary, q: int, r: int) -> Variant:
	for n in S.nodes: if n.q == q and n.r == r: return n
	return null
static func can_place(S: Dictionary, type: String, q: int, r: int) -> Dictionary:
	var def: Dictionary = D.B[type]; var t: Variant = map.tiles.get(key(q, r)); if t == null or not t.floor or t.kiln: return no("Nothing can be built there.")
	for b in S.b: if b.q == q and b.r == r: return no("That ground is taken.")
	var n: Variant = node_at(S, q, r)
	if def.has("on"): if n == null or n.kind != def.on: return no("Must stand on %s %s." % ["an" if low(def.on)[0] in "aeiou" else "a", low(def.on)])
	if not def.has("on") and n != null and (n.amt > 0 or n.max == 0): return no("A resource lies here.")
	return yes()
static func avail(S: Dictionary, type: String) -> Dictionary:
	var def: Dictionary = D.B[type]
	if def.has("tech") and not S.tech.has(def.tech): return no("Needs research: %s." % D.T[def.tech].n)
	if def.has("law") and not S.laws.has(def.law): return no("Needs law: %s." % D.L[def.law].n)
	if def.has("limit") and S.b.filter(func(b: Dictionary) -> bool: return b.type == type).size() >= def.limit: return no("No more of these can be built.")
	return yes()
static func build(S: Dictionary, type: String, q: int, r: int) -> Dictionary:
	var def: Dictionary = D.B[type]
	for c in [avail(S, type), can_place(S, type, q, r)]: if not c.ok: return c
	if not can(S, def.cost): return no("Not enough %s." % lack(S, def.cost))
	pay(S, def.cost); var b := { id = S.nid, type = type, q = q, r = r, prog = 0.0, need = float(def.hrs), done = false, want = 0, on = true, heater = false, shift = 0, ox = 0 }; S.nid += 1; S.b.append(b); return { ok = true, msg = "", b = b }
static func upgrade(S: Dictionary, b: Dictionary) -> Dictionary:
	var to: String = D.B[b.type].get("up", ""); if to == "" or not b.done: return no("Cannot be upgraded.")
	var a := avail(S, to); if not a.ok: return a
	if not can(S, D.B[to].cost): return no("Not enough %s." % lack(S, D.B[to].cost))
	pay(S, D.B[to].cost); b.upTo = to; b.prog = 0.0; b.need = float(D.B[to].hrs); return yes() # people keep living there meanwhile
static func demolish(S: Dictionary, b: Dictionary) -> Dictionary:
	for p in S.p:
		if p.h == b.id: p.h = 0
		if p.bed == b.id: p.bed = 0
		if p.j == ref(b): p.j = ""
	b.ox = 0
	if b.has("upTo"): var u: Dictionary = D.B[b.upTo].cost; for r in u: gain(S, r, u[r])
	var c: Dictionary = D.B[b.type].cost; for r in c: gain(S, r, c[r] if r == "hearts" else floorf(c[r] * (0.5 if b.done else 1.0)))
	if b.type == "foundry" and S.oxJob != null: for r in D.OX.cost: gain(S, r, D.OX.cost[r])
	if b.type == "foundry": S.oxJob = null
	S.b.erase(b); return yes()
static func ox_free(S: Dictionary) -> int: return S.oxen - S.b.filter(func(b: Dictionary) -> bool: return b.ox > 0).size()
static func set_ox(S: Dictionary, b: Dictionary, on: bool) -> Dictionary:
	if not D.B[b.type].has("ox") or not b.done: return no("An automaton cannot work here.")
	if on and not b.ox:
		if ox_free(S) < 1: return no("No automaton is free.")
		set_want(S, b, 0); b.ox = 1
	if not on: b.ox = 0
	return yes()
static func build_ox(S: Dictionary) -> Dictionary:
	if done(S, "foundry").is_empty(): return no("Needs an Automaton Works.")
	if S.oxJob != null: return no("The works is busy.")
	if not can(S, D.OX.cost): return no("Not enough %s." % lack(S, D.OX.cost))
	pay(S, D.OX.cost); S.oxJob = { left = float(D.OX.hrs) }; return yes()
static func set_furnace(S: Dictionary, o: Dictionary) -> Dictionary:
	var K: Dictionary = S.kiln; if o.has("on"): K.on = o.on
	if o.has("power"):
		if o.power > 1 and not S.tech.has("p%d" % o.power): return no("Needs research.")
		K.power = o.power
	if o.has("range"):
		if o.range > 1 and not S.tech.has("r%d" % o.range): return no("Needs research.")
		K.range = o.range
	if o.has("over"):
		if o.over and K.crack > 0: return no("The Furnace is cracked.")
		K.over = o.over
	K.lit = K.on and S.res.coal > 0; return yes()
static func law_state(S: Dictionary, id: String) -> String:
	var L: Dictionary = D.L[id]; if S.laws.has(id): return "signed"
	if L.has("x") and S.laws.has(L.x): return "closed"
	if L.has("day") and day(S) < L.day: return "later"
	if L.has("req") and not S.laws.has(L.req): return "locked"
	return "open"
static func sign_law(S: Dictionary, id: String) -> Dictionary:
	if law_state(S, id) != "open": return no("That law cannot be signed.")
	if time(S) < S.lawAt: return no("The city needs time before another law.")
	S.laws[id] = S.k; S.lawAt = time(S) + D.LAW_WAIT
	match id:
		"cairn": mood(S, 4)
		"vault": mood(S, -5)
		"vow": mood(S, 12)
		"iron": mood(S, 0, -10)
	say(S, "Law signed: %s." % D.L[id].n, "law"); return yes()
static func tech_state(S: Dictionary, id: String) -> String:
	var T: Dictionary = D.T[id]; if S.tech.has(id): return "known"
	if S.tech.size() < D.TIER_NEED[int(T.tier)]: return "tier"
	if T.has("req") and not S.tech.has(T.req): return "locked"
	if id == "foundry" and not S.flags.has("ox"): return "ox"
	return "open"
static func research(S: Dictionary, id: String) -> Dictionary:
	if S.rs2 != null: return no("The shop is already busy.")
	if done(S, "shop").is_empty(): return no("Needs a Drafting Shop.")
	if tech_state(S, id) != "open": return no("Not available yet.")
	if not can(S, D.T[id].cost): return no("Not enough %s." % lack(S, D.T[id].cost))
	pay(S, D.T[id].cost); S.rs2 = { id = id, left = float(D.T[id].hrs) }; return yes()
static func lab_rate(S: Dictionary, C := {}) -> float:
	if C.is_empty(): C = crews(S)
	var e := []; for b in done(S, "shop"): if on_shift(S, b): e.append(eff_of(S, b, C))
	e.sort(); e.reverse(); var v := 0.0; for i in e.size(): v += e[i] * 0.35 if i else e[i]
	if S.laws.has("apprentice") and not done(S, "school").is_empty(): v *= 1.15
	return v

# ---------- frontier ----------
static func pos(id: String) -> Array: return D.HOME if id == "home" else D.SITES[id].p
static func travel(S: Dictionary, a: String, b: String) -> float: var A := pos(a); var B := pos(b); var dx: float = A[0] - B[0]; var dy: float = A[1] - B[1]; return maxf(2.0, sqrt(dx * dx + dy * dy) / 3.0 / (1.4 if S.tech.has("sleds") else 1.0))
static func max_teams(S: Dictionary) -> int: return 0 if done(S, "scouts").is_empty() else (2 if S.tech.has("team2") else 1)
static func pick(S: Dictionary, n: int, j: String) -> bool:
	var W: Array = S.p.filter(func(p: Dictionary) -> bool: return p.k == "w" and idle(p)); W.append_array(S.p.filter(func(p: Dictionary) -> bool: return p.k == "e" and idle(p))); if W.size() < n: return false
	for p in W.slice(0, n): p.j = j; p.h = 0; p.away = 1
	return true
static func new_team(S: Dictionary) -> Dictionary:
	var m := max_teams(S); if S.teams.size() >= m: return no("No more teams can be raised." if m else "Needs a Pathfinder Station.")
	var id: int = S.nid; S.nid += 1; if not pick(S, 5, "t%d" % id): return no("Needs five healthy citizens without a job.")
	for p in S.p: if p.j == "t%d" % id: p.away = 0
	S.teams.append({ id = id, at = "home", to = "", left = 0.0, total = 0.0, loot = {} }); return yes()
static func send(S: Dictionary, team: Dictionary, to: String) -> Dictionary:
	if team.to != "": return no("The team is already travelling.")
	if to != "home" and not S.sites[to].seen: return no("Unknown place.")
	if to == team.at: return no("Already there.")
	if to != "home" and outside(S) <= -65: return no("Nobody can travel in this cold.")
	team.left = travel(S, team.at, to); team.total = team.left; team.to = to
	for p in S.p: if p.j == "t%d" % team.id: p.away = 1; p.h = 0
	return yes()
static func open_out(S: Dictionary, site: String) -> Dictionary:
	var s: Dictionary = D.SITES[site]; if not s.has("out") or not S.sites[site].done: return no("Pathfinders must explore this place first.")
	if S.out.has(site): return no("A crew is already there.")
	if S.out.size() >= done(S, "yard").size(): return no("Needs a free Caravan Yard.")
	if outside(S) <= -55: return no("Too cold to set out.")
	if not pick(S, 10, "o:" + site): return no("Needs ten healthy citizens without a job.")
	S.out[site] = { left = travel(S, "home", site), back = false }; S.flags.outpost = 1; return yes()
static func recall(S: Dictionary, site: String) -> Dictionary:
	if not S.out.has(site) or S.out[site].back: return no("Nobody to recall.")
	var o: Dictionary = S.out[site]; o.left = travel(S, "home", site) - o.left; o.back = true; return yes()

# ---------- death and mood ----------
static func die(S: Dictionary, p: Dictionary, why: String) -> void:
	S.p.erase(p); S.stats.dead += 1; S.deaths.append(S.k); mood(S, -1.5 * (0.5 if S.laws.has("cairn") and not done(S, "cairn").is_empty() else 1.0), 0.8); say(S, "%s %s." % [p.n, why], "bad")
static func lose(S: Dictionary, reason: String) -> void: if S.over == null: S.over = { win = false, reason = reason }
static func factors(S: Dictionary, C := {}) -> Dictionary:
	if C.is_empty(): C = crews(S)
	var H := []; var X := []; var P: Array = S.p.filter(func(p: Dictionary) -> bool: return p.away == 0); var n := maxf(1.0, P.size()); var L: Dictionary = S.laws; var bands := {}; var T := outside(S)
	for b in S.b: if D.B[b.type].has("cap"): bands[b.id] = band(warmth(S, b, T))
	var homeless := 0.0; var hungry := 0.0; var sick := 0.0; var cosy := 0.0; var cold := 0.0; var kids := 0
	for p in P: homeless += int(p.h == 0 and p.bed == 0); hungry += int(p.f > 34); sick += int(p.s > 0); cosy += int(p.h != 0 and bands[p.h] == 0); cold += maxi(0, bands[p.h] - 1) if p.h else 0; kids += int(p.k == "c")
	homeless /= n; hungry /= n; sick /= n; cosy /= n; cold /= n
	var add := func(A: Array, label: String, v: float) -> void: v = jround(v * 10) / 10; if absf(v) >= 0.5: A.append([label, v])
	add.call(H, "A fire to gather round", 40.0); add.call(X, "Hard living", 15.0)
	if day(S) <= 3: add.call(H, "Safe arrival", 8.0)
	add.call(H, "Cosy homes", cosy * 12); add.call(H, "Sleeping outside", -homeless * 28); add.call(X, "Sleeping outside", homeless * 38); add.call(H, "Hunger", -hungry * 30); add.call(X, "Hunger", hungry * 50)
	add.call(H, "Cold homes", -minf(22, cold * 9)); add.call(X, "Cold homes", minf(34, cold * 16)); add.call(H, "Sickness", -sick * 32); add.call(X, "Sickness", sick * 22)
	var graves: bool = L.has("cairn") and not done(S, "cairn").is_empty(); var dead: int = S.deaths.filter(func(k: int) -> bool: return S.k - k < 720).size(); add.call(H, "Recent deaths", -minf(28, dead * 1.1 * (0.5 if graves else 1.0)))
	var bitter := 0.0; var longer := 0.0; var all := 0.0
	for o in S.b + S.nodes:
		if not C.has(ref(o)) or (o.has("type") and D.B[o.type].has("beds")): continue
		var c: Dictionary = C[ref(o)]; if band(warmth(S, o, T)) >= 3: bitter += c.fit
		if o.get("shift", 0) == 1: longer += c.all
		if o.get("shift", 0) == 2: all += c.all
	add.call(X, "Bitter workplaces", bitter / n * 40); add.call(X, "Long shifts", longer / n * 26); add.call(X, "All-hours shifts", all / n * 75)
	if L.has("kidwork"): add.call(H, "Children at work", -7.0); add.call(X, "Children at work", 3.0)
	if L.has("school"): var cp := done(S, "school").size() * 20.0; add.call(H, "Winter School", minf(1, cp / kids) * 9 if kids else 0.0); add.call(X, "Children left idle", 0.0 if cp else 5.0)
	if L.has("soup"): add.call(X, "Thin broth", 5.0)
	if L.has("sawdust"): add.call(X, "Bark flour", 9.0); add.call(H, "Bark flour", -3.0)
	if L.has("knife"): add.call(H, "Surgeon's knives", -3.0)
	if L.has("crowd"): add.call(X, "Close wards", 4.0)
	if L.has("vault"): add.call(H, "The Ice Vault", -4.0)
	add.call(X, "Songhouse", -done(S, "song").size() * 9.0); add.call(H, "Assembly Hall", done(S, "hall").size() * 9.0); add.call(X, "Warden Posts", -done(S, "watch").size() * 11.0)
	if L.has("ledgers"): add.call(H, "Open ledgers", 6.0); add.call(X, "Open ledgers", -6.0)
	if L.has("vow"): add.call(H, "The Common Vow", 18.0)
	if L.has("curfew"): add.call(X, "Curfew", -8.0); add.call(H, "Curfew", -4.0)
	if L.has("quota"): add.call(H, "Quotas", -5.0)
	if L.has("iron"): add.call(X, "Iron Rule", -10.0)
	if S.flags.has("ox"): add.call(H, "An automaton in the yard", 3.0)
	if S.flags.has("storm") and time(S) < 17.75 * 24: add.call(H, "Fear of the Hollow Night", -12.0)
	if S.flags.has("speech"): add.call(H, "You told them the truth", 6.0)
	return { hope = H, disc = X }
static func total(A: Array) -> float:
	var s := 0.0; for x in A: s += x[1]
	return clampf(s, 0, 100)

# ---------- ticking ----------
static func hourly(S: Dictionary) -> void:
	var T := outside(S); var t := time(S); var h := int(jround(hour(S))) % 24
	var count := {}; for p in S.p: if p.h: count[p.h] = count.get(p.h, 0) + 1
	var homes := ssort(S.b.filter(func(b: Dictionary) -> bool: return b.done and D.B[b.type].has("cap")), func(a: Dictionary, b: Dictionary) -> float: return warmth(S, b, T) - warmth(S, a, T))
	for p in S.p: if p.h == 0 and p.away == 0: for b in homes: if count.get(b.id, 0) < 10: p.h = b.id; count[b.id] = count.get(b.id, 0) + 1; break
	if S.laws.has("limbs"): for p in S.p: if p.amp and S.res.steel >= 6: p.amp = 0; S.res.steel -= 6; say(S, "%s is back on two feet of brass." % p.n, "good")
	for p in S.p: if p.bed and (bld(S, p.bed) == null or p.s == 0): p.bed = 0
	var wards := ssort(S.b.filter(func(b: Dictionary) -> bool: return b.done and D.B[b.type].has("beds")), func(a: Dictionary, b: Dictionary) -> float: return D.B[b.type].get("grave", 0) - D.B[a.type].get("grave", 0))
	var used := {}; for p in S.p: if p.bed: used[p.bed] = used.get(p.bed, 0) + 1
	for p in ssort(S.p.filter(func(q: Dictionary) -> bool: return q.s > 0 and q.bed == 0 and q.away == 0), func(a: Dictionary, b: Dictionary) -> float: return b.s - a.s):
		for w in wards: if used.get(w.id, 0) < beds(S, w) and (p.s == 1 or D.B[w.type].has("grave") or S.laws.has("knife") or S.laws.has("vigil")): p.bed = w.id; used[w.id] = used.get(w.id, 0) + 1; break
	for w in wards: # a free infirmary bed takes a gravely ill patient from a post that cannot cure them
		if not D.B[w.type].has("grave"): continue
		for p in S.p:
			if used.get(w.id, 0) >= beds(S, w): break
			var at: Variant = bld(S, p.bed) if p.s == 2 and p.bed else null; if at != null and not D.B[at.type].has("grave"): used[at.id] -= 1; p.bed = w.id; used[w.id] = used.get(w.id, 0) + 1
	var C := crews(S); var school: bool = not done(S, "school").is_empty()
	for w in wards:
		var e := eff_of(S, w, C); if S.tech.has("kit"): e *= 1.35
		if S.laws.has("vault"): e *= 1.2
		if S.laws.has("crowd") and w.type == "medic": e *= 0.85
		if S.laws.has("apprentice") and school: e *= 1.15
		w.eff = e
	var warm := {}; var places := {}; for b in S.b: warm[b.id] = warmth(S, b, T); places["b%d" % b.id] = b
	for n in S.nodes: places["n%d" % n.id] = n
	var camp := T + (furnace_heat(S) if S.kiln.lit else 0.0) - 10
	for p in S.p.duplicate():
		p.f += 1
		if p.away: if p.f > 24: p.f = 10
		if p.away: continue # crews carry their own food
		if h >= 7 and h <= 21 and p.f >= 20:
			if S.res.meals >= 1:
				S.res.meals -= 1; S.stats.meals += 1; p.f = 0; if S.laws.has("sawdust") and p.s == 0 and rnd(S) < 0.012: p.s = 1
			elif p.f >= 26 and S.res.raw >= 1: S.res.raw -= 1; p.f = 0; if p.s == 0 and rnd(S) < 0.05: p.s = 1
		if p.f > 80 and rnd(S) < 0.012: die(S, p, "starved"); continue
		var o: Variant = places.get(p.j) if p.j != "" else null; var at_work: bool = o != null and p.s == 0 and on_shift(S, o, h)
		var env: float = warm[p.bed] if p.bed else ((warm[o.id] if o.has("type") else warmth(S, o, T)) if at_work else (warm[p.h] if p.h else camp))
		if p.k == "c" and S.laws.has("school") and school and h >= 8 and h < 18: env = maxf(env, -15)
		var bi := band(env); var risk: float = D.BANDS[bi].sick * (1.8 if p.f > 34 else 1.0) * (1.2 if p.k == "c" else 1.0)
		if at_work and o.get("shift", 0) == 2: risk = risk * 1.5 + 0.03
		elif at_work and o.get("shift", 0) == 1: risk *= 1.15
		if p.s == 0:
			if rnd(S) < risk / 24: p.s = 1; p.tr = 0.0
		elif p.bed:
			var w: Dictionary = places["b%d" % p.bed]; var grave: bool = D.B[w.type].has("grave"); if p.s == 1 or grave or S.laws.has("knife"): p.tr += w.eff
			if p.tr >= (18 if p.s == 1 else 36):
				if p.s == 2 and not grave and rnd(S) < 0.34: p.amp = 1; say(S, "%s lived, but lost a limb." % p.n, "bad")
				p.s = 0; p.tr = 0.0; p.bed = 0
			elif p.s == 2 and not S.laws.has("vigil") and rnd(S) < (0.04 if w.eff > 0.3 else 0.12) / 24: die(S, p, "died on the ward"); continue
		else:
			var worse: float = [0.06, 0.1, 0.16, 0.24, 0.4, 0.7][bi]
			if p.s == 1:
				if rnd(S) < worse / 24: p.s = 2; p.tr = 0.0
				elif bi <= 1 and rnd(S) < 0.12 / 24: p.s = 0
			elif rnd(S) < (0.12 + worse * 0.6) / 24: die(S, p, "died untreated"); continue
		if bi == 5 and rnd(S) < 0.35 / 24: die(S, p, "froze to death")
	for o in S.b + S.nodes: if o.get("done", true) and slots(o): fill(S, o)
	if h == 18: for b in done(S, "lodge"):
		var c: Dictionary = C.get("b%d" % b.id, {}); if c.get("fit", 0) == 0: continue
		if T <= -55:
			if not S.flags.has("noTrap"): S.flags.noTrap = 1; say(S, "The trappers refuse to go out. Nothing is alive out there.", "bad")
			continue
		gain(S, "raw", trap_yield(S) * c.fit / 10.0 * (1.25 if b.shift else 1.0) * (1.2 if S.laws.has("quota") else 1.0) * (1.12 if S.laws.has("volunteers") else 1.0))
	for site in S.out.keys():
		var o: Dictionary = S.out[site]; var def: Dictionary = D.SITES[site]
		if o.left > 0:
			o.left -= 1; if o.left <= 0:
				o.left = 0.0
				if o.back: homecoming(S, "o:" + site); S.out.erase(site); say(S, "The crew from %s is home." % def.n, "good")
				else: say(S, "Our crew has reached %s." % def.n, "good")
		elif h == 12: gain(S, def.out.res, def.out.amt); say(S, "Caravan in from %s: %s." % [def.n, def.out.n.replace(" a day", "")], "good")
	if t >= 17 * 24 + 6 and not S.flags.has("recall"):
		S.flags.recall = 1; for s in S.out: if not S.out[s].back: recall(S, s)
		if S.out.size(): say(S, "The caravans are turning for home ahead of the storm.", "bad")
	for m in S.teams.duplicate():
		if m.to == "": continue
		m.left -= 1
		if T <= -75 and rnd(S) < 0.12:
			S.teams.erase(m); for p in S.p.filter(func(q: Dictionary) -> bool: return q.j == "t%d" % m.id): die(S, p, "was lost in the Frontier")
			continue
		if m.left <= 0:
			m.at = m.to; m.to = ""
			if m.at == "home":
				for r in m.loot: gain(S, r, m.loot[r])
				var L := ", ".join(m.loot.keys().map(func(r: String) -> String: return "%d %s" % [m.loot[r], D.RES[r].to_lower()])); say(S, "The Pathfinders are home%s." % (" with " + L if L else ""), "good"); m.loot = {}
				for p in S.p: if p.j == "t%d" % m.id: p.away = 0
			elif not S.sites[m.at].done: S.queue.append({ id = "site", site = m.at, team = m.id })
	for a in S.arrive.duplicate():
		a.left -= 1; if a.left <= 0: S.arrive.erase(a); add_people(S, a.w, a.e, a.c, a.sick); say(S, "%d newcomers have reached the gate." % (a.w + a.e + a.c), "good")
	var F := factors(S, C); S.hope = clampf(S.hope + (total(F.hope) - S.hope) * 0.032, 0, 100); S.disc = clampf(S.disc + (total(F.disc) - S.disc) * 0.032, 0, 100)
	if S.laws.has("iron"): S.hope = maxf(S.hope, 12)
	for q in [["hope", S.hope <= 10, "The city has lost all hope."], ["disc", S.disc >= 88, "The city turned on you."]]:
		if not q[1]: if S.ult.has(q[0]): S.ult.erase(q[0]); say(S, "The crowd at your door has gone home.", "good")
		if not q[1]: continue
		if not S.ult.has(q[0]): S.ult[q[0]] = t + 48; S.queue.append({ id = "despair" if q[0] == "hope" else "revolt" })
		elif t >= S.ult[q[0]]: lose(S, q[2])
	for q in S.promises.duplicate():
		var ok := Story.kept(S, q.id); if not ok and t < q.by: continue
		S.promises.erase(q); mood(S, 8.0 if ok else -10.0, -6.0 if ok else 12.0); say(S, "Promise %s: %s." % ["kept" if ok else "broken", Story.T.promises[q.id]], "good" if ok else "bad")
	if S.p.size() < 20: lose(S, "Too few are left to keep the Furnace burning.")
	Story.check(S)
	if t >= D.END_HOUR and S.over == null: S.over = { win = true, reason = "" }
static func homecoming(S: Dictionary, j: String) -> void: for p in S.p: if p.j == j: p.j = ""; p.away = 0

static func tick(S: Dictionary) -> void:
	if S.over != null or not S.queue.is_empty(): return
	S.k += 1; var K: Dictionary = S.kiln; var C := crews(S); var h := hour(S); var use := coal_use(S) * DT
	if S.res.coal >= use:
		S.res.coal -= use; if K.on and not K.lit: K.lit = true; say(S, "The Furnace is burning again.", "good")
		if not K.on: K.lit = false
	else: S.res.coal = 0.0; if K.lit: K.lit = false; say(S, "The Furnace has gone dark. There is no coal.", "bad")
	if K.crack > 0: K.crack -= DT
	if K.over and K.lit:
		K.stress += (1.9 if S.tech.has("valves") else 3.8) * DT
		if K.stress >= 100:
			K.over = false; K.crack = 24.0; K.stress = 55.0; mood(S, -8, 8); for p in S.p.filter(func(q: Dictionary) -> bool: return fit(q) and q.away == 0).slice(0, 6): p.s = 2
			say(S, "The Furnace has cracked! Six are badly burned and it runs one level weaker for a day.", "bad")
	else: K.stress = maxf(0, K.stress - 3 * DT)
	for o in S.nodes:
		if o.want == 0 or o.amt <= 0 or not on_shift(S, o): continue
		var R := rate_of(S, o, C); for r in R: var n := minf(o.amt, R[r] * DT); o.amt -= n; gain(S, r, n); if r == "coal": S.stats.mined += n
		if o.amt <= 0.01:
			o.amt = 0.0; o.want = 0; for p in S.p: if p.j == "n%d" % o.id: p.j = ""
			say(S, "%s worked out. Its crew is idle." % D.NODE_INFO[o.kind].n)
	for b in S.b:
		if not b.done or not (b.want or b.ox) or not on_shift(S, b): continue
		var R := rate_of(S, b, C)
		for r in R:
			var n: float = R[r] * DT
			if r == "cook": n = minf(minf(n, S.res.raw), maxf(0, cap(S, "meals") - S.res.meals) / meals_per(S)); S.res.raw -= n; S.res.meals += n * meals_per(S); continue
			if b.type == "gather": n = _dig(S, b, r, n)
			if r == "coal": S.stats.mined += n
			gain(S, r, n)
		if b.type == "gather" and piles_near(S, b).is_empty():
			b.want = 0; for p in S.p: if p.j == "b%d" % b.id: p.j = ""
			say(S, "A Gathering Hut has nothing left in reach.")
	if S.rs2 != null:
		S.rs2.left -= lab_rate(S, C) * DT; if S.rs2.left <= 0: var id: String = S.rs2.id; S.tech[id] = S.k; S.rs2 = null; say(S, "Research finished: %s." % D.T[id].n, "good")
	if S.oxJob != null: S.oxJob.left -= DT; if S.oxJob.left <= 0: S.oxJob = null; S.oxen += 1; say(S, "A new automaton walks out of the works.", "good")
	var hands := 0.0 # idle hands by day, everyone for a while after work
	if h >= 7 and h < 18: for p in S.p: hands += int(p.k != "c" and idle(p))
	elif h >= 18 and h < 22: for p in S.p: hands += int(p.k != "c" and fit(p) and p.away == 0)
	if h >= 18 and h < 22: hands *= 0.35
	if outside(S) < -75: hands *= 0.3
	for b in S.b:
		if hands <= 0: break
		if b.done and not b.has("upTo"): continue
		var n := minf(10, hands); hands -= n; b.prog += n * DT; b.busy = S.k
		if b.prog >= b.need:
			if b.has("upTo"): b.type = b.upTo; b.erase("upTo")
			else: b.done = true
			b.want = 0; b.prog = b.need; say(S, "%s finished." % D.B[b.type].n, "good"); if D.B[b.type].has("slots"): set_want(S, b, int(D.B[b.type].slots))
	if int(S.k) % 10 == 0: hourly(S)
static func _dig(S: Dictionary, b: Dictionary, r: String, n: float) -> float:
	var P := piles_near(S, b).filter(func(x: Dictionary) -> bool: return D.NODE_INFO[x.kind].res == r); var tot := 0.0; for x in P: tot += x.amt
	n = minf(n, tot); for x in P: x.amt = maxf(0, x.amt - n / P.size())
	return n
