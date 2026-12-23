// Interface, input, saving and the main loop.
(() => {
  const D = EH.D, R = EH.R, A = EH.A, $ = (id) => document.getElementById(id);
  const SAVE = 'emberhold.save.1', TPS = 240 / 90; // 90 seconds a day at normal speed
  let S, playing = false, speed = 1, last = 1, tray = null, cat = 'Homes', screen = null, site = null, acc = 0, down = false, seenLog = 0;

  const ICON = {
    coal: '<path d="M3 13l3-7 6-3 5 5-1 7-7 2z" fill="#4b5460"/><path d="M6 6l3 4 8-2M9 10l0 7" stroke="#8b97a5" fill="none"/>',
    wood: '<path d="M2 12l11-7 4 3-11 7z" fill="#a9794f"/><ellipse cx="4.6" cy="13.4" rx="2.6" ry="2.4" fill="#dcb98c"/>',
    steel: '<path d="M2 13l4-6h9l3 6z" fill="#9aa8b5"/><path d="M6 7l2 6M15 7l-1 6" stroke="#5d6a76"/>',
    raw: '<path d="M3 10c3-6 9-6 11-2l4-3v9l-4-3c-2 5-8 5-11-1z" fill="#d98d74"/><circle cx="7" cy="9" r="1" fill="#1b222b"/>',
    meals: '<path d="M2 9h15c0 5-3 7-7.500 7S2 14 2 9z" fill="#e0b566"/><path d="M7 7c-1-2 1-2 0-4M11 7c-1-2 1-2 0-4" stroke="#cfd6dc" fill="none"/>',
    hearts: '<circle cx="9.500" cy="9.500" r="7" fill="#b98a45"/><circle cx="9.500" cy="9.500" r="3.500" fill="#ff8a45"/><path d="M9.500 1v3M9.500 15v3M1 9.500h3M15 9.500h3" stroke="#e8cf9a" stroke-width="2"/>',
    people: '<circle cx="9.500" cy="5" r="3.200" fill="#e6c9a8"/><path d="M3 18c0-6 2-9 6.500-9S16 12 16 18z" fill="#7f95a8"/>',
  };
  const ic = (n) => `<svg class="i" viewBox="0 0 19 19" aria-hidden="true">${ICON[n]}</svg>`;
  const n0 = (v) => Math.floor(v).toLocaleString('en');
  const sg = (v) => (v > 0 ? '+' : v < 0 ? '−' : '') + Math.abs(Math.round(v)).toLocaleString('en');
  const cost = (c) => Object.keys(c).map((r) => `<span class="${S.res[r] < c[r] ? 'bad' : ''}">${c[r]} ${r === 'hearts' ? (c[r] > 1 ? 'hearts' : 'heart') : D.RES[r].toLowerCase()}</span>`).join(', ');
  const btn = (act, label, o = {}) => `<button data-a="${act}" ${o.off ? 'disabled' : ''} class="${o.c || ''}" ${o.t ? `title="${o.t}"` : ''} ${o.x || ''}>${label}</button>`;
  const pill = (T) => { const b = EH.band(T); return `<span class="pill ${b >= 3 ? 'w' : ''}" style="background:${D.BANDS[b].c}">${D.BANDS[b].n} ${T}°</span>`; };
  const clock = (h) => `${String(Math.floor(h + 0.001)).padStart(2, '0')}:00`;
  function set(id, html) { // replace only what changed, never mid-click, and keep keyboard focus
    const el = $(id); if (el._h === html || (down && el._h)) return;
    const f = document.activeElement, a = f && el.contains(f) && f.dataset.a, sc = el.querySelector('.items,.dlg'), sx = sc && [sc.scrollLeft, sc.scrollTop];
    el.innerHTML = el._h = html; const s2 = el.querySelector('.items,.dlg'); if (sx && s2) { s2.scrollLeft = sx[0]; s2.scrollTop = sx[1]; }
    if (a) { const n = el.querySelector(`[data-a="${CSS.escape(a)}"]`); if (n) n.focus({ preventScroll: true }); }
  }
  let toastT; const toast = (m) => { $('toast').textContent = m; $('toast').classList.add('show'); clearTimeout(toastT); toastT = setTimeout(() => $('toast').classList.remove('show'), 2400); };
  const tell = (r, good = 'click') => { if (r.ok) A.sfx(good); else { A.sfx('no'); toast(r.msg); } return r.ok; };

  function flows() { // expected change over the next day at current settings
    const C = EH.crews(S), f = { coal: -24 * (S.kiln.on ? EH.coalUse(S) : 0), wood: 0, steel: 0, raw: 0, meals: -S.p.filter((p) => !p.away).length, hearts: 0 };
    for (const o of [...S.nodes.filter((n) => n.want), ...S.b.filter((b) => b.done)]) { const h = o.ox || o.shift === 2 ? 24 : o.shift === 1 ? 14 : 10, r = EH.rateOf(S, o, C); for (const k in r) if (k !== 'cook') f[k] += r[k] * h; if (o.type === 'lodge' && C['b' + o.id] && EH.outside(S) > -55) f.raw += EH.trapYield(S) * C['b' + o.id].fit / 10; }
    for (const s in S.out) if (!S.out[s].left) f[D.SITES[s].out.res] += D.SITES[s].out.amt;
    const cook = EH.done(S, 'cook').reduce((a, b) => a + (EH.rateOf(S, b, C).cook || 0) * (b.shift === 1 ? 14 : b.shift === 2 ? 24 : 10), 0), used = Math.min(cook, S.res.raw + Math.max(0, f.raw)); f.raw -= used; f.meals += used * EH.mealsPer(S);
    return f;
  }
  function forecast() {
    const t = EH.time(S), span = S.flags.mast ? Math.max(48, D.END_HOUR - t) : 72, P = [];
    for (let i = 0; i <= 42; i++) P.push(EH.tempAt(S, Math.floor((t + span * i / 42) / 24) * 24 + 12 + ((t + span * i / 42) % 24) * 0.01));
    const lo = Math.min(...P, -40), hi = Math.max(...P, -20), y = (v) => 8 + (hi - v) / (hi - lo || 1) * 24, end = P[42];
    return `<svg class="fc" viewBox="0 0 210 46" role="img" aria-label="Forecast: ${end} degrees in ${Math.round(span / 24)} days"><path d="M${P.map((v, i) => `${(i * 4).toFixed(0)} ${y(v).toFixed(1)}`).join('L')}" fill="none" stroke="#9fd0e0" stroke-width="2"/><text x="174" y="${y(end) + 4}" font-size="13" fill="#ece4d2">${end}°</text><text x="0" y="45" font-size="11" fill="#a9b3bd">now</text><text x="168" y="45" font-size="11" fill="#a9b3bd" text-anchor="end">${Math.round(span / 24)} days</text></svg>`;
  }

  function drawTop() {
    const f = flows(), T = EH.outside(S), h = EH.hour(S);
    const res = Object.keys(D.RES).map((r) => { const full = r !== 'hearts' && S.res[r] >= EH.cap(S, r) - 1; return `<div title="${D.RES[r]}: holds ${n0(EH.cap(S, r))}. The small figure is the expected change per day.">${ic(r)} <b class="num">${n0(S.res[r])}</b><small class="${full ? '' : f[r] < -0.5 && S.res[r] < -f[r] * 1.2 ? 'bad' : ''}">${full ? 'full' : r === 'hearts' && !f[r] ? 'hearts' : sg(f[r]) + '/day'}</small></div>`; }).join('');
    const w = S.p.filter((p) => EH.free(S, p) && p.k === 'w').length, e = S.p.filter((p) => EH.free(S, p) && p.k === 'e').length;
    set('top', `<div class="res">${res}<div title="Population, and healthy people without a job">${ic('people')} <b class="num">${S.p.length}</b><small>${w}w ${e}e free</small></div></div>
      <div class="sky"><div><div class="day">${EH.day(S) > D.LAST_DAY ? 'Before dawn, day 21' : `Day ${EH.day(S)} of ${D.LAST_DAY}`}</div><span class="num">${clock(h)}</span> <small>${!speed ? '<b class="why">Paused</b>' : h >= 8 && h < 18 ? 'work hours' : 'off shift'}</small></div><div class="t">${T}°</div>${forecast()}</div>
      <div class="time">${btn('sp:0', 'II', { c: speed === 0 ? 'on' : '', t: 'Pause (Space)' })}${[1, 2, 4].map((v, i) => btn('sp:' + v, `${v}×`, { c: speed === v ? 'on' : '', t: `Speed (${i + 1})` })).join('')}${btn('menu', 'Menu')}</div>`);
  }
  const STEPS = [
    ['The clock is paused. Give orders, then press Space', () => S.k > 72],
    ['Click a coal spill and send workers to it', () => S.nodes.some((n) => n.kind === 'coal' && n.want) || S.b.some((b) => ['drill', 'mine', 'gather'].includes(b.type))],
    ['Send workers to the timber and scrap piles', () => S.nodes.some((n) => n.kind === 'wood' && n.want) || S.b.some((b) => b.type === 'saw')],
    ['Build Canvas Lodges until everyone has a bed', () => S.p.every((p) => p.h || p.away || p.bed)],
    ['Build a Cookhouse', () => EH.done(S, 'cook').length], ["Build Trappers' Lodges for raw food", () => EH.done(S, 'lodge').length],
    ['Sign a law', () => Object.keys(S.laws).length], ['Build a Drafting Shop and start research', () => S.rs2 || EH.known(S)],
    ['Build a Medic Post', () => EH.done(S, 'medic').length || EH.done(S, 'infirm').length],
    ['Research and build a Seam Drill', () => EH.done(S, 'drill').length || EH.done(S, 'mine').length],
    ['Research Pathfinders and explore the Frontier', () => S.sites.convoy.done], ['Bring home an Iron Ox from Heron Lock', () => S.flags.ox],
    ['Set up a Caravan Yard outpost', () => S.flags.outpost || S.flags.recall], ['Stockpile coal, meals and better homes for the Hollow Night', () => S.flags.recall], ['Keep the Kiln burning until dawn on day 21', () => !S.flags.recall],
  ];
  function alerts() {
    const L = [], P = S.p.filter((p) => !p.away), use = EH.coalUse(S), no = P.filter((p) => !p.h && !p.bed).length, sick = P.filter((p) => p.s), nobed = sick.filter((p) => !p.bed).length, hungry = P.filter((p) => p.f > 34).length;
    if (!S.kiln.lit) L.push(['The Kiln is out', 1]); else if (use && S.res.coal / use < 24) L.push([`Coal for ${Math.floor(S.res.coal / use)} hours`, 1]);
    if (no) L.push([`${no} without a bed`, 1]); if (hungry) L.push([`${hungry} going hungry`, 1]);
    if (sick.length) L.push([`${sick.length} ill, ${sick.filter((p) => p.s === 2).length} gravely${nobed ? `, ${nobed} untreated` : ''}`, nobed]);
    if (S.kiln.stress > 60) L.push([`Kiln strain ${Math.round(S.kiln.stress)}%`, 1]); if (S.kiln.crack > 0) L.push([`Kiln weakened for ${Math.ceil(S.kiln.crack)} hours`, 1]);
    for (const k in S.ult) L.push([`${k === 'hope' ? 'Restore hope' : 'Calm the city'} within ${Math.max(0, Math.ceil(S.ult[k] - EH.time(S)))} hours`, 1]);
    for (const q of S.promises) L.push([`Promised: ${EH.PROMISES[q.id].n}, ${Math.ceil(q.by - EH.time(S))} hours left`, 0]);
    if (S.rs2) L.push([`Researching ${D.T[S.rs2.id].n}: ${Math.ceil(100 - S.rs2.left / D.T[S.rs2.id].hrs * 100)}%`, 0]);
    if (EH.oxFree(S)) L.push([`${EH.oxFree(S)} Iron Ox free`, 0]);
    return L;
  }
  function drawLeft() {
    const bar = (l, v, c) => `<span>${l} <b class="num">${Math.round(v)}</b></span><div class="bar"><i style="width:${v}%;background:${c}"></i></div>`;
    const todo = STEPS.filter((s) => !s[1]()).slice(0, 3), al = alerts();
    set('left', `<button class="meter" data-a="open:mood" title="See what is moving these">${bar('Hope', S.hope, '#9fd0e0')}${bar('Unrest', S.disc, '#ef7f6d')}</button>
      ${al.length ? `<div>${al.map((a) => `<div class="alert ${a[1] ? 'bad' : ''}">${a[0]}</div>`).join('')}</div>` : ''}
      <div class="steps"><h3>Next steps</h3><ul class="todo">${todo.map((s) => `<li>${s[0]}</li>`).join('')}</ul></div>
      ${S.log.length ? '<div class="log">' : '<div hidden>'}${S.log.slice(-6).reverse().map((l) => `<p class="${l.tone}">${l.text}</p>`).join('')}</div>`);
  }

  function crewRow(o, C) {
    const c = C[EH.ref(o)] || { all: 0, fit: 0 }, mx = EH.slots(S, o), eng = o.type && D.B[o.type].role === 'e';
    return `<div class="row"><span>${eng ? 'Engineers' : 'Crew'} <b class="num">${c.fit}</b> of ${mx}${c.all > c.fit ? ` <small class="bad">${c.all - c.fit} ill</small>` : ''}</span><span>${btn('w:0', 'None')}${btn('w:-', '−', { t: 'Fewer' })}${btn('w:+', '+', { t: 'More' })}${btn('w:max', 'Full')}</span></div>${o.want > c.all ? `<p class="bad">Short of ${o.want - c.all} free ${eng ? 'engineers' : 'people'}.</p>` : ''}`;
  }
  function drawRight() {
    const s = R.sel; if (!s) return set('right', '');
    const C = EH.crews(S), x = btn('close', '×', { t: 'Close (Esc)' }); let h = '';
    if (s.kiln) {
      const K = S.kiln, use = EH.coalUse(S), lv = (k, n) => [1, 2, 3, 4].map((v) => btn(`${n}:${v}`, v, { c: K[k] === v ? 'on' : '', off: v > 1 && !S.tech[n + v], t: v > 1 && !S.tech[n + v] ? 'Needs research' : '' })).join('');
      h = `<h2>The Kiln ${x}</h2><p>${K.lit ? `Burning ${use.toFixed(1)} coal an hour. Coal in store lasts <b>${use ? (S.res.coal / use / 24).toFixed(1) : '∞'} days</b>.` : '<b class="bad">Dark and cold.</b>'}</p>
        <div class="row"><span>Fire</span><span>${btn('kiln', K.on ? 'Lit' : 'Out', { c: K.on ? 'on' : '' })}</span></div>
        <div class="row"><span>Power <small>+${EH.kilnHeat(S)}°</small></span><span>${lv('power', 'p')}</span></div><div class="row"><span>Range <small>${D.KILN.radius[K.range]} tiles</small></span><span>${lv('range', 'r')}</span></div>
        <div class="row"><span>Overdrive <small>+10°, 30% more coal</small></span><span>${btn('over', K.over ? 'On' : 'Off', { c: K.over ? 'on' : '' })}</span></div>
        <div class="meter"><span>Strain ${Math.round(K.stress)}%</span><div class="bar"><i style="width:${K.stress}%;background:${K.stress > 60 ? '#ef7f6d' : '#f2c14e'}"></i></div></div><p class="dim">At 100% the Kiln cracks: six are burned and it runs weaker for a day.</p>`;
    } else if (!s.o.type) {
      const n = s.o, i = D.NODE_INFO[n.kind]; const r = EH.rateOf(S, n, C)[i.res] || 0;
      h = `<h2>${i.n} ${x}</h2><p>${i.d}</p>${i.res ? `<p><b class="num">${n0(n.amt)}</b> ${D.RES[i.res].toLowerCase()} left. ${pill(EH.warmth(S, n))}</p>${crewRow(n, C)}<p class="dim">About ${Math.round(r * 10)} ${D.RES[i.res].toLowerCase()} a day.</p>` : ''}`;
    } else {
      const b = s.o, d = D.B[b.type], T = EH.warmth(S, b);
      h = `<h2>${d.n} ${x}</h2><p>${d.d}</p>`;
      if (!b.done) h += `<p>Under construction: ${Math.floor(b.prog / b.need * 100)}%. Free hands build by day; everyone helps after work.</p>`;
      else {
        if (d.cap || d.slots) h += `<p>${pill(T)} ${EH.heated(S, b.q, b.r) ? '' : '<small>outside the Kiln\'s reach</small>'}</p>`;
        if (d.cap) h += `<p>${S.p.filter((p) => p.h === b.id).length} of ${d.cap} beds taken.</p>`;
        if (d.beds) { const u = S.p.filter((p) => p.bed === b.id); h += `<p>${u.length} of ${EH.beds(S, b)} patients${u.some((p) => p.s === 2) ? `, ${u.filter((p) => p.s === 2).length} gravely ill` : ''}. Care ${Math.round((b.eff || 0) * 100)}%.</p>`; }
        if (d.slots && !b.ox) h += crewRow(b, C);
        const r = EH.rateOf(S, b, C); for (const k in r) h += `<p class="dim">${k === 'cook' ? `Cooks up to ${Math.round(r[k] * 10)} raw food a day.` : `About ${Math.round(r[k] * (b.ox || b.shift === 2 ? 24 : b.shift === 1 ? 14 : 10))} ${D.RES[k].toLowerCase()} a day.`}</p>`;
        if (b.type === 'lodge') h += `<p class="dim">A full crew brings back about ${Math.round(EH.trapYield(S))} raw food each evening.</p>`;
        if (d.slots && !d.beds && !b.ox && S.laws.longshift) h += `<div class="row"><span>Shift</span><span>${btn('sh:0', '10h', { c: !b.shift ? 'on' : '' })}${btn('sh:1', '14h', { c: b.shift === 1 ? 'on' : '' })}${S.laws.allhours ? btn('sh:2', '24h', { c: b.shift === 2 ? 'on' : '' }) : ''}</span></div>`;
        if (d.slots && !d.noheat) h += `<div class="row"><span>Heater <small>+20°</small></span><span>${btn('heater', b.heater ? 'On' : 'Off', { c: b.heater ? 'on' : '', off: !S.tech.heater, t: S.tech.heater ? '' : 'Needs research: Stove Pipes' })}</span></div>`;
        if (d.ox && S.oxen) h += `<div class="row"><span>Iron Ox <small>${EH.oxFree(S)} free</small></span><span>${btn('ox', b.ox ? 'Send away' : 'Put to work', { c: b.ox ? 'on' : '' })}</span></div>`;
        if (b.type === 'post') h += `<div class="row"><span>Steam</span><span>${btn('postOn', b.on ? 'On' : 'Off', { c: b.on ? 'on' : '' })}</span></div>`;
        if (b.type === 'foundry') h += S.oxJob ? `<p>Building an Ox: ${Math.floor(100 - S.oxJob.left / D.OX.hrs * 100)}%</p>` : `<div class="row"><span class="cost">${cost(D.OX.cost)}</span><span>${btn('mkox', 'Build an Ox', { c: 'main' })}</span></div>`;
        if (b.type === 'scouts' || b.type === 'yard') h += `<p>${btn('open:map', 'Open the Frontier', { c: 'main' })}</p>`;
        if (b.type === 'shop') h += `<p>${btn('open:tech', 'Open research', { c: 'main' })}</p>`;
        if (b.upTo) h += `<p>Becoming a ${D.B[b.upTo].n}: ${Math.floor(b.prog / b.need * 100)}%</p>`;
        else if (d.up) { const a = EH.avail(S, d.up); h += `<div class="row"><span class="cost">${a.ok ? cost(D.B[d.up].cost) : a.msg}</span><span>${btn('up', `Make ${D.B[d.up].n}`, { off: !a.ok })}</span></div>`; }
      }
      h += `<div class="row"><span></span><span>${btn('raze', b.done ? 'Demolish' : 'Cancel', { t: b.done ? 'Returns half the materials and any heart' : 'Returns all materials' })}</span></div>`;
    }
    set('right', `<div class="card">${h}</div>`);
  }
  const icons = {}; const pic = (t) => (icons[t] = icons[t] || R.icon(t));
  function drawTray() {
    if (tray !== 'build') return set('tray', '');
    const items = Object.keys(D.B).filter((t) => D.B[t].cat === cat).map((t) => { const d = D.B[t], a = EH.avail(S, t); return `<button data-a="put:${t}" class="${R.ghost === t ? 'on' : ''}" ${a.ok ? '' : 'disabled'} title="${d.d}"><img src="${pic(t)}" alt=""><b>${d.n}</b>${a.ok ? `<span class="cost">${cost(d.cost)}</span>` : `<span class="why">${a.msg}</span>`}</button>`; }).join('');
    set('tray', `<div class="card"><div class="tabs">${D.CATS.map((c) => btn('cat:' + c, c, { c: c === cat ? 'on' : '' })).join('')}</div><div class="items">${items}</div>${R.ghost ? `<small>${D.B[R.ghost].d} Click a tile to build. Right-click or Esc to stop.</small>` : ''}</div>`);
  }
  function drawDock() {
    const law = EH.time(S) >= S.lawAt && Object.keys(D.L).some((l) => EH.lawState(S, l) === 'open'), idle = EH.done(S, 'shop').length && !S.rs2;
    set('dock', btn('build', 'Build', { c: tray ? 'on' : '', t: 'B' }) + btn('selkiln', 'Kiln', { t: 'K', c: R.sel && R.sel.kiln ? 'on' : '' }) + btn('open:law', 'Laws', { c: law ? 'dot' : '', t: 'L' }) + btn('open:tech', 'Research', { c: idle ? 'dot' : '', t: 'R' }) + btn('open:map', 'Frontier', { t: 'F', c: S.teams.some((t) => !t.to) ? 'dot' : '' }) + btn('heat', 'Heat', { c: R.heat ? 'on' : '', t: 'H' }));
  }

  // ---------- full screens ----------
  const head = (t, sub = '') => `<header><div><h2>${t}</h2><span class="dim">${sub}</span></div>${btn('x', 'Close')}</header>`;
  const SCREENS = {
    law() {
      const wait = Math.ceil(S.lawAt - EH.time(S));
      const card = (id) => { const L = D.L[id], st = EH.lawState(S, id), why = { signed: 'Signed', closed: `Ruled out by ${L.x ? D.L[L.x].n : ''}`, locked: `Needs ${L.req ? D.L[L.req].n : ''}`, later: `From day ${L.day}`, open: '' }[st]; return `<button class="law ${st}" data-a="law:${id}" ${st === 'open' && wait <= 0 ? '' : 'disabled'}><b>${L.n}</b><small>${L.d}</small>${L.e}${why ? `<span class="why" style="display:block">${why}</span>` : ''}</button>`; };
      const col = (b) => `<div><h3>${b}</h3><div class="laws">${Object.keys(D.L).filter((l) => D.L[l].b === b).map(card).join('')}</div></div>`;
      return `<div class="dlg">${head('The Book of Laws', wait > 0 ? `The next law can be signed in ${wait} hours.` : 'You may sign one law now. It cannot be undone.')}<div class="cols two">${col('Survival')}${col('Covenant')}</div></div>`;
    },
    tech() {
      const k = EH.known(S), next = D.TIER_NEED.findIndex((v) => v > k), rate = EH.labRate(S);
      const card = (id) => { const T = D.T[id], st = EH.techState(S, id), now = S.rs2 && S.rs2.id === id; const why = { tier: `Tier ${T.tier}: needs ${D.TIER_NEED[T.tier]} technologies`, locked: `Needs ${T.req ? D.T[T.req].n : ''}`, ox: 'Recover an Iron Ox first' }[st]; return `<button class="tech ${st} ${now ? 'now' : ''}" data-a="tech:${id}" ${st === 'open' && !S.rs2 ? '' : 'disabled'}><b>${T.n}</b><small>${T.d}</small>${st === 'known' ? '' : now ? `<span class="why">In progress: ${Math.floor(100 - S.rs2.left / T.hrs * 100)}%</span>` : why ? `<span class="why">${why}</span>` : `<span class="cost">${cost(T.cost)}, ${T.hrs}h of work</span>`}</button>`; };
      return `<div class="dlg">${head('Drafting Shop', `${EH.done(S, 'shop').length ? `Working at ${Math.round(rate * 100)}% speed${rate ? '' : ' (off shift)'}.` : 'Build a Drafting Shop to begin.'} ${k} known${next > 0 ? `, tier ${next} opens at ${D.TIER_NEED[next]}` : ''}.`)}<div class="cols">${D.TCATS.map((c) => `<div><h3>${c}</h3>${Object.keys(D.T).filter((t) => D.T[t].cat === c).map(card).join('')}</div>`).join('')}</div></div>`;
    },
    map() {
      const P = (id) => (id === 'home' ? D.HOME : D.SITES[id].p), vis = Object.keys(D.SITES).filter((s) => S.sites[s].seen), yards = EH.done(S, 'yard').length;
      let g = ''; // chart: coast, contour rings, routes
      g += '<path d="M-80 -20H40L36 0C30 10 22 14 24 26C26 38 14 42 12 54C10 66 4 74 6 86L0 120H-80Z" fill="#a9bfcd"/>';
      for (const [x, y, r] of [[64, 20, 9], [84, 30, 7], [47, 14, 6], [74, 50, 7], [50, 64, 6], [28, 82, 8], [78, 78, 11]]) for (let i = 1; i <= 3; i++) g += `<ellipse cx="${x}" cy="${y}" rx="${r * i / 2}" ry="${r * i / 3}" fill="none" stroke="#9aabb9" stroke-width=".25"/>`;
      for (const s of Object.keys(D.SITES)) if (S.sites[s].done) for (const t of D.SITES[s].reveals) g += `<path d="M${P(s)}L${P(t)}" stroke="#7f8e9b" stroke-width=".4" stroke-dasharray="1 1"/>`;
      for (const s in S.out) g += `<path d="M${D.HOME}L${P(s)}" stroke="#c4622d" stroke-width=".7"/>`;
      g += `<circle cx="50" cy="64" r="2.600" fill="#c4622d"/><text x="50" y="70.500">Emberhold</text>`;
      for (const s of vis) { const [x, y] = P(s); g += `<g class="site" data-a="site:${s}" tabindex="0" role="button" aria-label="${D.SITES[s].n}"><circle cx="${x}" cy="${y}" r="5" fill="transparent"/><circle cx="${x}" cy="${y}" r="${site === s ? 2.6 : 1.9}" fill="${S.sites[s].done ? '#3f5a66' : '#f2c14e'}" stroke="#1c2732" stroke-width=".5"/><text x="${x}" y="${y - 3.4}">${D.SITES[s].n}</text></g>`; }
      S.teams.forEach((t, i) => { const a = P(t.at), b = t.to ? P(t.to) : a, k = t.to ? 1 - t.left / t.total : 0, x = a[0] + (b[0] - a[0]) * k + 2.8, y = a[1] + (b[1] - a[1]) * k + 1.500 + i * 2; if (t.to) g += `<path d="M${a}L${b}" stroke="#1c2732" stroke-width=".4" stroke-dasharray=".6 .9"/>`; g += `<path d="M${x} ${y}l2.400 0l-1.200 -2.400z" fill="#1c2732"/>`; });
      let side = ''; const where = (t) => (t.to ? `heading for ${t.to === 'home' ? 'home' : D.SITES[t.to].n}, ${Math.ceil(t.left)}h` : t.at === 'home' ? 'ready at home' : `waiting at ${D.SITES[t.at].n}`);
      if (site) {
        const d = D.SITES[site], st = S.sites[site]; side += `<h3>${d.n}</h3><p>${d.d}</p>${st.done ? '<p class="good">Explored.</p>' : ''}`;
        S.teams.forEach((t, i) => { if (!t.to && t.at !== site && !st.done) side += `<p>${btn(`send:${t.id}:${site}`, `Send team ${i + 1} (${Math.ceil(EH.travel(S, t.at, site))}h)`, { c: 'main' })}</p>`; });
        if (d.out && st.done) { const o = S.out[site]; side += o ? `<p>${o.back ? `Crew returning, ${Math.ceil(o.left)}h.` : o.left ? `Crew arrives in ${Math.ceil(o.left)}h.` : `Outpost working: ${d.out.n}.`}</p>${o.back ? '' : btn('recall:' + site, 'Recall crew')}` : `<p>Can hold an outpost: <b>${d.out.n}</b>. Uses a Caravan Yard (${yards - EH.crewsOut(S)} free) and ten people.</p>${btn('outpost:' + site, 'Send a crew', { c: 'main', off: yards <= EH.crewsOut(S) })}`; }
      } else side += '<p>Choose a place on the chart.</p>';
      side += `<h3 style="margin-top:18px">Pathfinders</h3>${S.teams.map((t, i) => { const L = Object.keys(t.loot).map((r) => `${t.loot[r]} ${D.RES[r].toLowerCase()}`).join(', '); return `<p>Team ${i + 1}: ${where(t)}.${L ? ` Carrying ${L}.` : ''} ${!t.to && t.at !== 'home' ? btn(`send:${t.id}:home`, 'Call home') : ''}</p>`; }).join('') || '<p class="dim">No teams yet.</p>'}`;
      const mt = EH.maxTeams(S); side += S.teams.length < mt ? btn('team', 'Raise a team of five') : mt ? '' : '<p class="dim">Research Pathfinders, then build a Pathfinder Station.</p>';
      return `<div class="dlg">${head('The Frontier', 'Teams must bring goods home before the city can use them.')}<div class="map"><svg viewBox="0 0 100 92">${g}</svg><div>${side}</div></div></div>`;
    },
    mood() {
      const F = EH.factors(S), t = (A) => `<table>${A.sort((a, b) => Math.abs(b[1]) - Math.abs(a[1])).map((x) => `<tr><td>${x[0]}</td><td class="num">${sg(x[1])}</td></tr>`).join('')}<tr><td><b>Heading towards</b></td><td><b class="num">${Math.round(EH.sum(A))}</b></td></tr></table>`;
      return `<div class="dlg" style="width:min(760px,100%)">${head('The mood of the city', 'Hope and unrest drift towards the total of their causes over about a day.')}<div class="cols" style="grid-template-columns:1fr 1fr"><div><h3>Hope ${Math.round(S.hope)}</h3>${t(F.hope)}</div><div><h3>Unrest ${Math.round(S.disc)}</h3>${t(F.disc)}</div></div></div>`;
    },
    help() {
      return `<div class="dlg" style="width:min(720px,100%)">${head('How to survive')}<p>You have twenty days. The Hollow Night arrives on day 18 and is at its worst on day 20. Be standing at dawn on day 21.</p>
        <p><b>Heat</b> is everything. A building's warmth is the outside temperature, plus the Kiln if it is in range, plus its walls and heater. Cold homes and workplaces make people ill. Press Heat to see it.</p>
        <p><b>Coal</b> feeds the Kiln day and night, and burns faster at higher power and range. Surface spills run out. Seam Drills and Deep Mines do not.</p>
        <p><b>Food:</b> trappers bring raw food, a Cookhouse turns it into meals, and everyone eats once a day.</p>
        <p><b>The sick</b> need beds and engineers. The gravely ill need an Infirmary, or a hard law.</p>
        <p><b>Pressure hearts</b> are rare. Deep Mines, Infirmaries, Glasshouses and Iron Oxen each need one. Look for more in the Frontier.</p>
        <p><kbd>Space</kbd> pause, <kbd>1</kbd> <kbd>2</kbd> <kbd>3</kbd> speed, <kbd>B</kbd> build, <kbd>K</kbd> Kiln, <kbd>L</kbd> laws, <kbd>R</kbd> research, <kbd>F</kbd> Frontier, <kbd>H</kbd> heat, <kbd>Esc</kbd> close. Drag or use the arrow keys to move, scroll to zoom.</p></div>`;
    },
    menu() {
      return `<div class="dlg" style="width:min(420px,100%)">${head('Emberhold')}<div class="choices">${btn('save', '<b>Save</b><small>The game also saves itself every morning.</small>')}${btn('open:help', '<b>How to survive</b>')}${btn('sound', `<b>Sound: ${A.isOn() ? 'on' : 'off'}</b>`)}${btn('motion', `<b>Moving figures and snow: ${R.motion ? 'on' : 'off'}</b>`)}${btn('quit', '<b>Leave for the title screen</b><small>Saves first.</small>')}</div></div>`;
    },
    event() {
      const e = EH.eventOf(S); return `<div class="dlg story" role="dialog" aria-label="${e.title}"><h2 style="margin-bottom:12px">${e.title}</h2>${e.text.split('\n\n').map((p) => `<p>${p}</p>`).join('')}<div class="choices">${e.ch.map((c, i) => btn('ch:' + i, `<b>${c.l}</b>${c.h ? `<small>${c.h}</small>` : ''}`)).join('')}</div></div>`;
    },
    end() {
      const o = S.over, L = Object.keys(S.laws).map((l) => D.L[l].n), n = S.p.length, d = S.stats.dead;
      const line = o.win ? (d === 0 ? 'Every name you wrote down on the first day is still being answered.' : d < 15 ? 'The wind stopped just before dawn. People came out and stood about, not sure what to do with quiet.' : 'The wind stopped. It took a long time for anyone to open a door.') : 'The fire under the quarry went out, and the snow came down to see what had been there.';
      return `<div class="dlg story"><h2 style="font-size:38px;margin-bottom:10px">${o.win ? 'The city held' : 'The city fell'}</h2>${o.reason ? `<p>${o.reason}</p>` : ''}<p>${line}</p><table style="font-size:17px"><tr><td>Reached</td><td>Day ${Math.min(21, EH.day(S))}</td></tr><tr><td>Living</td><td>${n}</td></tr><tr><td>Dead</td><td>${d}</td></tr><tr><td>Coal mined</td><td>${n0(S.stats.mined)}</td></tr><tr><td>Technologies</td><td>${EH.known(S)}</td></tr><tr><td>Hope, unrest</td><td>${Math.round(S.hope)}, ${Math.round(S.disc)}</td></tr></table><p style="font-size:15px;margin-top:12px">${L.length ? 'You signed: ' + L.join(', ') + '.' : 'You signed no laws.'}</p><div class="choices">${btn('new', '<b>Begin again</b>')}${btn('title', '<b>Title screen</b>')}</div></div>`;
    },
    title() { return `<div class="cover"><h1>Emberhold</h1><p>Eighty people, one fire, and twenty days until the Hollow Night.</p><div>${stored() ? btn('load', 'Continue', { c: 'main' }) : ''}${btn('new', 'New city', { c: stored() ? '' : 'main' })}${btn('open:help', 'How to survive')}</div></div>`; },
  };
  let shown = null;
  function drawModal() {
    const want = playing && S.over ? 'end' : playing && S.queue.length ? 'event' : screen || (playing ? null : 'title');
    set('modal', want ? SCREENS[want]() : '');
    if (want !== shown) { shown = want; $('modal').style.background = want === 'title' ? 'none' : ''; if (want) { if (want === 'event') A.sfx('whistle'); const f = $('modal').querySelector('.choices button, .cover button, header button'); if (f) f.focus({ preventScroll: true }); } }
  }

  // ---------- saving ----------
  const stored = () => { try { return localStorage.getItem(SAVE); } catch { return null; } };
  const save = () => { try { localStorage.setItem(SAVE, JSON.stringify(S)); return true; } catch { return false; } };
  const wipe = () => { try { localStorage.removeItem(SAVE); } catch { /* storage unavailable */ } };
  function begin(state) { S = state; playing = true; speed = 1; screen = tray = site = null; R.sel = R.ghost = null; R.heat = false; seenLog = S.log.length; document.body.classList.remove('title'); R.fit(); A.start(); }
  function toTitle() { // a small evening city behind the title
    S = EH.newGame(7); S.queue = []; S.k = 192; S.tech = { r2: 1, p2: 1 }; S.kiln.range = 2; S.kiln.power = 2; playing = false; screen = null; R.sel = R.ghost = null; R.heat = false; document.body.classList.add('title');
    const T = ['house', 'bunk', 'cook', 'house', 'song', 'bunk', 'medic', 'tent', 'hall', 'shop', 'bunk', 'steelw', 'tent', 'watch', 'hothouse', 'bunk', 'scouts', 'saw', 'mine']; let i = 0;
    for (const t of [...EH.map.tiles.values()].sort((a, b) => EH.hexDist(a.q, a.r) - EH.hexDist(b.q, b.r) || a.r - b.r)) if (i < T.length && t.floor && !t.kiln && (t.q * 3 + t.r * 5) % 4 && !S.nodes.some((n) => n.q === t.q && n.r === t.r)) S.b.push({ id: 900 + i, type: T[i++], q: t.q, r: t.r, done: true, want: 5, on: true, prog: 1, need: 1, shift: 0, ox: 0 });
    S.b[17].ox = 1; S.oxen = 1; R.fit();
  }

  // ---------- actions ----------
  const sel = () => R.sel && R.sel.o;
  const ACT = {
    sp: (v) => { speed = +v; if (speed) last = speed; A.sfx('click'); }, menu: () => ACT.open('menu'), open: (n) => { screen = n; R.ghost = null; A.sfx('click'); }, x: () => { screen = null; }, close: () => { R.sel = null; },
    build: () => { tray = tray ? null : 'build'; R.ghost = null; A.sfx('click'); }, cat: (c) => { cat = c; }, put: (t) => { R.ghost = R.ghost === t ? null : t; R.sel = null; A.sfx('click'); },
    heat: () => { R.heat = !R.heat; }, selkiln: () => { R.sel = R.sel && R.sel.kiln ? null : { kiln: true }; },
    w: (v) => { const o = sel(), m = EH.slots(S, o); tell(EH.setWant(S, o, v === '0' ? 0 : v === 'max' ? m : o.want + (v === '+' ? 1 : -1) * (event && event.shiftKey ? 5 : 1))); },
    kiln: () => tell(EH.setKiln(S, { on: !S.kiln.on })), p: (v) => tell(EH.setKiln(S, { power: +v })), r: (v) => tell(EH.setKiln(S, { range: +v })), over: () => tell(EH.setKiln(S, { over: !S.kiln.over })),
    sh: (v) => { sel().shift = +v; A.sfx('click'); }, heater: () => { sel().heater = !sel().heater; A.sfx('click'); }, postOn: () => { sel().on = !sel().on; }, ox: () => tell(EH.setOx(S, sel(), !sel().ox)), mkox: () => tell(EH.buildOx(S), 'build'),
    up: () => tell(EH.upgrade(S, sel()), 'build'), raze: () => { EH.demolish(S, sel()); R.sel = null; A.sfx('build'); },
    law: (id) => tell(EH.sign(S, id), 'law'), tech: (id) => { if (tell(EH.research(S, id), 'build')) screen = null; },
    site: (s) => { site = s; }, team: () => tell(EH.newTeam(S), 'good'), send: (id, to) => tell(EH.send(S, S.teams.find((t) => t.id === +id), to), 'good'), outpost: (s) => tell(EH.openOut(S, s), 'good'), recall: (s) => tell(EH.recall(S, s)),
    ch: (i) => { EH.choose(S, +i); A.sfx('click'); shown = null; }, save: () => { toast(save() ? 'Saved.' : 'This browser will not allow saving.'); screen = null; }, sound: () => A.toggle(), motion: () => { R.motion = !R.motion; },
    quit: () => { save(); toTitle(); }, title: () => { wipe(); toTitle(); }, new: () => { wipe(); begin(EH.newGame()); speed = 0; }, load: () => { try { begin(JSON.parse(stored())); } catch { wipe(); toast('That save could not be read.'); } },
  };
  function run(a) { const [n, ...r] = a.split(':'); if (ACT[n]) ACT[n](...r); paint(); }
  document.addEventListener('click', (e) => { const t = e.target.closest('[data-a]'); if (t && !t.disabled) run(t.dataset.a); });
  addEventListener('pointerdown', () => { down = true; }, true); for (const n of ['pointerup', 'pointercancel', 'blur']) addEventListener(n, () => setTimeout(() => { down = false; }, 0), true);

  const cv = $('view'); let drag = null; const ptr = new Map(); let pinch = 0;
  cv.addEventListener('pointerdown', (e) => { cv.setPointerCapture(e.pointerId); ptr.set(e.pointerId, [e.clientX, e.clientY]); drag = { x: e.clientX, y: e.clientY, cx: R.cam.x, cy: R.cam.y, moved: ptr.size > 1, b: e.button }; if (ptr.size === 2) { const [a, b] = [...ptr.values()]; pinch = Math.hypot(a[0] - b[0], a[1] - b[1]); } });
  cv.addEventListener('pointermove', (e) => {
    if (ptr.has(e.pointerId)) ptr.set(e.pointerId, [e.clientX, e.clientY]);
    if (ptr.size === 2) { const [a, b] = [...ptr.values()], d = Math.hypot(a[0] - b[0], a[1] - b[1]); zoom(d / pinch, W2(), H2()); pinch = d; return; }
    if (drag && ptr.size) { const dx = e.clientX - drag.x, dy = e.clientY - drag.y; if (Math.hypot(dx, dy) > 6) drag.moved = true; if (drag.moved) { R.cam.x = drag.cx - dx / R.cam.z; R.cam.y = drag.cy - dy / R.cam.z; bound(); } }
    R.hover = playing ? R.pickTile(e.clientX, e.clientY) : null;
  });
  cv.addEventListener('pointerup', (e) => { ptr.delete(e.pointerId); const d = drag; drag = null; if (!d || d.moved || !playing || S.queue.length) return; if (d.b === 2) { R.ghost = null; R.sel = null; } else tap(e.clientX, e.clientY, e.shiftKey); paint(); });
  cv.addEventListener('pointercancel', (e) => { ptr.delete(e.pointerId); drag = null; }); cv.addEventListener('contextmenu', (e) => e.preventDefault());
  const W2 = () => innerWidth / 2, H2 = () => innerHeight / 2;
  const bound = () => { R.cam.x = EH.clamp(R.cam.x, -800, 900); R.cam.y = EH.clamp(R.cam.y, -480, 440); };
  function zoom(f, x, y) { const z = EH.clamp(R.cam.z * f, 0.45, 2.6), k = 1 / R.cam.z - 1 / z; R.cam.x += (x - W2()) * k; R.cam.y += (y - H2()) * k; R.cam.z = z; bound(); }
  cv.addEventListener('wheel', (e) => { e.preventDefault(); zoom(Math.exp(-e.deltaY * 0.0012), e.clientX, e.clientY); }, { passive: false });
  function tap(x, y) {
    const t = R.pickTile(x, y);
    if (R.ghost) { if (!t) return; const type = R.ghost, r = EH.build(S, type, t.q, t.r); tell(r, 'build'); if (r.ok && (!EH.can(S, D.B[type].cost) || !EH.avail(S, type).ok)) R.ghost = null; return; }
    const at = (u) => u && (u.kiln ? { kiln: true } : [S.b.find((b) => b.q === u.q && b.r === u.r), S.nodes.find((n) => n.q === u.q && n.r === u.r && (n.amt > 0 || !n.max))].filter(Boolean).map((o) => ({ o }))[0]);
    // Tall buildings overlap the tile behind them, so try the tile below too.
    R.sel = at(t) || at(R.pickTile(x, y + 24 * R.cam.z)) || at(R.pickTile(x, y + 80 * R.cam.z))?.kiln && Math.abs(x - R.toScreen({ q: 0, r: 0 })[0]) < 50 * R.cam.z && { kiln: true } || null; A.sfx('click');
  }
  const held = new Set();
  addEventListener('keyup', (e) => held.delete(e.key));
  addEventListener('keydown', (e) => {
    if (!playing) { if (e.key === 'Escape') { screen = null; paint(); } return; }
    if (e.key.startsWith('Arrow')) { held.add(e.key); return; }
    if ((e.key === 'Enter' || e.key === ' ') && e.target.matches && e.target.matches('.site')) { e.preventDefault(); run(e.target.dataset.a); return; }
    if (e.repeat || e.ctrlKey || e.metaKey || S.queue.length || S.over) return;
    const k = e.key.toLowerCase(), m = { l: 'law', r: 'tech', f: 'map' }[k];
    if (k === 'escape') { if (screen) screen = null; else if (R.ghost) R.ghost = null; else if (R.sel) R.sel = null; else if (tray) tray = null; else screen = 'menu'; }
    else if (k === ' ') { e.preventDefault(); if (e.target.blur) e.target.blur(); speed = speed ? 0 : last; }
    else if (k >= '1' && k <= '3') speed = last = [1, 2, 4][k - 1];
    else if (m) screen = screen === m ? null : m; else if (k === 'b') ACT.build(); else if (k === 'h') ACT.heat(); else if (k === 'k') ACT.selkiln(); else return;
    paint();
  });
  addEventListener('keyup', (e) => { if (e.key === ' ' && playing && !S.queue.length && document.activeElement === document.body) e.preventDefault(); });

  // ---------- loop ----------
  function paint() {
    if (R.sel && R.sel.o && !S.b.includes(R.sel.o) && !(S.nodes.includes(R.sel.o) && (R.sel.o.amt > 0 || !R.sel.o.max))) R.sel = null;
    cv.classList.toggle('place', !!R.ghost); if (playing) { drawTop(); drawLeft(); drawRight(); drawTray(); drawDock(); } drawModal();
  }
  let prev = 0, uiT = 0;
  function frame(now) {
    const dt = Math.min(0.1, (now - prev) / 1000 || 0); prev = now;
    if (playing && speed && !screen && !S.queue.length && !S.over) {
      acc += dt * TPS * speed; let n = 0;
      while (acc >= 1 && n++ < 12) { acc -= 1; EH.tick(S); if (S.k % 240 === 60) save(); if (S.k % 240 === 80 || S.k % 240 === 180) A.sfx('whistle'); if (S.queue.length || S.over) { acc = 0; if (S.over) { wipe(); A.sfx(S.over.win ? 'good' : 'bad'); } break; } }
      const fresh = S.log[S.log.length - 1]; if (fresh && fresh !== seenLog) { seenLog = fresh; if (fresh.tone === 'good' || fresh.tone === 'bad') A.sfx(fresh.tone); }
    }
    if (held.size) { const v = 520 * dt / R.cam.z; if (held.has('ArrowLeft')) R.cam.x -= v; if (held.has('ArrowRight')) R.cam.x += v; if (held.has('ArrowUp')) R.cam.y -= v; if (held.has('ArrowDown')) R.cam.y += v; bound(); }
    R.draw(S, playing && !speed ? dt * 0.25 : dt); uiT += dt; if (uiT > 0.2) { uiT = 0; paint(); if (playing) A.update(S); }
    requestAnimationFrame(frame);
  }
  if (matchMedia('(prefers-reduced-motion: reduce)').matches) R.motion = false;
  R.init(cv); toTitle(); paint(); requestAnimationFrame(frame);
  EH.dev = { get S() { return S; }, begin, paint }; // used by tests/
})();
