class_name Bot
extends RefCounted
## Scripted players, ported from tests/bot.js. They use only the commands a player has.
static func near(S: Dictionary, type: String, ok := Callable()) -> Variant:
	var best: Variant = null; var bd := 1e9
	for t in Sim.map.tiles.values():
		if not Sim.can_place(S, type, t.q, t.r).ok or (ok.is_valid() and not ok.call(t)): continue
		var d := Sim.dist(t.q, t.r) + absi(t.r) * 0.01; if d < bd: bd = d; best = t
	return best
static func put(S: Dictionary, type: String, ok := Callable()) -> bool:
	if not Sim.avail(S, type).ok or not Sim.can(S, Sim.D.B[type].cost): return false
	var t: Variant = near(S, type, ok); return t != null and Sim.build(S, type, t.q, t.r).ok
static func count(S: Dictionary, type: String) -> int: return S.b.filter(func(b: Dictionary) -> bool: return b.type == type).size()
static func staff(S: Dictionary, prio: Array) -> void:
	var W := func(k: String) -> int: return S.p.filter(func(p: Dictionary) -> bool: return p.k == k and p.amp == 0 and p.away == 0 and not (p.j.begins_with("t") or p.j.begins_with("o"))).size()
	var w: int = W.call("w") - 6; var e: int = W.call("e"); var seen := {}
	for q in prio:
		var o: Dictionary = q[0]; if seen.has(Sim.ref(o)): continue
		seen[Sim.ref(o)] = 1; if o.get("ox", 0) or not o.get("done", true) or (not o.has("type") and o.amt <= 0): continue
		var eng: bool = o.has("type") and Sim.D.B[o.type].get("role", "") == "e"; var give := maxi(0, mini(mini(q[1], Sim.slots(o)), e if eng else w))
		if eng: e -= give
		else: w -= give
		Sim.set_want(S, o, give)
static func play(name: String, S: Dictionary) -> void:
	if S.k % 10 or name == "idle": return
	if name == "basic": basic(S)
	else: good(S)
static func piles(S: Dictionary, k: String, n: int, c := 1) -> Array: return S.nodes.filter(func(x: Dictionary) -> bool: return x.kind == k and x.amt > 0).slice(0, c).map(func(x: Dictionary) -> Array: return [x, n])
static func crew(S: Dictionary, type: String, n: int) -> Array: return Sim.done(S, type).map(func(b: Dictionary) -> Array: return [b, n])
static func basic(S: Dictionary) -> void:
	if count(S, "tent") * 10 < S.p.size(): put(S, "tent")
	if not count(S, "cook"): put(S, "cook")
	if count(S, "lodge") < 2: put(S, "lodge")
	if not count(S, "medic"): put(S, "medic")
	staff(S, crew(S, "medic", 5) + crew(S, "cook", 5) + piles(S, "coal", 15) + crew(S, "lodge", 10) + piles(S, "wood", 15))
static func open_buildings(S: Dictionary) -> int: return S.b.filter(func(b: Dictionary) -> bool: return not b.done).size()
static func want(S: Dictionary, type: String, n: int, ok := Callable()) -> void: if count(S, type) < n: put(S, type, ok)
static func good(S: Dictionary) -> void: # a sensible first-time player
	var D := Sim.D; var d := Sim.day(S); var T := Sim.outside(S); var R: Dictionary = S.res; var K: Dictionary = S.kiln
	if S.rs2 == null:
		for id in "drill saw scouts p2 bunk heater steelw gear post r2 yard sleds infirm p3 insul eff drillx hothouse depotx kit sawx r3 foundry house p4 mine team2 valves oxx r4 gatherx".split(" "):
			if Sim.tech_state(S, id) != "open": continue
			if Sim.can(S, D.T[id].cost): Sim.research(S, id)
			break
	if Sim.time(S) >= S.lawAt:
		for id in ["soup", "school", "knife", "cairn", "song", "assembly", "ledgers", "volunteers", "vow", "crowd", "limbs", "apprentice", "longshift"]: if Sim.law_state(S, id) == "open": Sim.sign_law(S, id); break
	var heat := func(t: Dictionary) -> bool: return Sim.dist(t.q, t.r) <= D.KILN.radius[maxi(2, K.range)]
	var homes: Array = S.b.filter(func(b: Dictionary) -> bool: return D.B[b.type].has("cap"))
	if open_buildings(S) < 4:
		want(S, "shop", 1, heat)
		if homes.size() * 10 < S.p.size() + (15 if S.arrive.size() else 0): put(S, "bunk" if Sim.avail(S, "bunk").ok and R.wood > 120 else "tent", heat)
		want(S, "cook", 1, heat); want(S, "medic", 1, heat); want(S, "lodge", 2)
		if d >= 2: want(S, "saw", 1); want(S, "school", 1, heat); want(S, "drill", 1)
		if d >= 3 and S.tech.has("scouts"): want(S, "scouts", 1)
		if d >= 4 and (count(S, "scouts") or not S.tech.has("scouts")): want(S, "medic", 2, heat); want(S, "shop", 2, heat)
		if d >= 5 and (count(S, "scouts") or not S.tech.has("scouts")): want(S, "steelw", 1); want(S, "yard", 1); want(S, "drill", 2); want(S, "song", 1, heat); want(S, "cairn", 1); want(S, "depot", 1)
		if d >= 8: want(S, "infirm", 1, heat); want(S, "lodge", 3); want(S, "yard", 2); want(S, "hall", 1, heat); want(S, "hothouse", 1, heat); want(S, "drill", 3); want(S, "foundry", 1); want(S, "depot", 2); want(S, "saw", 2)
		if d >= 13: want(S, "depot", 3); want(S, "yard", 3)
		for b in homes: var up: String = D.B[b.type].get("up", ""); if b.done and not b.has("upTo") and up != "" and Sim.avail(S, up).ok and R.wood > D.B[up].cost.wood + 40: Sim.upgrade(S, b); break
	var reserve: bool = R.coal > 250; var soon := Sim.temp_at(S, Sim.time(S) + 2); var power := 1; var ins := 0.0
	if homes.size(): ins = 99.0; for b in homes: ins = minf(ins, D.B[b.type].ins)
	ins = ins * 10 + (10.0 if S.tech.has("insul") and homes.size() else 0.0)
	for p in range(1, 5): if p == 1 or S.tech.has("p%d" % p): power = p; if soon + p * 10 + ins >= -22: break
	while not reserve and power > 1 and R.coal < 60 * power: power -= 1
	Sim.set_furnace(S, { power = power }); var far := 0.0; for b in homes: far = maxf(far, Sim.dist(b.q, b.r))
	var rg := 1; for r in range(1, 5): if r == 1 or S.tech.has("r%d" % r): rg = r; if D.KILN.radius[r] >= far: break
	Sim.set_furnace(S, { range = rg }); Sim.set_furnace(S, { over = d >= 19 and K.stress < 80 and R.coal > 500 and (K.over or K.stress < 30) and soon < -80 })
	if S.tech.has("heater"): for b in S.b: if b.done and D.B[b.type].has("slots") and not D.B[b.type].has("noheat"): b.heater = Sim.band(Sim.warmth(S, b) - (20 if b.heater else 0)) >= 2 and R.coal > 150
	if Sim.done(S, "foundry").size() and S.oxJob == null: Sim.build_ox(S)
	for type in ["mine", "drill", "saw", "steelw"]: for b in Sim.done(S, type): if not b.ox and Sim.ox_free(S) > 0: Sim.set_ox(S, b, true)
	if S.teams.size() < Sim.max_teams(S): Sim.new_team(S)
	for site in ["orchard", "whalery", "pit"]: if S.sites[site].done and not S.out.has(site) and d < 15: Sim.open_out(S, site)
	for t in S.teams:
		if t.to != "": continue
		var open := ["convoy", "lock", "cabin", "orchard", "whalery", "pit", "freighter", "mast", "kilnstead"].filter(func(x: String) -> bool: return S.sites[x].seen and not S.sites[x].done and not S.teams.any(func(o: Dictionary) -> bool: return o.to == x))
		var load_ := 0.0; for r in t.loot: load_ += t.loot[r]
		if d >= 15 or open.is_empty() or t.loot.has("hearts") or load_ > 130:
			if t.at != "home": Sim.send(S, t, "home")
		else: Sim.send(S, t, open[0])
	var lo: bool = R.coal < 400 or d >= 12
	staff(S, crew(S, "medic", 5) + crew(S, "infirm", 5) + crew(S, "shop", 5) + crew(S, "cook", 5 if R.raw > 5 else 0) + (crew(S, "drill", 10) if lo else []) + (piles(S, "coal", 15) if R.coal < 250 else []) + crew(S, "lodge", 10 if T > -50 else 0)
		+ (piles(S, "steel", 10) if R.steel < 40 and d > 1 else []) + crew(S, "saw", 10 if R.wood < 420 else 0) + crew(S, "steelw", 10) + ([] if count(S, "saw") and R.wood > 80 else piles(S, "wood", 15)) + piles(S, "steel", 10) + ([] if lo else crew(S, "drill", 10)) + crew(S, "hothouse", 10) + piles(S, "coal", 15, 2))
