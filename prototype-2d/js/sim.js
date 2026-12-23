// Simulation. No drawing or DOM here, so whole runs can be tested headless.
// S (the state) is plain JSON. One tick = 0.1 game hours.
(() => {
  const D = EH.D, DT = 0.1;
  const clamp = (v, a, b) => (v < a ? a : v > b ? b : v);
  const key = (q, r) => q + ',' + r;
  const hexDist = (q, r, q2 = 0, r2 = 0) => {
    const a = q - q2, b = r - r2;
    return (Math.abs(a) + Math.abs(b) + Math.abs(a + b)) / 2;
  };

  // ---------- map (fixed layout) ----------
  const map = (() => {
    const tiles = new Map(), RAD = 13;
    for (let q = -RAD; q <= RAD; q++) for (let r = -RAD; r <= RAD; r++) {
      const x = Math.sqrt(3) * (q + r / 2), y = 1.5 * r;
      // The quarry is a lopsided oval, wider to the east.
      const ex = (x / Math.sqrt(3) - 1.2) / 1.28, ey = y / Math.sqrt(3);
      const d = Math.hypot(ex, ey), a = Math.atan2(ey, ex);
      const edge = 7.3 + 0.55 * Math.sin(3 * a + 0.7) + 0.4 * Math.sin(5 * a + 2);
      if (d > edge + 3.4) continue;
      const gate = Math.abs(a - 2.05) < 0.17; // haul road, south-west
      const step = Math.max(0, d - edge);
      let h = step <= 0 ? 0 : Math.ceil(step * 1.1);
      if (h > 0) {
        const n = Math.sin(q * 12.9 + r * 78.2) * 43758.5;
        h = h * 0.95 + (n - Math.floor(n)) * 0.7;
        h *= y > 0 ? clamp(1 - y / 9, 0.18, 1) : 1.15;
      }
      if (gate) h = 0;
      tiles.set(key(q, r), { q, r, x, y, h, floor: h === 0 && !gate, gate, kiln: hexDist(q, r) <= 1 });
    }
    // Meltwater pond, frozen solid: scenery, cannot be built on.
    for (const [q, r] of [[4, 3], [5, 3], [4, 4], [5, 2]]) { const t = tiles.get(key(q, r)); if (t) { t.floor = false; t.ice = true; } }
    const nodes = [], used = new Set();
    D.NODES.forEach(([kind, deg, dist, amt], i) => {
      const a = deg * Math.PI / 180, x = Math.cos(a) * dist * Math.sqrt(3), y = Math.sin(a) * dist * Math.sqrt(3);
      let best = null, bd = 1e9;
      for (const t of tiles.values()) {
        if (!t.floor || t.kiln || used.has(key(t.q, t.r))) continue;
        const dd = Math.hypot(t.x - x, t.y - y);
        if (dd < bd) { bd = dd; best = t; }
      }
      used.add(key(best.q, best.r));
      nodes.push({ id: i + 1, kind, q: best.q, r: best.r, amt, max: amt, want: 0 });
    });
    return { tiles, nodes };
  })();

  // ---------- helpers ----------
  function rnd(S) {
    S.rs = (S.rs + 0x6d2b79f5) | 0;
    let t = Math.imul(S.rs ^ (S.rs >>> 15), 1 | S.rs);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  const time = (S) => S.k * DT;
  const day = (S) => Math.floor(S.k / 240) + 1;
  const hour = (S) => (S.k % 240) * DT;
  const bld = (S, id) => S.b.find((b) => b.id === id);
  const done = (S, type) => S.b.filter((b) => b.done && b.type === type);
  const say = (S, text, tone = '') => { S.log.push({ t: S.k, text, tone }); if (S.log.length > 80) S.log.shift(); };
  const can = (S, cost) => Object.keys(cost).every((r) => S.res[r] >= cost[r]);
  const pay = (S, cost, m = 1) => { for (const r in cost) S.res[r] -= cost[r] * m; };
  const gain = (S, r, n) => { S.res[r] = clamp(S.res[r] + n, 0, Math.max(cap(S, r), S.res[r])); };
  function cap(S, r) {
    if (r === 'hearts') return 99;
    const n = done(S, 'depot').length * (S.tech.depotx ? 1.5 : 1);
    return D.START.caps[r] + n * (r === 'coal' ? 1200 : 250);
  }
  const mood = (S, h, d = 0) => { S.hope = clamp(S.hope + h, 0, 100); S.disc = clamp(S.disc + d, 0, 100); };
  const lack = (S, cost) => Object.keys(cost).filter((r) => S.res[r] < cost[r]).map((r) => D.RES[r].toLowerCase()).join(' and ');
  const no = (msg) => ({ ok: false, msg });
  const yes = { ok: true };

  function addPeople(S, w, e, c, sick = 0) {
    const fresh = [];
    for (const [k, n] of [['w', w], ['e', e], ['c', c]]) for (let i = 0; i < n; i++) {
      const p = {
        i: S.nid++, k, h: 0, j: null, s: 0, tr: 0, bed: 0, f: Math.floor(rnd(S) * 16), amp: 0,
        n: D.FIRST[Math.floor(rnd(S) * D.FIRST.length)] + ' ' + D.LAST[Math.floor(rnd(S) * D.LAST.length)],
      };
      S.p.push(p); fresh.push(p);
    }
    for (let i = 0; i < sick && fresh.length; i++) fresh[Math.floor(rnd(S) * fresh.length)].s = rnd(S) < 0.25 ? 2 : 1;
    return fresh;
  }

  function newGame(seed = Date.now() % 1e9) {
    const S = {
      v: 1, seed, rs: seed | 0, k: 70, nid: 1, res: { ...D.START.res },
      kiln: { on: true, lit: true, power: 1, range: 1, over: false, stress: 0, crack: 0 },
      b: [], nodes: map.nodes.map((n) => ({ ...n })), p: [], laws: {}, lawAt: 0, tech: {}, rs2: null,
      hope: 55, disc: 12, oxen: 0, oxJob: null, flags: {}, teams: [], sites: {}, out: {}, arrive: [],
      log: [], deaths: [], queue: [], promises: [], stats: { dead: 0, mined: 0, meals: 0 }, ult: {}, over: null,
    };
    for (const id in D.SITES) S.sites[id] = { seen: !!D.SITES[id].start, done: false };
    addPeople(S, D.START.workers, D.START.engineers, D.START.children);
    S.queue.push({ id: 'intro' });
    return S;
  }

  // ---------- temperature ----------
  function tempAt(S, t) {
    const d = t / 24 + 1, K = D.TEMPS;
    let v = K[K.length - 1][1];
    for (let i = 0; i < K.length - 1; i++) if (d >= K[i][0] && d < K[i + 1][0]) {
      v = K[i][1] + (K[i + 1][1] - K[i][1]) * (d - K[i][0]) / (K[i + 1][0] - K[i][0]);
      break;
    }
    const h = t % 24;
    return Math.round(v - (h < 6 || h > 21 ? 3 : 0));
  }
  const outside = (S) => tempAt(S, time(S));
  const band = (T) => D.BANDS.findIndex((b) => T >= b.min);
  const kilnPower = (S) => Math.max(1, S.kiln.power - (S.kiln.crack > 0 ? 1 : 0));
  const kilnHeat = (S) => (S.kiln.lit ? kilnPower(S) * 10 + (S.kiln.over ? 10 : 0) : 0);
  function heated(S, q, r) {
    if (!S.kiln.lit) return false;
    if (hexDist(q, r) <= D.KILN.radius[S.kiln.range]) return true;
    return S.b.some((b) => b.type === 'post' && b.done && b.on && hexDist(q, r, b.q, b.r) <= D.KILN.postRadius);
  }
  function warmth(S, b, T = outside(S)) { // temperature inside a building or at a pile
    const def = D.B[b.type];
    let t = T + (heated(S, b.q, b.r) ? kilnHeat(S) : 0);
    if (!def) return t;
    t += def.ins * 10;
    if (def.cap && S.tech.insul) t += 10;
    if (b.heater && S.kiln.lit) t += 20;
    return t;
  }
  function coalUse(S) {
    const K = D.KILN; let c = 0;
    if (S.kiln.on) {
      c = K.burn[S.kiln.power] * K.rangeCost[S.kiln.range] * (S.kiln.over ? 1.3 : 1);
      c += S.b.filter((b) => b.type === 'post' && b.done && b.on).length * K.postBurn * S.kiln.power * 0.7;
      c += S.b.filter((b) => b.done && b.heater).length * K.heaterBurn;
      if (S.tech.eff) c *= 0.8;
    }
    return c + S.b.filter((b) => b.ox).length * K.oxBurn;
  }

  // ---------- jobs ----------
  const ref = (o) => (o.type ? 'b' : 'n') + o.id;
  const fit = (S, p) => p.s === 0 && !p.amp;
  const free = (S, p) => fit(S, p) && !p.j;
  const suits = (S, p, place) => {
    const def = place.type ? D.B[place.type] : null;
    if (p.k === 'c') return !!(S.laws.kidwork && def && def.kids);
    if (def && def.role === 'e') return p.k === 'e';
    return true;
  };
  function slots(S, o) { return o.type ? D.B[o.type].slots || 0 : D.NODE_INFO[o.kind].slots || 0; }
  function crews(S) {
    const m = {};
    for (const p of S.p) if (p.j) { const c = (m[p.j] = m[p.j] || { all: 0, fit: 0, kids: 0 }); c.all++; if (fit(S, p)) c.fit++; if (p.k === 'c') c.kids++; }
    return m;
  }
  function fill(S, o) {
    const id = ref(o), mine = S.p.filter((p) => p.j === id);
    let n = mine.length;
    while (n > o.want) { const p = mine.find((x) => x.s) || mine[0]; mine.splice(mine.indexOf(p), 1); p.j = null; n--; }
    if (n < o.want) {
      const def = o.type ? D.B[o.type] : null;
      const order = def && def.role === 'e' ? ['e'] : def && def.kids ? ['c', 'w', 'e'] : ['w', 'e'];
      for (const k of order) for (const p of S.p) {
        if (n >= o.want) return;
        if (p.k === k && free(S, p) && suits(S, p, o)) { p.j = id; n++; }
      }
    }
  }
  function setWant(S, o, n) {
    if (o.ox) return no('An Iron Ox works here.');
    o.want = clamp(n, 0, slots(S, o)); fill(S, o); return yes;
  }
  const refill = (S) => { for (const o of [...S.b, ...S.nodes]) if (o.done !== false && slots(S, o)) fill(S, o); };

  function onShift(S, o, h = hour(S)) {
    const def = o.type ? D.B[o.type] : null;
    if (o.ox || o.shift === 2 || (def && def.beds)) return true;
    return o.shift === 1 ? h >= 6 && h < 20 : h >= 8 && h < 18;
  }
  function effOf(S, o, C) { // 0..1+ output factor
    if (o.type && !o.done) return 0;
    if (o.ox) return D.OX.eff * (S.tech.oxx ? 1.35 : 1);
    const c = C[ref(o)]; if (!c || !c.fit) return 0;
    let e = (c.fit - c.kids * 0.3) / slots(S, o);
    e *= D.BANDS[band(warmth(S, o))].eff;
    if (S.laws.volunteers) e *= 1.12;
    if (S.laws.quota) e *= 1.2;
    return e;
  }
  const pilesNear = (S, b) => S.nodes.filter((n) => n.amt > 0 && hexDist(n.q, n.r, b.q, b.r) <= 2);
  function rateOf(S, o, C) { // {res: per hour while on shift}
    const e = effOf(S, o, C), out = {}, t = S.tech;
    if (!e) return out;
    if (!o.type) { if (o.amt > 0) { const i = D.NODE_INFO[o.kind]; out[i.res] = i.rate * i.slots * e * (t.gatherx ? 1.25 : 1); } return out; }
    const def = D.B[o.type];
    if (o.type === 'gather') {
      const P = pilesNear(S, o);
      for (const n of P) { const i = D.NODE_INFO[n.kind]; out[i.res] = (out[i.res] || 0) + i.rate * 1.55 * 10 * e * (t.gatherx ? 1.25 : 1) / P.length; }
    } else if (def.make) {
      let v = def.make[1] * e;
      if ((o.type === 'drill' || o.type === 'mine') && t.drillx) v *= 1.25;
      if ((o.type === 'saw' || o.type === 'steelw') && t.sawx) v *= 1.3;
      if (o.type === 'hothouse' && band(warmth(S, o)) >= 3) v = 0;
      out[def.make[0]] = v;
    } else if (o.type === 'cook') out.cook = 13 * e;
    return out;
  }
  const mealsPer = (S) => (S.laws.soup ? 2.5 : S.laws.sawdust ? 3.2 : 2);
  const trapYield = (S) => 17 * (S.tech.gear ? 1.3 : 1);
  const beds = (S, b) => (b.type === 'medic' && S.laws.crowd ? 9 : D.B[b.type].beds || 0);

  // ---------- commands ----------
  function canPlace(S, type, q, r) {
    const def = D.B[type], t = map.tiles.get(key(q, r));
    if (!t || !t.floor || t.kiln) return no('Nothing can be built there.');
    if (S.b.some((b) => b.q === q && b.r === r)) return no('That ground is taken.');
    const n = S.nodes.find((x) => x.q === q && x.r === r);
    if (def.on) { if (!n || n.kind !== def.on) return no(`Must stand on a ${D.NODE_INFO[def.on].n.toLowerCase()}.`); }
    else if (n && (n.amt > 0 || !n.max)) return no('A resource lies here.');
    return yes;
  }
  function avail(S, type) {
    const def = D.B[type];
    if (def.tech && !S.tech[def.tech]) return no(`Needs research: ${D.T[def.tech].n}.`);
    if (def.law && !S.laws[def.law]) return no(`Needs law: ${D.L[def.law].n}.`);
    if (def.limit && S.b.filter((b) => b.type === type).length >= def.limit) return no('No more of these can be built.');
    return yes;
  }
  function build(S, type, q, r) {
    const def = D.B[type];
    for (const c of [avail(S, type), canPlace(S, type, q, r)]) if (!c.ok) return c;
    if (!can(S, def.cost)) return no(`Not enough ${lack(S, def.cost)}.`);
    pay(S, def.cost);
    const b = { id: S.nid++, type, q, r, prog: 0, need: def.hrs, done: false, want: 0, on: true, heater: false, shift: 0, ox: 0 };
    S.b.push(b); return { ok: true, b };
  }
  function upgrade(S, b) {
    const to = D.B[b.type].up, a = to && avail(S, to);
    if (!to || !b.done) return no('Cannot be upgraded.');
    if (!a.ok) return a;
    if (!can(S, D.B[to].cost)) return no(`Not enough ${lack(S, D.B[to].cost)}.`);
    pay(S, D.B[to].cost); b.upTo = to; b.prog = 0; b.need = D.B[to].hrs; return yes; // people keep living there meanwhile
  }
  function demolish(S, b) {
    for (const p of S.p) { if (p.h === b.id) p.h = 0; if (p.bed === b.id) p.bed = 0; if (p.j === ref(b)) p.j = null; }
    if (b.ox) b.ox = 0;
    if (b.upTo) { const u = D.B[b.upTo].cost; for (const r in u) gain(S, r, u[r]); }
    const c = D.B[b.type].cost; for (const r in c) gain(S, r, r === 'hearts' ? c[r] : Math.floor(c[r] * (b.done ? 0.5 : 1)));
    if (b.type === 'foundry' && S.oxJob) { for (const r in D.OX.cost) gain(S, r, D.OX.cost[r]); S.oxJob = null; }
    S.b.splice(S.b.indexOf(b), 1); return yes;
  }
  const oxFree = (S) => S.oxen - S.b.filter((b) => b.ox).length;
  function setOx(S, b, on) {
    if (!D.B[b.type].ox || !b.done) return no('An Ox cannot work here.');
    if (on && !b.ox) { if (oxFree(S) < 1) return no('No Iron Ox is free.'); setWant(S, b, 0); b.ox = 1; }
    if (!on) b.ox = 0;
    return yes;
  }
  function buildOx(S) {
    if (!done(S, 'foundry').length) return no('Needs an Ox Foundry.');
    if (S.oxJob) return no('The foundry is busy.');
    if (!can(S, D.OX.cost)) return no(`Not enough ${lack(S, D.OX.cost)}.`);
    pay(S, D.OX.cost); S.oxJob = { left: D.OX.hrs }; return yes;
  }
  function setKiln(S, o) {
    const K = S.kiln, t = S.tech;
    if (o.on !== undefined) K.on = o.on;
    if (o.power) { if (o.power > 1 && !t['p' + o.power]) return no('Needs research.'); K.power = o.power; }
    if (o.range) { if (o.range > 1 && !t['r' + o.range]) return no('Needs research.'); K.range = o.range; }
    if (o.over !== undefined) { if (o.over && K.crack > 0) return no('The Kiln is cracked.'); K.over = o.over; }
    K.lit = K.on && S.res.coal > 0; return yes;
  }
  function lawState(S, id) {
    const L = D.L[id];
    if (S.laws[id]) return 'signed';
    if (L.x && S.laws[L.x]) return 'closed';
    if (L.day && day(S) < L.day) return 'later';
    if (L.req && !S.laws[L.req]) return 'locked';
    return 'open';
  }
  function sign(S, id) {
    if (lawState(S, id) !== 'open') return no('That law cannot be signed.');
    if (time(S) < S.lawAt) return no('The city needs time before another law.');
    S.laws[id] = S.k; S.lawAt = time(S) + D.LAW_WAIT;
    if (id === 'cairn') mood(S, 4); if (id === 'vault') mood(S, -5); if (id === 'vow') mood(S, 12); if (id === 'iron') mood(S, 0, -10);
    say(S, `Law signed: ${D.L[id].n}.`, 'law'); return yes;
  }
  const known = (S) => Object.keys(S.tech).length;
  function techState(S, id) {
    const T = D.T[id];
    if (S.tech[id]) return 'known';
    if (known(S) < D.TIER_NEED[T.tier]) return 'tier';
    if (T.req && !S.tech[T.req]) return 'locked';
    if (id === 'foundry' && !S.flags.ox) return 'ox';
    return 'open';
  }
  function research(S, id) {
    if (S.rs2) return no('The shop is already busy.');
    if (!done(S, 'shop').length) return no('Needs a Drafting Shop.');
    if (techState(S, id) !== 'open') return no('Not available yet.');
    if (!can(S, D.T[id].cost)) return no(`Not enough ${lack(S, D.T[id].cost)}.`);
    pay(S, D.T[id].cost); S.rs2 = { id, left: D.T[id].hrs }; return yes;
  }
  function labRate(S, C = crews(S)) {
    const e = done(S, 'shop').filter((b) => onShift(S, b)).map((b) => effOf(S, b, C)).sort((a, b) => b - a);
    let v = 0; e.forEach((x, i) => (v += i ? x * 0.35 : x));
    if (S.laws.apprentice && done(S, 'school').length) v *= 1.15;
    return v;
  }

  // ---------- frontier ----------
  const pos = (id) => (id === 'home' ? D.HOME : D.SITES[id].p);
  function travel(S, a, b) { const A = pos(a), B = pos(b); return Math.max(2, Math.hypot(A[0] - B[0], A[1] - B[1]) / 3 / (S.tech.sleds ? 1.4 : 1)); }
  const maxTeams = (S) => (done(S, 'scouts').length ? (S.tech.team2 ? 2 : 1) : 0);
  function pick(S, n, j) {
    const P = S.p.filter((p) => p.k !== 'c' && free(S, p)).sort((a, b) => (a.k === 'w' ? 0 : 1) - (b.k === 'w' ? 0 : 1)).slice(0, n);
    if (P.length < n) return false;
    P.forEach((p) => { p.j = j; p.h = 0; p.away = 1; }); return true;
  }
  function newTeam(S) {
    if (S.teams.length >= maxTeams(S)) return no(maxTeams(S) ? 'No more teams can be raised.' : 'Needs a Pathfinder Station.');
    const id = S.nid++;
    if (!pick(S, 5, 't' + id)) return no('Needs five healthy citizens without a job.');
    S.p.forEach((p) => { if (p.j === 't' + id) p.away = 0; });
    S.teams.push({ id, at: 'home', to: null, left: 0, total: 0, loot: {} }); return yes;
  }
  function send(S, team, to) {
    if (team.to) return no('The team is already travelling.');
    if (to !== 'home' && !S.sites[to].seen) return no('Unknown place.');
    if (to === team.at) return no('Already there.');
    if (to !== 'home' && outside(S) <= -65) return no('Nobody can travel in this cold.');
    team.total = team.left = travel(S, team.at, to); team.to = to;
    S.p.forEach((p) => { if (p.j === 't' + team.id) { p.away = 1; p.h = 0; } });
    return yes;
  }
  const crewsOut = (S) => Object.keys(S.out).length;
  function openOut(S, site) {
    const s = D.SITES[site];
    if (!s.out || !S.sites[site].done) return no('Pathfinders must explore this place first.');
    if (S.out[site]) return no('A crew is already there.');
    if (crewsOut(S) >= done(S, 'yard').length) return no('Needs a free Caravan Yard.');
    if (outside(S) <= -55) return no('Too cold to set out.');
    if (!pick(S, 10, 'o:' + site)) return no('Needs ten healthy citizens without a job.');
    S.out[site] = { left: travel(S, 'home', site), back: false }; S.flags.outpost = 1; return yes;
  }
  function recall(S, site) { const o = S.out[site]; if (!o || o.back) return no('Nobody to recall.'); o.left = travel(S, 'home', site) - (o.left || 0); o.back = true; return yes; }
  const homecoming = (S, j) => S.p.forEach((p) => { if (p.j === j) { p.j = null; p.away = 0; } });

  // ---------- death and illness ----------
  function die(S, p, why) {
    S.p.splice(S.p.indexOf(p), 1); S.stats.dead++; S.deaths.push(S.k);
    const soft = S.laws.cairn && done(S, 'cairn').length ? 0.5 : 1;
    mood(S, -1.5 * soft, 0.8);
    say(S, `${p.n} ${why}.`, 'bad');
  }
  function lose(S, reason) { if (!S.over) S.over = { win: false, reason }; }

  // ---------- mood ----------
  function factors(S, C = crews(S)) {
    const H = [], X = [], P = S.p.filter((p) => !p.away), n = Math.max(1, P.length), L = S.laws;
    const share = (f) => P.filter(f).length / n;
    const bandOf = {}; for (const b of S.b) if (D.B[b.type].cap) bandOf[b.id] = band(warmth(S, b));
    const homeless = share((p) => !p.h && !p.bed), hungry = share((p) => p.f > 34), sick = share((p) => p.s);
    const cosy = share((p) => p.h && bandOf[p.h] === 0);
    const cold = P.reduce((a, p) => a + (p.h ? Math.max(0, bandOf[p.h] - 1) : 0), 0) / n;
    const add = (A, label, v) => { v = Math.round(v * 10) / 10; if (Math.abs(v) >= 0.5) A.push([label, v]); };
    add(H, 'A fire to gather round', 40); add(X, 'Hard living', 15);
    if (day(S) <= 3) add(H, 'Safe arrival', 8);
    add(H, 'Cosy homes', cosy * 12); add(H, 'Sleeping outside', -homeless * 28); add(X, 'Sleeping outside', homeless * 38);
    add(H, 'Hunger', -hungry * 30); add(X, 'Hunger', hungry * 50);
    add(H, 'Cold homes', -Math.min(22, cold * 9)); add(X, 'Cold homes', Math.min(34, cold * 16));
    add(H, 'Sickness', -sick * 32); add(X, 'Sickness', sick * 22);
    const dead = S.deaths.filter((k) => S.k - k < 720).length;
    add(H, 'Recent deaths', -Math.min(28, dead * 1.1 * (L.cairn && done(S, 'cairn').length ? 0.5 : 1)));
    const work = [...S.b, ...S.nodes].filter((o) => C[ref(o)] && !D.B[o.type]?.beds);
    const coldWork = work.reduce((a, o) => a + (band(warmth(S, o)) >= 3 ? C[ref(o)].fit : 0), 0) / n;
    add(X, 'Bitter workplaces', coldWork * 40);
    add(X, 'Long shifts', work.filter((o) => o.shift === 1).reduce((a, o) => a + C[ref(o)].all, 0) / n * 26);
    add(X, 'All-hours shifts', work.filter((o) => o.shift === 2).reduce((a, o) => a + C[ref(o)].all, 0) / n * 75);
    if (L.kidwork) { add(H, 'Children at work', -7); add(X, 'Children at work', 3); }
    if (L.school) { const kids = P.filter((p) => p.k === 'c').length, cp = done(S, 'school').length * 20; add(H, 'Winter School', kids ? Math.min(1, cp / kids) * 9 : 0); add(X, 'Children left idle', cp ? 0 : 5); }
    if (L.soup) add(X, 'Thin broth', 5); if (L.sawdust) { add(X, 'Bark flour', 9); add(H, 'Bark flour', -3); }
    if (L.knife) add(H, "Surgeon's knives", -3); if (L.crowd) add(X, 'Close wards', 4); if (L.vault) add(H, 'The Ice Vault', -4);
    add(X, 'Songhouse', -done(S, 'song').length * 9); add(H, 'Assembly Hall', done(S, 'hall').length * 9); add(X, 'Warden Posts', -done(S, 'watch').length * 11);
    if (L.ledgers) { add(H, 'Open ledgers', 6); add(X, 'Open ledgers', -6); }
    if (L.vow) add(H, 'The Common Vow', 18); if (L.curfew) { add(X, 'Curfew', -8); add(H, 'Curfew', -4); }
    if (L.quota) add(H, 'Quotas', -5); if (L.iron) add(X, 'Iron Rule', -10);
    if (S.flags.ox) add(H, 'An Iron Ox in the yard', 3);
    if (S.flags.storm && time(S) < 17.75 * 24) add(H, 'Fear of the Hollow Night', -12);
    if (S.flags.speech) add(H, 'You told them the truth', 6);
    return { hope: H, disc: X };
  }
  const sum = (A) => clamp(A.reduce((a, x) => a + x[1], 0), 0, 100);

  // ---------- ticking ----------
  function hourly(S) {
    const T = outside(S), t = time(S), h = Math.round(hour(S)) % 24;
    // housing: move people into the warmest free bed
    const count = {}; for (const p of S.p) if (p.h) count[p.h] = (count[p.h] || 0) + 1;
    const homes = S.b.filter((b) => b.done && D.B[b.type].cap).sort((a, b) => warmth(S, b, T) - warmth(S, a, T));
    for (const p of S.p) if (!p.h && !p.away) {
      const b = homes.find((x) => (count[x.id] || 0) < 10);
      if (b) { p.h = b.id; count[b.id] = (count[b.id] || 0) + 1; }
    }
    if (S.laws.limbs) for (const p of S.p) if (p.amp && S.res.steel >= 6) { p.amp = 0; S.res.steel -= 6; say(S, `${p.n} is back on two feet of brass.`, 'good'); }

    // beds
    for (const p of S.p) if (p.bed && (!bld(S, p.bed) || !p.s)) p.bed = 0;
    const wards = S.b.filter((b) => b.done && D.B[b.type].beds).sort((a, b) => (D.B[b.type].grave || 0) - (D.B[a.type].grave || 0));
    const used = {}; for (const p of S.p) if (p.bed) used[p.bed] = (used[p.bed] || 0) + 1;
    const ill = S.p.filter((p) => p.s && !p.bed && !p.away).sort((a, b) => b.s - a.s);
    for (const p of ill) {
      const w = wards.find((b) => (used[b.id] || 0) < beds(S, b) && (p.s === 1 || D.B[b.type].grave || S.laws.knife || S.laws.vigil));
      if (w) { p.bed = w.id; used[w.id] = (used[w.id] || 0) + 1; }
    }
    // A free infirmary bed takes a gravely ill patient from a post that cannot cure them.
    for (const w of wards) if (D.B[w.type].grave) for (const p of S.p) {
      if ((used[w.id] || 0) >= beds(S, w)) break;
      const at = p.s === 2 && p.bed && bld(S, p.bed);
      if (at && !D.B[at.type].grave) { used[at.id]--; p.bed = w.id; used[w.id] = (used[w.id] || 0) + 1; }
    }
    const C = crews(S);
    for (const w of wards) {
      let e = effOf(S, w, C);
      if (S.tech.kit) e *= 1.35; if (S.laws.vault) e *= 1.2; if (S.laws.crowd && w.type === 'medic') e *= 0.85;
      if (S.laws.apprentice && done(S, 'school').length) e *= 1.15;
      w.eff = e;
    }

    const warm = {}, places = {};
    for (const b of S.b) { warm[b.id] = warmth(S, b, T); places['b' + b.id] = b; } for (const n of S.nodes) places['n' + n.id] = n;
    const camp = T + (S.kiln.lit ? kilnHeat(S) : 0) - 10;
    for (const p of [...S.p]) {
      p.f++;
      if (p.away) { if (p.f > 24) p.f = 10; continue; } // crews carry their own food
      // food
      if (h >= 7 && h <= 21 && p.f >= 20) {
        if (S.res.meals >= 1) { S.res.meals--; S.stats.meals++; p.f = 0; if (S.laws.sawdust && p.s === 0 && rnd(S) < 0.012) p.s = 1; }
        else if (p.f >= 26 && S.res.raw >= 1) { S.res.raw--; p.f = 0; if (p.s === 0 && rnd(S) < 0.05) p.s = 1; }
      }
      if (p.f > 80 && rnd(S) < 0.012) { die(S, p, 'starved'); continue; }
      // cold
      const o = p.j && places[p.j], atWork = o && p.s === 0 && onShift(S, o, h);
      let env = p.bed ? warm[p.bed] : atWork ? (o.type ? warm[o.id] : warmth(S, o, T)) : p.h ? warm[p.h] : camp;
      const kidSafe = p.k === 'c' && S.laws.school && done(S, 'school').length && h >= 8 && h < 18;
      if (kidSafe) env = Math.max(env, -15);
      const bi = band(env);
      let risk = D.BANDS[bi].sick * (p.f > 34 ? 1.8 : 1) * (p.k === 'c' ? 1.2 : 1);
      if (atWork && o.shift === 2) risk = risk * 1.5 + 0.03; else if (atWork && o.shift === 1) risk *= 1.15;
      if (p.s === 0) { if (rnd(S) < risk / 24) { p.s = 1; p.tr = 0; } }
      else if (p.bed) {
        const w = places['b' + p.bed], cures = p.s === 1 || D.B[w.type].grave || S.laws.knife;
        if (cures) p.tr += w.eff;
        if (p.tr >= (p.s === 1 ? 18 : 36)) {
          if (p.s === 2 && !D.B[w.type].grave && rnd(S) < 0.34) { p.amp = 1; say(S, `${p.n} lived, but lost a limb.`, 'bad'); }
          p.s = 0; p.tr = 0; p.bed = 0;
        } else if (p.s === 2 && !S.laws.vigil && rnd(S) < (w.eff > 0.3 ? 0.04 : 0.12) / 24) { die(S, p, 'died on the ward'); continue; }
      } else {
        const worse = [0.06, 0.1, 0.16, 0.24, 0.4, 0.7][bi];
        if (p.s === 1) { if (rnd(S) < worse / 24) { p.s = 2; p.tr = 0; } else if (bi <= 1 && rnd(S) < 0.12 / 24) p.s = 0; }
        else if (rnd(S) < (0.12 + worse * 0.6) / 24) { die(S, p, 'died untreated'); continue; }
      }
      if (bi === 5 && rnd(S) < 0.35 / 24) die(S, p, 'froze to death');
    }
    refill(S);

    // trappers return in the evening
    if (h === 18) for (const b of done(S, 'lodge')) {
      const c = C['b' + b.id]; if (!c || !c.fit) continue;
      if (T <= -55) { if (!S.flags.noTrap) { S.flags.noTrap = 1; say(S, 'The trappers refuse to go out. Nothing is alive out there.', 'bad'); } continue; }
      gain(S, 'raw', trapYield(S) * c.fit / 10 * (b.shift ? 1.25 : 1) * (S.laws.quota ? 1.2 : 1) * (S.laws.volunteers ? 1.12 : 1));
    }
    // outposts
    for (const site in S.out) {
      const o = S.out[site], def = D.SITES[site];
      if (o.left > 0) { o.left--; if (o.left <= 0) { o.left = 0; if (o.back) { homecoming(S, 'o:' + site); delete S.out[site]; say(S, `The crew from ${def.n} is home.`, 'good'); } else say(S, `Our crew has reached ${def.n}.`, 'good'); } }
      else if (h === 12) { const r = def.out.res; gain(S, r, def.out.amt); say(S, `Caravan in from ${def.n}: ${def.out.n.replace(' a day', '')}.`, 'good'); }
    }
    if (t >= 17 * 24 + 6 && !S.flags.recall) { S.flags.recall = 1; for (const s in S.out) if (!S.out[s].back) recall(S, s); if (crewsOut(S)) say(S, 'The caravans are turning for home ahead of the storm.', 'bad'); }
    // teams
    for (const m of [...S.teams]) if (m.to) {
      m.left--;
      if (T <= -75 && rnd(S) < 0.12) { S.teams.splice(S.teams.indexOf(m), 1); S.p.filter((p) => p.j === 't' + m.id).forEach((p) => die(S, p, 'was lost in the Frontier')); continue; }
      if (m.left <= 0) {
        m.at = m.to; m.to = null;
        if (m.at === 'home') {
          for (const r in m.loot) gain(S, r, m.loot[r]);
          const L = Object.keys(m.loot).map((r) => `${m.loot[r]} ${D.RES[r].toLowerCase()}`).join(', ');
          say(S, `The Pathfinders are home${L ? ' with ' + L : ''}.`, 'good'); m.loot = {};
          S.p.forEach((p) => { if (p.j === 't' + m.id) p.away = 0; });
        } else if (!S.sites[m.at].done) S.queue.push({ id: 'site', site: m.at, team: m.id });
      }
    }
    for (const a of [...S.arrive]) if (--a.left <= 0) {
      S.arrive.splice(S.arrive.indexOf(a), 1); addPeople(S, a.w, a.e, a.c, a.sick); say(S, `${a.w + a.e + a.c} newcomers have reached the gate.`, 'good');
    }

    // mood drifts towards the sum of its causes
    const F = factors(S, C);
    S.hope = clamp(S.hope + (sum(F.hope) - S.hope) * 0.032, 0, 100);
    S.disc = clamp(S.disc + (sum(F.disc) - S.disc) * 0.032, 0, 100);
    if (S.laws.iron) S.hope = Math.max(S.hope, 12);
    for (const [k, bad, text] of [['hope', S.hope <= 10, 'The city has lost all hope.'], ['disc', S.disc >= 88, 'The city turned on you.']]) {
      if (!bad) { if (S.ult[k]) { delete S.ult[k]; say(S, 'The crowd at your door has gone home.', 'good'); } }
      else if (!S.ult[k]) { S.ult[k] = t + 48; S.queue.push({ id: k === 'hope' ? 'despair' : 'revolt' }); }
      else if (t >= S.ult[k]) lose(S, text);
    }
    for (const q of [...S.promises]) {
      const P = EH.PROMISES[q.id], ok = P.check(S);
      if (ok || t >= q.by) {
        S.promises.splice(S.promises.indexOf(q), 1);
        if (ok) { mood(S, 8, -6); say(S, `Promise kept: ${P.n}.`, 'good'); } else { mood(S, -10, 12); say(S, `Promise broken: ${P.n}.`, 'bad'); }
      }
    }
    if (S.p.length < 20) lose(S, 'Too few are left to keep the Kiln burning.');
    EH.checkEvents(S);
    if (t >= D.END_HOUR && !S.over) S.over = { win: true };
  }

  function tick(S) {
    if (S.over || S.queue.length) return;
    S.k++;
    const K = S.kiln, C = crews(S), h = hour(S);
    // Kiln
    const use = coalUse(S) * DT;
    if (S.res.coal >= use) { S.res.coal -= use; if (K.on && !K.lit) { K.lit = true; say(S, 'The Kiln is burning again.', 'good'); } if (!K.on) K.lit = false; }
    else { S.res.coal = 0; if (K.lit) { K.lit = false; say(S, 'The Kiln has gone dark. There is no coal.', 'bad'); } }
    if (K.crack > 0) K.crack -= DT;
    if (K.over && K.lit) {
      K.stress += (S.tech.valves ? 1.9 : 3.8) * DT;
      if (K.stress >= 100) {
        K.over = false; K.crack = 24; K.stress = 55; mood(S, -8, 8);
        S.p.filter((p) => fit(S, p) && !p.away).slice(0, 6).forEach((p) => (p.s = 2));
        say(S, 'The Kiln has cracked! Six are badly burned and it runs one level weaker for a day.', 'bad');
      }
    } else K.stress = Math.max(0, K.stress - 3 * DT);

    // Work
    for (const o of S.nodes) if (o.want && o.amt > 0 && onShift(S, o)) {
      const R = rateOf(S, o, C);
      for (const r in R) { const n = Math.min(o.amt, R[r] * DT); o.amt -= n; gain(S, r, n); if (r === 'coal') S.stats.mined += n; }
      if (o.amt <= 0.01) { o.amt = 0; o.want = 0; S.p.forEach((p) => { if (p.j === 'n' + o.id) p.j = null; }); say(S, `${D.NODE_INFO[o.kind].n} worked out. Its crew is idle.`); }
    }
    for (const b of S.b) if (b.done && (b.want || b.ox) && onShift(S, b)) {
      const R = rateOf(S, b, C);
      for (const r in R) {
        let n = R[r] * DT;
        if (r === 'cook') { n = Math.min(n, S.res.raw, Math.max(0, cap(S, 'meals') - S.res.meals) / mealsPer(S)); S.res.raw -= n; S.res.meals += n * mealsPer(S); continue; }
        if (b.type === 'gather') { const P = pilesNear(S, b).filter((x) => D.NODE_INFO[x.kind].res === r); const tot = P.reduce((a, x) => a + x.amt, 0); n = Math.min(n, tot); P.forEach((x) => (x.amt = Math.max(0, x.amt - n / P.length))); }
        if (r === 'coal') S.stats.mined += n;
        gain(S, r, n);
      }
      if (b.type === 'gather' && !pilesNear(S, b).length) { b.want = 0; S.p.forEach((p) => { if (p.j === 'b' + b.id) p.j = null; }); say(S, 'A Gathering Hut has nothing left in reach.'); }
    }
    // Research
    if (S.rs2) {
      S.rs2.left -= labRate(S, C) * DT;
      if (S.rs2.left <= 0) { const id = S.rs2.id; S.tech[id] = S.k; S.rs2 = null; say(S, `Research finished: ${D.T[id].n}.`, 'good'); }
    }
    if (S.oxJob) { S.oxJob.left -= DT; if (S.oxJob.left <= 0) { S.oxJob = null; S.oxen++; say(S, 'A new Iron Ox walks out of the foundry.', 'good'); } }
    // Construction: idle hands by day, everyone for a while after work
    let hands = 0;
    if (h >= 7 && h < 18) hands = S.p.filter((p) => p.k !== 'c' && free(S, p)).length;
    else if (h >= 18 && h < 22) hands = S.p.filter((p) => p.k !== 'c' && fit(S, p) && !p.away).length * 0.35;
    if (outside(S) < -75) hands *= 0.3;
    for (const b of S.b) {
      if (hands <= 0) break;
      if (b.done && !b.upTo) continue;
      const n = Math.min(10, hands); hands -= n; b.prog += n * DT; b.busy = S.k;
      if (b.prog >= b.need) {
        if (b.upTo) { b.type = b.upTo; delete b.upTo; } else b.done = true;
        b.want = 0; b.prog = b.need;
        say(S, `${D.B[b.type].n} finished.`, 'good');
        const def = D.B[b.type]; if (def.slots) setWant(S, b, def.slots);
      }
    }
    if (S.k % 10 === 0) hourly(S);
  }

  Object.assign(EH, {
    map, key, hexDist, clamp, rnd, time, day, hour, bld, done, say, can, cap, gain, mood, addPeople, newGame, tempAt, outside,
    band, kilnHeat, kilnPower, heated, warmth, coalUse, ref, fit, free, slots, crews, setWant, onShift, effOf, rateOf, pilesNear, mealsPer,
    trapYield, beds, canPlace, avail, build, upgrade, demolish, oxFree, setOx, buildOx, setKiln, lawState, sign, known, techState,
    research, labRate, travel, maxTeams, newTeam, send, openOut, recall, crewsOut, die, factors, sum, tick,
  });
})();
