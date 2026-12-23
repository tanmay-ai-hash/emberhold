class_name Story
extends RefCounted
## Promises, timed events and Frontier encounters. The words are in data/story.json; this file holds when they happen and what each choice does.
static var T: Dictionary = {}
static func load_text() -> void: if T.is_empty(): T = JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json"))
const ORDER := ["beds", "snap", "ward", "theft", "chill", "gate", "accident", "warning", "leavers", "larder", "last", "storm", "collapse", "flue"]

static func healthy(S: Dictionary) -> Array: return S.p.filter(func(p: Dictionary) -> bool: return Sim.fit(p) and p.away == 0)
static func homeless(S: Dictionary) -> int: return S.p.filter(func(p: Dictionary) -> bool: return p.h == 0 and p.bed == 0 and p.away == 0).size()
static func cold_homes(S: Dictionary) -> int: return S.b.filter(func(b: Dictionary) -> bool: return b.done and Sim.D.B[b.type].has("cap") and Sim.band(Sim.warmth(S, b)) >= 2).size()
static func promise(S: Dictionary, id: String, hrs: float) -> void: S.promises.append({ id = id, by = Sim.time(S) + hrs })
static func arrive(S: Dictionary, left: int, w: int, e: int, c: int, sick: int) -> void: S.arrive.append({ left = left, w = w, e = e, c = c, sick = sick })
static func sicken(S: Dictionary, n: int) -> void:
	var A := healthy(S); for i in n: if A.size(): var at := int(Sim.rnd(S) * A.size()); A[at].s = 1; A.remove_at(at)
static func leave(S: Dictionary, n: int) -> void:
	for p in healthy(S).filter(func(q: Dictionary) -> bool: return q.k != "e").slice(0, n): S.p.erase(p)
	Sim.say(S, "%d people have left the city." % n, "bad")
static func loot(t: Dictionary, o: Dictionary) -> void: for r in o: t.loot[r] = t.loot.get(r, 0) + o[r]
static func kept(S: Dictionary, id: String) -> bool:
	match id:
		"roofs": return homeless(S) == 0
		"warm": return cold_homes(S) == 0 and homeless(S) == 0
		"medic": return S.p.all(func(p: Dictionary) -> bool: return p.s == 0 or p.bed != 0 or p.away != 0) and Sim.done(S, "medic").size() + Sim.done(S, "infirm").size() > 0
		"stores": return S.res.meals + S.res.raw >= 500
	return false

static func when(S: Dictionary, id: String) -> bool:
	var t := Sim.time(S); var d := Sim.day(S); var h := Sim.hour(S)
	match id:
		"beds": return t >= 21 and homeless(S) > 0
		"snap": return t >= 2 * 24 + 14
		"ward": return S.p.filter(func(p: Dictionary) -> bool: return p.s > 0 and p.bed == 0 and p.away == 0).size() >= 4
		"theft": return d >= 6 and h == 9
		"chill": return d >= 8 and cold_homes(S) >= 3
		"gate": return d >= 7 and h == 15
		"accident": return d >= 10 and h == 11 and Sim.done(S, "drill").size() > 0
		"warning": return (d >= 12 or S.ev.has("forceWarn")) and not S.flags.has("storm")
		"leavers": return S.flags.has("storm") and d >= 13 and h == 20 and S.hope < 38
		"larder": return S.flags.has("storm") and d >= 14 and h == 10
		"last": return t >= 15 * 24 + 16
		"storm": return t >= 17 * 24 + 6
		"collapse": return t >= 18 * 24 + 13 and S.b.any(func(b: Dictionary) -> bool: return b.done and b.type in ["mine", "drill"] and b.want > 0)
		"flue": return t >= 19 * 24 + 10
	return false
static func allowed(S: Dictionary, id: String, i: int) -> bool: return not ((id == "chill" and i == 1 and S.res.wood < 40) or (id == "accident" and i == 0 and S.res.wood < 50))
static func act(S: Dictionary, id: String, i: int) -> void:
	match "%s:%d" % [id, i]:
		"beds:0": promise(S, "roofs", 48)
		"beds:1": Sim.mood(S, 0, 5)
		"ward:0": promise(S, "medic", 48)
		"ward:1": Sim.mood(S, -5)
		"theft:0": S.res.meals = maxf(0, S.res.meals - 30); Sim.mood(S, 4)
		"theft:1": S.res.meals = maxf(0, S.res.meals - 8); Sim.mood(S, -5, 4)
		"chill:0": promise(S, "warm", 48)
		"chill:1": S.res.wood -= 40; Sim.mood(S, 0, -4)
		"chill:2": Sim.mood(S, 0, 8)
		"gate:0": Sim.add_people(S, 14, 3, 5, 6); Sim.mood(S, 6)
		"gate:1": Sim.add_people(S, 11, 2, 0, 0); Sim.mood(S, -6)
		"gate:2": Sim.mood(S, -14, 4)
		"accident:0": S.res.wood -= 50; Sim.mood(S, 3)
		"accident:1": sicken(S, 4); Sim.mood(S, -3, 6)
		"warning:0": S.flags.storm = 1; S.flags.speech = 1; Sim.mood(S, -8)
		"warning:1": S.flags.storm = 1; Sim.mood(S, -3, 5)
		"leavers:0": leave(S, 15); S.res.raw = maxf(0, S.res.raw - 60)
		"leavers:1": leave(S, 9); Sim.mood(S, 3)
		"leavers:2": Sim.mood(S, 0, 15)
		"larder:0": promise(S, "stores", 72)
		"larder:1": Sim.mood(S, -5)
		"last:0": Sim.add_people(S, 18, 4, 8, 9); Sim.mood(S, 10)
		"last:1": Sim.add_people(S, 0, 0, 8, 1); Sim.mood(S, -8)
		"last:2": Sim.mood(S, -18, 8)
		"collapse:0": sicken(S, 8); Sim.mood(S, 10)
		"collapse:1":
			for p in healthy(S).filter(func(q: Dictionary) -> bool: return q.k == "w").slice(0, 3): Sim.die(S, p, "was sealed in the seam")
			Sim.mood(S, -8, 6)
		"flue:0":
			for p in healthy(S): if p.k == "w": p.n = "Oren Calder"; Sim.die(S, p, "cleared the flue and froze there"); break
			Sim.mood(S, 7)
		"flue:1": S.kiln.stress = minf(99, S.kiln.stress + 45); S.res.coal = maxf(0, S.res.coal - 150)
		"flue:2": S.kiln.crack = 30.0; S.kiln.over = false
static func explore(S: Dictionary, site: String, i: int, t: Dictionary) -> void:
	match "%s:%d" % [site, i]:
		"convoy:0": loot(t, { wood = 90, steel = 45 })
		"convoy:1": loot(t, { wood = 60, steel = 25 }); arrive(S, 6, 4, 1, 0, 2)
		"cabin:0": arrive(S, 8, 8, 2, 4, 1); Sim.send(S, t, "home")
		"cabin:1": arrive(S, 11, 8, 2, 4, 6)
		"lock:0": S.flags.oxAt = S.k + 140; arrive(S, 14, 8, 2, 2, 3); Sim.mood(S, 4)
		"lock:1": S.flags.oxAt = S.k + 60; Sim.mood(S, -5)
		"whalery:0": loot(t, { raw = 120 })
		"pit:0": loot(t, { coal = 200 })
		"freighter:0": loot(t, { hearts = 1, steel = 40 })
		"freighter:1": loot(t, { steel = 150 })
		"mast:0": S.flags.mast = 1; if not S.flags.has("storm"): S.ev.forceWarn = 1
		"orchard:0": loot(t, { hearts = 2 }); Sim.mood(S, 8)
		"kilnstead:0": loot(t, { hearts = 2, steel = 80 }); Sim.mood(S, -6)
		"kilnstead:1": loot(t, { hearts = 1 }); Sim.mood(S, 5, -8)

static func check(S: Dictionary) -> void:
	if S.flags.has("oxAt") and S.k >= S.flags.oxAt: S.flags.erase("oxAt"); S.flags.ox = 1; S.oxen += 1; Sim.say(S, "The automaton has walked through the gate. The engineers can study it now.", "good")
	if not S.queue.is_empty(): return
	for id in ORDER: if not S.ev.has(id) and when(S, id): S.ev[id] = 1; S.queue.append({ id = id }); return
static func current(S: Dictionary) -> Dictionary: # {} when nothing is waiting. Each choice keeps its own number, so hidden ones do not shift the rest
	if S.queue.is_empty(): return {}
	var q: Dictionary = S.queue[0]; var site: bool = q.id == "site"; var e: Dictionary = T.sites[q.site] if site else T.events[q.id]; var ch := []
	for i in e.ch.size(): if site or allowed(S, q.id, i): ch.append({ l = e.ch[i].l, h = e.ch[i].h, i = i })
	return { title = Sim.D.SITES[q.site].n if site else e.title, text = e.text.replace("{homeless}", str(homeless(S))), ch = ch, q = q }
static func choose(S: Dictionary, n: int) -> void: # n: place in the list shown
	var e := current(S); if e.is_empty(): return
	S.queue.pop_front(); var i: int = e.ch[n].i
	if e.q.id != "site": act(S, e.q.id, i); return
	S.sites[e.q.site].done = true; for x in Sim.D.SITES[e.q.site].reveals: S.sites[x].seen = true
	for t in S.teams: if t.id == e.q.team: explore(S, e.q.site, i, t)
	Sim.say(S, "Explored: %s." % e.title, "good")
