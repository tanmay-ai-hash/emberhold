// Story: promises, timed events and Frontier encounters.
(() => {
  const D = EH.D;
  const healthy = (S) => S.p.filter((p) => EH.fit(S, p) && !p.away);
  const homeless = (S) => S.p.filter((p) => !p.h && !p.bed && !p.away).length;
  const coldHomes = (S) => S.b.filter((b) => b.done && D.B[b.type].cap && EH.band(EH.warmth(S, b)) >= 2).length;
  const promise = (S, id, hrs) => S.promises.push({ id, by: EH.time(S) + hrs });
  const arrive = (S, left, w, e, c, sick) => S.arrive.push({ left, w, e, c, sick });
  const sicken = (S, n) => healthy(S).sort(() => EH.rnd(S) - 0.5).slice(0, n).forEach((p) => (p.s = 1));

  EH.PROMISES = {
    roofs: { n: 'a bed for everyone', check: (S) => homeless(S) === 0 },
    warm: { n: 'no home left cold', check: (S) => coldHomes(S) === 0 && homeless(S) === 0 },
    medic: { n: 'a bed for every patient', check: (S) => S.p.every((p) => !p.s || p.bed || p.away) && EH.done(S, 'medic').length + EH.done(S, 'infirm').length > 0 },
    stores: { n: '500 meals and raw food in store', check: (S) => S.res.meals + S.res.raw >= 500 },
  };

  const E = {
    intro: {
      title: 'Emberhold',
      text: () => 'The sun went thin eleven months ago. Eighty of you followed the old slate railway to its end and found what the maps promised: a quarry deep enough to hide from the wind, and at the bottom of it a Kiln, built by people who guessed what was coming.\n\nIt is lit. It will not stay lit by itself. Keep it burning, keep them fed, and hold on for twenty days.',
      ch: [{ l: 'Begin' }],
    },
    beds: {
      when: (S) => EH.time(S) >= 21 && homeless(S) > 0,
      title: 'Sleeping on slate',
      text: (S) => `${homeless(S)} people are lying down on bare stone tonight. A carpenter named Edda speaks for them: "We are not asking for much. Canvas would do."`,
      ch: [
        { l: 'Promise beds within two days', h: 'Keep it: hope up, unrest down', go: (S) => promise(S, 'roofs', 48) },
        { l: 'Everyone is tired. So am I.', h: 'Unrest +5', go: (S) => EH.mood(S, 0, 5) },
      ],
    },
    snap: {
      when: (S) => EH.time(S) >= 2 * 24 + 14,
      title: 'The glass is falling',
      text: () => 'The mercury dropped two marks while you were looking at it. By tomorrow night it will be ten degrees colder. The Kiln can answer that, if there is coal, and if the engineers have drawn up a second firebox.',
      ch: [{ l: 'Pass the word' }],
    },
    ward: {
      when: (S) => S.p.filter((p) => p.s && !p.bed && !p.away).length >= 4,
      title: 'Coughing in the dark',
      text: () => 'The sick are being nursed in bunks by whoever is off shift. "They need a proper ward," an engineer tells you. "Some of them need it now."',
      ch: [
        { l: 'Promise a bed for every patient in two days', h: 'Keep it: hope up, unrest down', go: (S) => promise(S, 'medic', 48) },
        { l: 'They must hold on', h: 'Hope -5', go: (S) => EH.mood(S, -5) },
      ],
    },
    theft: {
      when: (S) => EH.day(S) >= 6 && EH.hour(S) === 9,
      title: 'Short by a sack',
      text: () => 'The stores are thirty meals short. The trail of crumbs is almost funny: it ends under the bunk of a twelve-year-old called Wren, who has been feeding half the row.',
      ch: [
        { l: 'Let it go, and count more carefully', h: '-30 meals, hope +4', go: (S) => { S.res.meals = Math.max(0, S.res.meals - 30); EH.mood(S, 4); } },
        { l: 'Take back what is left', h: '-8 meals, hope -5, unrest +4', go: (S) => { S.res.meals = Math.max(0, S.res.meals - 8); EH.mood(S, -5, 4); } },
      ],
    },
    chill: {
      when: (S) => EH.day(S) >= 8 && coldHomes(S) >= 3,
      title: 'Ice on the blankets',
      text: () => 'People are waking with frost in their hair. A crowd has gathered under the Kiln, not angry yet, just very still.',
      ch: [
        { l: 'Promise warm homes within two days', h: 'Keep it: hope up, unrest down', go: (S) => promise(S, 'warm', 48) },
        { l: 'Burn the furniture tonight', h: '-40 timber, unrest -4', if: (S) => S.res.wood >= 40, go: (S) => { S.res.wood -= 40; EH.mood(S, 0, -4); } },
        { l: 'Send them home', h: 'Unrest +8', go: (S) => EH.mood(S, 0, 8) },
      ],
    },
    gate: {
      when: (S) => EH.day(S) >= 7 && EH.hour(S) === 15,
      title: 'Lanterns on the haul road',
      text: () => 'Twenty-two people have come up the haul road, pulling their belongings on a door. They saw your smoke from the coast. Several can barely stand.',
      ch: [
        { l: 'Open the gate to all of them', h: '+22 people, 6 ill. Hope +6', go: (S) => { EH.addPeople(S, 14, 3, 5, 6); EH.mood(S, 6); } },
        { l: 'Take only those fit to work', h: '+13 people. Hope -6', go: (S) => { EH.addPeople(S, 11, 2, 0, 0); EH.mood(S, -6); } },
        { l: 'We have no room', h: 'Hope -14, unrest +4', go: (S) => EH.mood(S, -14, 4) },
      ],
    },
    accident: {
      when: (S) => EH.day(S) >= 10 && EH.hour(S) === 11 && EH.done(S, 'drill').length > 0,
      title: 'Loose rock',
      text: () => 'A shelf has come down behind the seam crew. Nobody is hurt, but the props are splitting. The foreman wants a day to shore it up. The Kiln wants coal.',
      ch: [
        { l: 'Spend timber and do it properly', h: '-50 timber', if: (S) => S.res.wood >= 50, go: (S) => { S.res.wood -= 50; EH.mood(S, 3); } },
        { l: 'Keep cutting', h: 'Four are hurt. Unrest +6', go: (S) => { sicken(S, 4); EH.mood(S, -3, 6); } },
      ],
    },
    warning: {
      when: (S) => EH.day(S) >= 12 && !S.flags.storm,
      title: 'The birds',
      text: () => 'Every gull on the coast went over the quarry this morning, thousands of them, flying south without a sound. An old trapper watched them go. "My grandmother had a name for this," she says. "The Hollow Night. When it comes there is no weather any more. There is only the cold."\n\nThe engineers have checked her story against the instruments. It will reach you on the eighteenth day and be at its worst on the twentieth.',
      ch: [
        { l: 'Tell everyone exactly what is coming', h: 'Hope falls now, and steadies later', go: (S) => { S.flags.storm = 1; S.flags.speech = 1; EH.mood(S, -8); } },
        { l: 'Say only that we must stock up', h: 'Hope -3, unrest +5', go: (S) => { S.flags.storm = 1; EH.mood(S, -3, 5); } },
      ],
    },
    leavers: {
      when: (S) => S.flags.storm && EH.day(S) >= 13 && EH.hour(S) === 20 && S.hope < 38,
      title: 'Packed sleds',
      text: () => 'Fifteen people have loaded sleds behind the lodge. They mean to walk south after the birds. They are frightened, and they are taking food.',
      ch: [
        { l: 'Give them supplies and say goodbye', h: 'Lose 15 people and 60 raw food', go: (S) => { leave(S, 15); S.res.raw = Math.max(0, S.res.raw - 60); } },
        { l: 'Ask them, one by one, to stay', h: 'Six stay home. Nine go. Hope +3', go: (S) => { leave(S, 9); EH.mood(S, 3); } },
        { l: 'Bar the gate', h: 'Nobody leaves. Unrest +15', go: (S) => EH.mood(S, 0, 15) },
      ],
    },
    larder: {
      when: (S) => S.flags.storm && EH.day(S) >= 14 && EH.hour(S) === 10,
      title: 'What we will eat',
      text: () => 'The cooks have done the sum on the wall in chalk. When the trappers cannot go out, the city lives on what is stacked in the storehouse. They want to hear you say a number.',
      ch: [
        { l: 'Promise 500 meals and raw food within three days', h: 'Keep it: hope up, unrest down', go: (S) => promise(S, 'stores', 72) },
        { l: 'We will manage', h: 'Hope -5', go: (S) => EH.mood(S, -5) },
      ],
    },
    last: {
      when: (S) => EH.time(S) >= 15 * 24 + 16,
      title: 'The last to arrive',
      text: () => 'Thirty people are at the gate, all that is left of a town called Saltmarsh. "It is right behind us," their leader says. "We could hear it." There is time to house them, just.',
      ch: [
        { l: 'Bring them in', h: '+30 people, 9 ill. Hope +10', go: (S) => { EH.addPeople(S, 18, 4, 8, 9); EH.mood(S, 10); } },
        { l: 'Bring in the children', h: '+8 children. Hope -8', go: (S) => { EH.addPeople(S, 0, 0, 8, 1); EH.mood(S, -8); } },
        { l: 'Keep the gate shut', h: 'Hope -18, unrest +8', go: (S) => EH.mood(S, -18, 8) },
      ],
    },
    storm: {
      when: (S) => EH.time(S) >= 17 * 24 + 6,
      title: 'The Hollow Night',
      text: () => 'The horizon has gone. Where the hills were there is a wall the colour of slate, and it is not moving so much as growing.\n\nPathfinders still outside must come home now. Trapping is over. From here you live on coal, stores and stone walls until dawn on the twenty-first day.',
      ch: [{ l: 'Close the gate' }],
    },
    collapse: {
      when: (S) => EH.time(S) >= 18 * 24 + 13 && S.b.some((b) => b.done && (b.type === 'mine' || b.type === 'drill') && b.want > 0),
      title: 'Voices under the ice',
      text: () => 'The frost has heaved the seam workings and three miners are cut off behind the fall. You can hear them knocking. Digging them out means sending people into the open.',
      ch: [
        { l: 'Dig them out', h: 'Eight fall ill. Hope +10', go: (S) => { sicken(S, 8); EH.mood(S, 10); } },
        { l: 'It is too cold. Seal the tunnel.', h: 'Three die. Hope -12', go: (S) => { healthy(S).filter((p) => p.k === 'w').slice(0, 3).forEach((p) => EH.die(S, p, 'was sealed in the seam')); EH.mood(S, -8, 6); } },
      ],
    },
    flue: {
      when: (S) => EH.time(S) >= 19 * 24 + 10,
      title: 'Ice in the flue',
      text: () => 'The coldest hours are here. The Kiln is choking on its own frozen breath, and somebody must climb the outside of it with a bar. A stoker called Oren has already taken off his gloves to tie the rope.',
      ch: [
        { l: 'Let him climb', h: 'Oren will not come down. Hope +6', go: (S) => { const p = healthy(S).find((x) => x.k === 'w'); if (p) { p.n = 'Oren Calder'; EH.die(S, p, 'cleared the flue and froze there'); } EH.mood(S, 7); } },
        { l: 'Blast it clear with overpressure', h: 'Kiln strain +45, -150 coal', go: (S) => { S.kiln.stress = Math.min(99, S.kiln.stress + 45); S.res.coal = Math.max(0, S.res.coal - 150); } },
        { l: 'Leave it', h: 'The Kiln runs one level weaker until dawn', go: (S) => { S.kiln.crack = 30; S.kiln.over = false; } },
      ],
    },
    despair: {
      title: 'Nobody came',
      text: () => 'You called a meeting and nobody came. Doors are shut. The stokers went home without being told to. If you cannot give them a reason to go on within two days, there will be no city left to lead.',
      ch: [{ l: 'I will find one', h: 'Raise hope above 10 within 48 hours' }],
    },
    revolt: {
      title: 'The crowd at your door',
      text: () => 'They have brought tools. Not raised, not yet. "Two days," says the woman at the front. "Fix it in two days, or walk out of the gate and let someone else try."',
      ch: [{ l: 'Two days', h: 'Bring unrest below 88 within 48 hours' }],
    },
  };
  function leave(S, n) {
    healthy(S).filter((p) => p.k !== 'e').slice(0, n).forEach((p) => S.p.splice(S.p.indexOf(p), 1));
    EH.say(S, `${n} people have left the city.`, 'bad');
  }

  const loot = (team, o) => { for (const r in o) team.loot[r] = (team.loot[r] || 0) + o[r]; };
  const SITE = {
    convoy: {
      text: 'The wagons were roped nose to tail, and the front rope has been cut. Whoever was leading left everybody else behind. The cargo is untouched.',
      ch: [
        { l: 'Load the sleds', h: '+90 timber, +45 steel', go: (S, t) => loot(t, { wood: 90, steel: 45 }) },
        { l: 'Follow the cut rope first', h: '+60 timber, +25 steel, 5 survivors', go: (S, t) => { loot(t, { wood: 60, steel: 25 }); arrive(S, 6, 4, 1, 0, 2); } },
      ],
    },
    cabin: {
      text: 'Fourteen people and a goat share one room. They have not spoken above a whisper in a month, for fear of bringing the snow down off the roof.',
      ch: [
        { l: 'Walk them home yourselves', h: '+14 people. The team returns with them', go: (S, t) => { arrive(S, 8, 8, 2, 4, 1); EH.send(S, t, 'home'); } },
        { l: 'Point them at the smoke', h: '+14 people, several ill', go: (S) => arrive(S, 11, 8, 2, 4, 6) },
      ],
    },
    lock: {
      text: 'The lowest gate has split, and a whole reservoir of ice is pressing on it. What holds it shut is a machine: an Iron Ox, eight tonnes of brass and boilerplate, with its shoulder set against the timbers and its fire almost out. Below it, in the drained basin, a dozen bargefolk are living in their stranded boats. They bring it coal in teacups.',
      ch: [
        { l: 'Feed the Ox and empty the basin first', h: '+12 people. The Ox walks home in 14 hours', go: (S) => { S.flags.oxAt = S.k + 140; arrive(S, 14, 8, 2, 2, 3); EH.mood(S, 4); } },
        { l: 'Call the Ox away while it can still walk', h: 'The Ox is home in 6 hours. The gate will not hold. Hope -5', go: (S) => { S.flags.oxAt = S.k + 60; EH.mood(S, -5); } },
      ],
    },
    whalery: {
      text: 'The racks are full of smoked meat and the last log entry is a recipe. Blubber lamps still hang in the sheds. A crew of ten could keep this place working.',
      ch: [{ l: 'Take what the sleds can carry', h: '+120 raw food. Outpost site: 34 raw food a day', go: (S, t) => loot(t, { raw: 120 }) }],
    },
    pit: {
      text: 'The cage still runs. Someone has chalked a tally of days beside the shaft, and next to the final mark, neatly, "Left the lamps trimmed for you."',
      ch: [{ l: 'Fill the sleds', h: '+200 coal. Outpost site: 260 coal a day', go: (S, t) => loot(t, { coal: 200 }) }],
    },
    freighter: {
      text: 'The Merrow sits upright on the ice as if in dry dock. Her hold is full of steel plate. Her engine still has a sound pressure heart, bolted deep in the frame.',
      ch: [
        { l: 'Cut the heart out', h: '+1 pressure heart, +40 steel', go: (S, t) => loot(t, { hearts: 1, steel: 40 }) },
        { l: 'Strip the hold', h: '+150 steel', go: (S, t) => loot(t, { steel: 150 }) },
      ],
    },
    mast: {
      text: 'The observer left her instruments running and her notebooks squared on the desk. The last ten pages are one long falling line.',
      ch: [{ l: 'Copy everything', h: 'Reveals the full forecast', go: (S) => { S.flags.mast = 1; if (!S.flags.storm) S.ev = { ...(S.ev || {}), forceWarn: 1 }; } }],
    },
    orchard: {
      text: 'Iron trees, hundreds of them, in rows down to the sea. When lightning strikes one, a workshop under the roots hums and presses out a single pressure heart. The gardeners left eleven chairs around a table and a kettle on the hob.',
      ch: [{ l: 'Take the two hearts on the bench', h: '+2 pressure hearts. Outpost site: 1 heart a day', go: (S, t) => { loot(t, { hearts: 2 }); EH.mood(S, 8); } }],
    },
    kilnstead: {
      text: 'They had a bigger Kiln than yours, and more coal. The furnace doors are welded shut from the inside. On the wall of the square, in letters a metre high: WE STOPPED TAKING TURNS.',
      ch: [
        { l: 'Bring home what they left', h: '+2 pressure hearts, +80 steel. Hope -6', go: (S, t) => { loot(t, { hearts: 2, steel: 80 }); EH.mood(S, -6); } },
        { l: 'Bring home the words as well', h: '+1 pressure heart. Hope +5, unrest -8', go: (S, t) => { loot(t, { hearts: 1 }); EH.mood(S, 5, -8); } },
      ],
    },
  };

  EH.checkEvents = (S) => {
    S.ev = S.ev || {};
    if (S.flags.oxAt && S.k >= S.flags.oxAt) {
      delete S.flags.oxAt; S.flags.ox = 1; S.oxen++;
      EH.say(S, 'The Iron Ox has walked through the gate. The engineers can study it now.', 'good');
    }
    if (S.queue.length) return;
    for (const id in E) {
      if (!E[id].when || S.ev[id]) continue;
      if (E[id].when(S) || (id === 'warning' && S.ev.forceWarn && !S.flags.storm)) { S.ev[id] = 1; S.queue.push({ id }); return; }
    }
  };
  EH.eventOf = (S) => {
    const q = S.queue[0]; if (!q) return null;
    if (q.id === 'site') { const s = SITE[q.site]; return { title: D.SITES[q.site].n, text: s.text, ch: s.ch, q }; }
    const e = E[q.id]; return { title: e.title, text: e.text(S), ch: e.ch.filter((c) => !c.if || c.if(S)), q };
  };
  EH.choose = (S, i) => {
    const e = EH.eventOf(S); if (!e) return;
    S.queue.shift();
    if (e.q.id === 'site') {
      S.sites[e.q.site].done = true;
      D.SITES[e.q.site].reveals.forEach((x) => (S.sites[x].seen = true));
      const t = S.teams.find((x) => x.id === e.q.team); if (t && e.ch[i].go) e.ch[i].go(S, t);
      EH.say(S, `Explored: ${e.title}.`, 'good');
    } else if (e.ch[i].go) e.ch[i].go(S);
  };
})();
