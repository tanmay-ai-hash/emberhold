// EMBERHOLD - all balance numbers and text live here.
const EH = {};
(() => {
  const D = (EH.D = {});

  D.START = {
    workers: 50, engineers: 15, children: 15,
    res: { coal: 220, wood: 150, steel: 75, raw: 100, meals: 0, hearts: 3 },
    caps: { coal: 1800, wood: 500, steel: 400, raw: 300, meals: 400, hearts: 99 },
  };
  D.RES = {
    coal: 'Coal', wood: 'Timber', steel: 'Steel', raw: 'Raw food', meals: 'Meals', hearts: 'Pressure hearts',
  };
  D.LAST_DAY = 20;
  D.END_HOUR = 20 * 24 + 7; // dawn of day 21

  // [day (fractional), degrees C]
  D.TEMPS = [
    [1, -20], [3.2, -20], [3.8, -30], [5.8, -30], [6.4, -20], [8, -20], [8.6, -40], [10.8, -40],
    [11.4, -30], [13, -30], [13.6, -50], [15.6, -50], [16.2, -40], [17.4, -40], [18, -55],
    [18.8, -70], [19.6, -85], [20.3, -105], [20.8, -110], [21.1, -110], [22, -60],
  ];
  D.BANDS = [
    { n: 'Cosy', min: -15, sick: 0.003, eff: 1, c: '#f2a65a' },
    { n: 'Chilly', min: -25, sick: 0.018, eff: 1, c: '#d9c98a' },
    { n: 'Cold', min: -35, sick: 0.05, eff: 0.95, c: '#8fc1c9' },
    { n: 'Bitter', min: -50, sick: 0.11, eff: 0.8, c: '#5b8fc4' },
    { n: 'Freezing', min: -75, sick: 0.3, eff: 0.5, c: '#5a5fc0' },
    { n: 'Lethal', min: -999, sick: 1.3, eff: 0.2, c: '#8a3fa8' },
  ];
  D.KILN = {
    burn: [0, 5, 11, 18, 27], rangeCost: [0, 1, 1.25, 1.6, 2.1], radius: [0, 3, 4, 5, 7],
    postBurn: 1.6, postRadius: 2, heaterBurn: 1.5, oxBurn: 1,
  };

  // Resource sites on the quarry floor: [kind, angle in degrees (0 = east, 90 = south), distance, amount]
  D.NODES = [
    ['coal', 200, 4.2, 450], ['coal', 335, 4.6, 450], ['coal', 75, 5.6, 450],
    ['wood', 160, 5, 420], ['wood', 20, 5.2, 420], ['wood', 110, 4.4, 420], ['wood', 300, 6, 420],
    ['steel', 250, 4.8, 260], ['steel', 45, 5, 260], ['steel', 355, 7.4, 260],
    ['seam', 272, 7.4, 0], ['seam', 312, 8.2, 0], ['seam', 236, 7, 0],
    ['grove', 178, 7.2, 0], ['grove', 12, 9.2, 0],
    ['lode', 338, 9, 0], ['lode', 140, 7, 0],
  ];
  D.NODE_INFO = {
    coal: { n: 'Coal spill', res: 'coal', rate: 1.3, slots: 15, d: 'Loose coal shed by the last haulage train. Anyone with a shovel can work it.' },
    wood: { n: 'Shattered timber', res: 'wood', rate: 0.6, slots: 15, d: 'Pit props and broken cranes, frozen into a heap.' },
    steel: { n: 'Scrap heap', res: 'steel', rate: 0.4, slots: 15, d: 'Rails, plate and winding gear.' },
    seam: { n: 'Coal seam', d: 'A deep black band in the slate. Needs a Seam Drill or a Deep Mine.' },
    grove: { n: 'Buried forest', d: 'Ancient trunks packed in the ice. Needs a Saw Yard.' },
    lode: { n: 'Iron lode', d: 'Rust-red rock. Needs a Steelworks.' },
  };

  // hrs = builder-hours. ins = warmth steps of 10 degrees from the walls.
  D.B = {
    tent: { n: 'Canvas Lodge', cat: 'Homes', cost: { wood: 10 }, hrs: 10, cap: 10, ins: 0, up: 'bunk', d: 'Ten beds under waxed canvas. Barely keeps the wind out.' },
    bunk: { n: 'Bunkhouse', cat: 'Homes', cost: { wood: 38, steel: 6 }, hrs: 24, cap: 10, ins: 1, tech: 'bunk', up: 'house', d: 'Ten beds behind timber walls. One step warmer than canvas.' },
    house: { n: 'Slate House', cat: 'Homes', cost: { wood: 60, steel: 24 }, hrs: 38, cap: 10, ins: 2, tech: 'house', d: 'Ten beds behind thick stone. The only home built for the Hollow Night.' },

    gather: { n: 'Gathering Hut', cat: 'Industry', cost: { wood: 20 }, hrs: 16, slots: 10, role: 'w', kids: 1, ins: 1, d: 'Ten gatherers work every pile within two tiles, faster and warmer than by hand.' },
    drill: { n: 'Seam Drill', cat: 'Industry', cost: { wood: 35, steel: 20 }, hrs: 36, slots: 10, role: 'w', ox: 1, on: 'seam', tech: 'drill', ins: 1, make: ['coal', 21], d: 'Steam drill on a coal seam. The seam never runs out.' },
    mine: { n: 'Deep Mine', cat: 'Industry', cost: { wood: 60, steel: 60, hearts: 1 }, hrs: 60, slots: 10, role: 'w', ox: 1, on: 'seam', tech: 'mine', ins: 3, make: ['coal', 54], d: 'A shaft sunk far below the frost. Sheltered, and more than twice the yield of a drill.' },
    saw: { n: 'Saw Yard', cat: 'Industry', cost: { wood: 25, steel: 12 }, hrs: 30, slots: 10, role: 'w', ox: 1, on: 'grove', tech: 'saw', ins: 1, make: ['wood', 11], d: 'Cuts trunks out of the ice of a buried forest.' },
    steelw: { n: 'Steelworks', cat: 'Industry', cost: { wood: 40, steel: 15 }, hrs: 36, slots: 10, role: 'w', ox: 1, on: 'lode', tech: 'steelw', ins: 2, make: ['steel', 6.5], d: 'Smelts an iron lode into plate.' },
    depot: { n: 'Storehouse', cat: 'Industry', cost: { wood: 30, steel: 8 }, hrs: 24, ins: 0, d: 'Raises every storage limit: coal +1200, timber and steel +250, food +250.' },

    cook: { n: 'Cookhouse', cat: 'People', cost: { wood: 20 }, hrs: 16, slots: 5, role: 'w', kids: 1, ins: 1, d: 'Turns raw food into meals. Everyone eats once a day.' },
    lodge: { n: "Trappers' Lodge", cat: 'People', cost: { wood: 25 }, hrs: 18, slots: 10, role: 'w', ins: 0, noheat: 1, d: 'Trappers bring back raw food each evening. They cannot go out below -55.' },
    hothouse: { n: 'Glasshouse', cat: 'People', cost: { wood: 45, steel: 35, hearts: 1 }, hrs: 44, slots: 10, role: 'w', ox: 1, tech: 'hothouse', ins: 1, make: ['raw', 3.2], d: 'Crops under lamps. Stops growing if it is Bitter or worse inside.' },
    medic: { n: 'Medic Post', cat: 'People', cost: { wood: 25 }, hrs: 16, slots: 5, role: 'e', beds: 5, ins: 1, d: 'Five beds run by engineers day and night. Cannot cure the gravely ill unless a law allows it.' },
    infirm: { n: 'Infirmary', cat: 'People', cost: { wood: 45, steel: 25, hearts: 1 }, hrs: 40, slots: 5, role: 'e', beds: 12, grave: 1, ins: 2, tech: 'infirm', d: 'Twelve beds and proper instruments. Cures the gravely ill.' },

    shop: { n: 'Drafting Shop', cat: 'Works', cost: { wood: 15, steel: 5 }, hrs: 16, slots: 5, role: 'e', ins: 1, d: 'Engineers research here. Each extra shop adds 35% speed.' },
    post: { n: 'Steam Post', cat: 'Works', cost: { steel: 15 }, hrs: 14, ins: 0, tech: 'post', d: 'Pipes Kiln heat to every tile within two. Burns extra coal.' },
    scouts: { n: 'Pathfinder Station', cat: 'Works', cost: { wood: 40, steel: 15 }, hrs: 30, ins: 0, tech: 'scouts', limit: 1, d: 'Sends teams of five out into the Frontier.' },
    yard: { n: 'Caravan Yard', cat: 'Works', cost: { wood: 30, steel: 20 }, hrs: 28, ins: 0, tech: 'yard', limit: 3, d: 'Supports one outpost crew of ten at a discovered site. Goods arrive daily.' },
    foundry: { n: 'Ox Foundry', cat: 'Works', cost: { wood: 50, steel: 50 }, hrs: 44, ins: 1, tech: 'foundry', limit: 1, d: 'Builds Iron Oxen: 1 pressure heart, 50 steel and 20 timber each.' },

    school: { n: 'Winter School', cat: 'Civic', cost: { wood: 25 }, hrs: 18, ins: 1, law: 'school', kidsCap: 20, d: 'Twenty children spend the day safe and warm.' },
    cairn: { n: 'Cairn Field', cat: 'Civic', cost: { wood: 5 }, hrs: 10, ins: 0, law: 'cairn', limit: 1, d: 'A stone for every name. Halves the hope lost to each death.' },
    song: { n: 'Songhouse', cat: 'Civic', cost: { wood: 35 }, hrs: 22, ins: 1, law: 'song', limit: 2, d: 'Hot cider and louder company. Lowers unrest.' },
    hall: { n: 'Assembly Hall', cat: 'Civic', cost: { wood: 40, steel: 10 }, hrs: 28, ins: 1, law: 'assembly', limit: 2, d: 'Where the city argues with itself. Raises hope.' },
    watch: { n: 'Warden Post', cat: 'Civic', cost: { wood: 30, steel: 12 }, hrs: 24, ins: 1, law: 'wardens', limit: 2, d: 'Wardens on every corner. Lowers unrest.' },
  };
  D.CATS = ['Homes', 'Industry', 'People', 'Works', 'Civic'];
  D.OX = { cost: { hearts: 1, steel: 50, wood: 20 }, hrs: 10, eff: 0.6 };

  // hrs = hours of one fully staffed shop
  const T = (n, tier, cat, hrs, wood, steel, d, req) => ({ n, tier, cat, hrs, cost: { wood, steel }, d, req });
  D.T = {
    p2: T('Second Firebox', 1, 'Kiln', 5, 20, 10, 'Kiln power 2.'),
    r2: T('Longer Flues', 1, 'Kiln', 5, 15, 10, 'Kiln range 2.'),
    post: T('Steam Posts', 1, 'Kiln', 4, 10, 10, 'Unlocks the Steam Post.'),
    heater: T('Stove Pipes', 1, 'Kiln', 5, 15, 10, 'Workplaces can run heaters: two steps warmer for a little coal.'),
    p3: T('Forced Draught', 2, 'Kiln', 8, 40, 30, 'Kiln power 3.', 'p2'),
    r3: T('Ring Main', 2, 'Kiln', 7, 30, 30, 'Kiln range 3.', 'r2'),
    eff: T('Firebrick Lining', 2, 'Kiln', 8, 30, 25, 'The Kiln burns 20% less coal.'),
    p4: T('White Heat', 3, 'Kiln', 12, 70, 60, 'Kiln power 4.', 'p3'),
    r4: T('Outer Ring Main', 3, 'Kiln', 10, 50, 50, 'Kiln range 4.', 'r3'),
    valves: T('Relief Valves', 3, 'Kiln', 8, 30, 40, 'Overdrive strains the Kiln at half speed.'),

    saw: T('Saw Yard', 1, 'Industry', 5, 15, 5, 'Unlocks the Saw Yard.'),
    drill: T('Seam Drill', 1, 'Industry', 6, 20, 10, 'Unlocks the Seam Drill.'),
    steelw: T('Steelworks', 1, 'Industry', 6, 20, 10, 'Unlocks the Steelworks.'),
    gatherx: T('Better Tools', 1, 'Industry', 4, 15, 5, 'All gathering from piles +25%.'),
    drillx: T('Hardened Bits', 2, 'Industry', 8, 30, 25, 'Seam Drills and Deep Mines +25%.', 'drill'),
    sawx: T('Twin Blades', 2, 'Industry', 7, 25, 20, 'Saw Yards and Steelworks +30%.', 'saw'),
    depotx: T('Deep Bunkers', 2, 'Industry', 6, 30, 20, 'Storehouses hold 50% more.'),
    mine: T('Deep Mine', 3, 'Industry', 11, 50, 50, 'Unlocks the Deep Mine.', 'drill'),

    bunk: T('Bunkhouses', 1, 'People', 6, 25, 5, 'Unlocks the Bunkhouse.'),
    gear: T("Trappers' Gear", 1, 'People', 5, 15, 5, 'Trappers bring back 30% more.'),
    infirm: T('Infirmary', 2, 'People', 8, 30, 20, 'Unlocks the Infirmary.'),
    hothouse: T('Glasshouse', 2, 'People', 8, 30, 20, 'Unlocks the Glasshouse.'),
    kit: T('Clean Instruments', 2, 'People', 7, 20, 20, 'Treatment is 35% faster.'),
    insul: T('Double Walls', 2, 'People', 9, 40, 20, 'Every home is one step warmer.', 'bunk'),
    house: T('Slate Houses', 3, 'People', 11, 50, 40, 'Unlocks the Slate House.', 'bunk'),

    scouts: T('Pathfinders', 1, 'Frontier', 5, 15, 5, 'Unlocks the Pathfinder Station.'),
    team2: T('Second Team', 2, 'Frontier', 6, 25, 15, 'A second Pathfinder team.', 'scouts'),
    sleds: T('Light Sleds', 2, 'Frontier', 6, 30, 15, 'All Frontier travel is 40% faster.', 'scouts'),
    yard: T('Caravans', 2, 'Frontier', 6, 25, 15, 'Unlocks the Caravan Yard for running outposts.', 'scouts'),
    foundry: T('Ox Foundry', 3, 'Frontier', 11, 50, 50, 'Unlocks the Ox Foundry. You must first recover an Iron Ox to study.', 'scouts'),
    oxx: T('Tireless Gearing', 3, 'Frontier', 9, 40, 50, 'Iron Oxen work 35% faster.', 'foundry'),
  };
  D.TIER_NEED = [0, 0, 4, 10]; // technologies known before a tier opens
  D.TCATS = ['Kiln', 'Industry', 'People', 'Frontier'];

  D.LAW_WAIT = 20;
  D.L = {
    kidwork: { n: 'Small Hands', b: 'Survival', x: 'school', d: 'Children may work in Gathering Huts and Cookhouses.', e: 'More labour. Hope suffers.' },
    school: { n: 'Winter School', b: 'Survival', x: 'kidwork', d: 'Children are kept out of the works and taught together.', e: 'Unlocks the Winter School. Hope rises for each child who has a place.' },
    apprentice: { n: 'Apprentices', b: 'Survival', req: 'school', d: 'Older pupils sit in with the engineers.', e: 'Research and treatment +15%, if a Winter School stands.' },
    soup: { n: 'Thin Broth', b: 'Survival', x: 'sawdust', d: 'More water, same pot.', e: '25% more meals from raw food. A little unrest.' },
    sawdust: { n: 'Bark Flour', b: 'Survival', x: 'soup', d: 'Ground bark bulks out the bread.', e: '60% more meals. Unrest, and some fall ill.' },
    knife: { n: "The Surgeon's Choice", b: 'Survival', x: 'vigil', d: 'Medics may operate on the gravely ill, whatever it costs the patient.', e: 'Medic Posts cure the gravely ill. A third lose a limb and cannot work.' },
    vigil: { n: 'Keep the Vigil', b: 'Survival', x: 'knife', d: 'No one is cut. We keep them breathing until we can do better.', e: 'Gravely ill patients in any bed cannot die, but need an Infirmary to recover.' },
    limbs: { n: 'Brass Limbs', b: 'Survival', req: 'knife', d: 'The shops will make what the surgeons took.', e: 'Maimed citizens return to work for 6 steel each.' },
    crowd: { n: 'Close Wards', b: 'Survival', d: 'Two to a bed, one on the floor.', e: 'Medic Posts hold 9 patients. Treatment is 15% slower.' },
    cairn: { n: 'Names in Stone', b: 'Survival', x: 'vault', d: 'We bury our dead properly, whatever the weather.', e: 'Unlocks the Cairn Field. Hope +4.' },
    vault: { n: 'The Ice Vault', b: 'Survival', x: 'cairn', d: 'The dead are kept in the ice, where physicians may learn from them.', e: 'Treatment +20%. Hope -5.' },
    longshift: { n: 'Long Shift', b: 'Survival', d: 'Fourteen hours, dawn to deep dark.', e: 'Workplaces may be set to a 14-hour day. Unrest grows with each one.' },
    allhours: { n: 'All Hours', b: 'Survival', req: 'longshift', d: 'When the need is great, the whistle never blows.', e: 'Workplaces may run around the clock. Crews sicken and seethe.' },
    song: { n: 'The Songhouse', b: 'Survival', d: 'One warm room where nobody talks about coal.', e: 'Unlocks the Songhouse.' },

    assembly: { n: 'The Lantern Assembly', b: 'Covenant', x: 'wardens', day: 5, d: 'Every citizen may bring a lantern and a grievance.', e: 'Unlocks the Assembly Hall.' },
    ledgers: { n: 'Open Ledgers', b: 'Covenant', req: 'assembly', d: 'The stores are counted aloud each night.', e: 'Hope +6, unrest -6.' },
    volunteers: { n: 'Many Hands', b: 'Covenant', req: 'ledgers', d: 'Those who can, stay late. Nobody is made to.', e: 'All workplaces +12%.' },
    vow: { n: 'The Common Vow', b: 'Covenant', req: 'volunteers', d: 'No one is left outside. Not one. Say it.', e: 'Hope +18.' },
    wardens: { n: 'The Wardens', b: 'Covenant', x: 'assembly', day: 5, d: 'Order first. Everything else can wait for spring.', e: 'Unlocks the Warden Post.' },
    curfew: { n: 'Curfew', b: 'Covenant', req: 'wardens', d: 'Doors shut at dusk.', e: 'Unrest -8, hope -4.' },
    quota: { n: 'Quotas', b: 'Covenant', req: 'curfew', d: 'The board at the gate shows who fell short.', e: 'All workplaces +20%. Hope -5.' },
    iron: { n: 'Iron Rule', b: 'Covenant', req: 'quota', d: 'Hope is a luxury. Obedience is warm.', e: 'The city can no longer fall to despair. Unrest -10.' },
  };

  // Frontier. Positions on a 100 x 100 chart; one hour covers three units.
  D.HOME = [50, 64];
  D.SITES = {
    convoy: { n: 'The Snapped Convoy', p: [40, 53], start: 1, reveals: ['cabin', 'lock'], d: 'Six sled-wagons roped together, all facing the wrong way.' },
    cabin: { n: "Drover's Cabin", p: [27, 60], reveals: ['whalery', 'freighter'], d: 'Smoke, very thin, from a turf roof.' },
    lock: { n: 'Heron Lock', p: [60, 41], reveals: ['pit', 'orchard'], d: 'A canal staircase, frozen solid. Something large is leaning on the lowest gate.' },
    whalery: { n: 'Tern Hollow Whalery', p: [15, 77], reveals: [], out: { res: 'raw', amt: 34, n: '34 raw food a day' }, d: 'Drying sheds, flensing hooks and a harbour locked in ice.' },
    pit: { n: 'Blackmere Pit', p: [74, 50], reveals: ['kilnstead'], out: { res: 'coal', amt: 260, n: '260 coal a day' }, d: 'An old colliery. The winding wheel still turns in the wind.' },
    freighter: { n: 'The Merrow, Icebound', p: [30, 33], reveals: ['mast'], d: 'A steam freighter, lifted clean out of the sea by the ice.' },
    mast: { n: 'Skylark Mast', p: [64, 20], reveals: [], d: 'A weather station on a bare ridge, instruments still ticking.' },
    orchard: { n: 'The Lightning Orchard', p: [47, 14], reveals: ['mast'], out: { res: 'hearts', amt: 1, n: '1 pressure heart a day' }, d: 'A hillside planted with iron trees that drink storms. The makers of the Oxen worked here.' },
    kilnstead: { n: 'Old Kilnstead', p: [84, 30], reveals: [], d: 'Another city, another Kiln. No smoke.' },
  };

  D.FIRST = 'Ada Bram Cora Dov Edda Finn Greta Hal Ines Joss Kit Lena Mats Nell Oren Pia Quill Runa Sten Tilda Ulf Vera Wren Yara Zeb Anselm Birgit Corin Della Emrys Freya Gil Hester Ivo Jorun Knut Linnea Milo Nora Otis'.split(' ');
  D.LAST = 'Ashdown Barrow Calder Dunmore Ember Fallow Garrick Harrow Isley Jessop Kettle Lorne Marsh Nettle Oakes Pell Quarry Rusk Sallow Tarn Underhill Vane Whitlock Yarrow'.split(' ');
})();
