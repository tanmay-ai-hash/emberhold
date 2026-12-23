// Scripted players. They use only the commands a player has.
(() => {
  const D = EH.D;
  const near = (S, type, okTile) => {
    let best = null, bd = 1e9;
    for (const t of EH.map.tiles.values()) {
      if (!EH.canPlace(S, type, t.q, t.r).ok || (okTile && !okTile(t))) continue;
      const d = EH.hexDist(t.q, t.r) + Math.abs(t.r) * 0.01;
      if (d < bd) { bd = d; best = t; }
    }
    return best;
  };
  const put = (S, type, ok) => { if (!EH.avail(S, type).ok || !EH.can(S, D.B[type].cost)) return false; const t = near(S, type, ok); return !!t && EH.build(S, type, t.q, t.r).ok; };
  const count = (S, type) => S.b.filter((b) => b.type === type).length;
  const building = (S) => S.b.filter((b) => !b.done).length;

  function staff(S, prio) { // give the available hands to jobs in priority order
    let w = S.p.filter((p) => p.k === 'w' && !p.amp && !p.away && !/^[to]/.test(p.j || '')).length - 6;
    let e = S.p.filter((p) => p.k === 'e' && !p.amp && !p.away && !/^[to]/.test(p.j || '')).length;
    const seen = new Set();
    for (const [o, n] of prio) {
      if (seen.has(o)) continue; seen.add(o);
      if (o.ox || o.done === false || (o.type === undefined && o.amt <= 0)) continue;
      const def = o.type && D.B[o.type], eng = def && def.role === 'e';
      const give = Math.max(0, Math.min(n, EH.slots(S, o), eng ? e : w));
      if (eng) e -= give; else w -= give;
      EH.setWant(S, o, give);
    }
  }

  const bots = {
    idle: () => {},
    // Builds homes and digs coal, but never researches, signs laws or explores.
    basic(S) {
      if (S.k % 10) return;
      if (count(S, 'tent') * 10 < S.p.length) put(S, 'tent');
      if (!count(S, 'cook')) put(S, 'cook'); if (count(S, 'lodge') < 2) put(S, 'lodge'); if (!count(S, 'medic')) put(S, 'medic');
      const N = (k) => S.nodes.filter((n) => n.kind === k && n.amt > 0).slice(0, 1).map((n) => [n, 15]);
      staff(S, [...EH.done(S, 'medic').map((b) => [b, 5]), ...EH.done(S, 'cook').map((b) => [b, 5]), ...N('coal'), ...EH.done(S, 'lodge').map((b) => [b, 10]), ...N('wood')]);
    },
    // A sensible first-class player.
    good(S) {
      if (S.k % 10) return;
      const d = EH.day(S), T = EH.outside(S), R = S.res;
      // research
      const order = 'drill saw scouts p2 bunk heater steelw gear post r2 yard sleds infirm p3 insul eff drillx hothouse depotx kit sawx r3 foundry house p4 mine team2 valves oxx r4 gatherx'.split(' ');
      if (!S.rs2) for (const id of order) if (EH.techState(S, id) === 'open') { if (EH.can(S, D.T[id].cost)) EH.research(S, id); break; }
      // laws
      if (EH.time(S) >= S.lawAt) for (const id of ['soup', 'school', 'knife', 'cairn', 'song', 'assembly', 'ledgers', 'volunteers', 'vow', 'crowd', 'limbs', 'apprentice', 'longshift']) if (EH.lawState(S, id) === 'open') { EH.sign(S, id); break; }
      // buildings
      const inHeat = (t) => EH.hexDist(t.q, t.r) <= D.KILN.radius[Math.max(2, S.kiln.range)];
      const homes = S.b.filter((b) => D.B[b.type].cap), want = (type, n, ok) => count(S, type) < n && put(S, type, ok);
      if (building(S) < 4) {
        want('shop', 1, inHeat);
        if (homes.length * 10 < S.p.length + (S.arrive.length ? 15 : 0)) put(S, EH.avail(S, 'bunk').ok && R.wood > 120 ? 'bunk' : 'tent', inHeat);
        want('cook', 1, inHeat); want('medic', 1, inHeat); want('lodge', 2);
        if (d >= 2) { want('saw', 1); want('school', 1, inHeat); }
        if (d >= 2) want('drill', 1);
        if (d >= 3 && S.tech.scouts) want('scouts', 1);
        if (d >= 4 && (count(S, 'scouts') || !S.tech.scouts)) { want('medic', 2, inHeat); want('shop', 2, inHeat); }
        if (d >= 5 && (count(S, 'scouts') || !S.tech.scouts)) { want('steelw', 1); want('yard', 1); want('drill', 2); want('song', 1, inHeat); want('cairn', 1); want('depot', 1); }
        if (d >= 8) { want('infirm', 1, inHeat); want('lodge', 3); want('yard', 2); want('hall', 1, inHeat); want('hothouse', 1, inHeat); want('drill', 3); want('foundry', 1); want('depot', 2); want('saw', 2); }
        if (d >= 13) { want('depot', 3); want('yard', 3); }
        for (const b of homes) { const up = D.B[b.type].up; if (b.done && !b.upTo && up && EH.avail(S, up).ok && R.wood > D.B[up].cost.wood + 40) { EH.upgrade(S, b); break; } }
      }
      // heat: enough power to keep most homes at chilly or better, if coal allows
      const reserve = R.coal > 250, soon = EH.tempAt(S, EH.time(S) + 2);
      let power = 1; for (let p = 1; p <= 4; p++) if (p === 1 || S.tech['p' + p]) { power = p; const ins = homes.length ? Math.min(...homes.map((b) => D.B[b.type].ins)) * 10 + (S.tech.insul ? 10 : 0) : 0; if (soon + p * 10 + ins >= -22) break; }
      while (!reserve && power > 1 && R.coal < 60 * power) power--;
      EH.setKiln(S, { power });
      const far = Math.max(0, ...homes.map((b) => EH.hexDist(b.q, b.r)));
      let range = 1; for (let r = 1; r <= 4; r++) if (r === 1 || S.tech['r' + r]) { range = r; if (D.KILN.radius[r] >= far) break; }
      EH.setKiln(S, { range });
      EH.setKiln(S, { over: d >= 19 && S.kiln.stress < 80 && R.coal > 500 && (S.kiln.over || S.kiln.stress < 30) && soon < -80 });
      if (S.tech.heater) for (const b of S.b) if (b.done && D.B[b.type].slots && !D.B[b.type].noheat) b.heater = EH.band(EH.warmth(S, b) - (b.heater ? 20 : 0)) >= 2 && R.coal > 150;
      // oxen, outposts, teams
      if (EH.done(S, 'foundry').length && !S.oxJob) EH.buildOx(S);
      for (const type of ['mine', 'drill', 'saw', 'steelw']) for (const b of EH.done(S, type)) if (!b.ox && EH.oxFree(S) > 0) EH.setOx(S, b, true);
      if (S.teams.length < EH.maxTeams(S)) EH.newTeam(S);
      for (const site of ['orchard', 'whalery', 'pit']) if (S.sites[site].done && !S.out[site] && d < 15) EH.openOut(S, site);
      for (const t of S.teams) if (!t.to) {
        const open = ['convoy', 'lock', 'cabin', 'orchard', 'whalery', 'pit', 'freighter', 'mast', 'kilnstead'].filter((x) => S.sites[x].seen && !S.sites[x].done && !S.teams.some((o) => o.to === x));
        const back = d >= 15 || !open.length || t.loot.hearts || Object.values(t.loot).reduce((a, b) => a + b, 0) > 130;
        if (back) { if (t.at !== 'home') EH.send(S, t, 'home'); } else EH.send(S, t, open[0]);
      }
      // people
      const B = (type, n) => EH.done(S, type).map((b) => [b, n]), N = (k, n, c = 1) => S.nodes.filter((x) => x.kind === k && x.amt > 0).slice(0, c).map((x) => [x, n]);
      const lowCoal = R.coal < 400 || d >= 12;
      staff(S, [...B('medic', 5), ...B('infirm', 5), ...B('shop', 5), ...B('cook', R.raw > 5 ? 5 : 0),
        ...(lowCoal ? B('drill', 10) : []), ...(R.coal < 250 ? N('coal', 15) : []), ...(T > -50 ? B('lodge', 10) : B('lodge', 0)),
        ...(R.steel < 40 && d > 1 ? N('steel', 10) : []), ...B('saw', R.wood < 420 ? 10 : 0), ...B('steelw', 10), ...(count(S, 'saw') && R.wood > 80 ? [] : N('wood', 15)), ...N('steel', 10), ...(lowCoal ? [] : B('drill', 10)), ...B('hothouse', 10), ...N('coal', 15, 2)]);
    },
  };

  function run(name, seed, choice = 0) {
    const S = EH.newGame(seed), trace = [];
    const guard = 6000;
    for (let i = 0; i < guard && !S.over; i++) {
      while (S.queue.length) EH.choose(S, choice);
      bots[name](S); EH.tick(S);
      if (S.k % 240 === 80) trace.push([EH.day(S), EH.outside(S), 'pop ' + S.p.length, 'dead ' + S.stats.dead, 'ill ' + S.p.filter((p) => p.s).length, 'hope ' + Math.round(S.hope), 'disc ' + Math.round(S.disc),
        ...Object.keys(S.res).map((r) => r + ' ' + Math.round(S.res[r])), 'tech ' + EH.known(S), 'ox ' + S.oxen, `kiln ${S.kiln.power}/${S.kiln.range}`, 'out ' + Object.keys(S.out)].join(' | '));
    }
    return { name, seed, win: !!S.over && S.over.win, reason: S.over && S.over.reason, day: EH.day(S), pop: S.p.length, dead: S.stats.dead, hope: Math.round(S.hope), disc: Math.round(S.disc), trace, S };
  }
  EH.bot = { run, bots };
})();
