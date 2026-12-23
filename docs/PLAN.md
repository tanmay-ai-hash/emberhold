# EMBERHOLD: 20 days to the Hollow Night

An original frozen-city survival game in the same genre as Frostpunk 1. The mechanics you listed are kept. The name, story, map, characters, art, music and text are new.

## 1. Goal and rules
- Survive 20 days. The storm (the Hollow Night) builds from day 17 and peaks on day 20.
- Win: the city is standing when the storm breaks. Score: survivors, deaths, hope, laws passed.
- Lose: the population drops below 20, unrest stays maxed or hope stays empty for 2 days.
- Start: 80 people (workers, engineers, children), 3 pressure hearts, small stockpiles.
- 1 game day = about 90 seconds at 1x (about 30 minutes a run). Pause, 1x, 2x, 3x.

## 2. Map
A terraced quarry basin with the Furnace at the centre and ring-shaped building slots around it. It has coal seams on the north wall, wood (frozen wreckage) to the west, steel scrap to the east and the gate to the wilds to the south.

## 3. Systems

| System | What it does |
|---|---|
| Furnace | Burns coal. Levels 0-4, adjustable radius, temporary overdrive that can blow it up |
| Heat | Each building's warmth = outside temperature + furnace + steam hubs + heaters + insulation. Bands: Comfortable, Chilly, Cold, Freezing |
| Resources | Coal, wood, steel, raw food, rations, pressure hearts |
| Coal | Surface gathering, then coal driller + haulage shed, then deep mine (costs hearts) |
| Workforce | Assign people to each building; shifts 06:00-18:00; children cannot work unless a law allows |
| Food | Hunters' lodge and outpost supplies bring raw food; cookhouse turns it into rations; hunger causes sickness |
| Housing | Tents, bunkhouses, stone houses, with better insulation at each tier. The homeless freeze |
| Medical | Sick and gravely sick; medic post and infirmary with staff; treatment time depends on heat; untreated cases die or lose limbs |
| Laws | One signing per 24h. About 12 laws in pairs: child shelter or child labour; soup or sawdust meals; extended or 24h shifts; radical treatment or sustain life; cemetery or snow burial; then a late choice of an order or a faith path |
| Hope and unrest | Driven by cold, hunger, deaths, laws and promises. Citizens make timed demands |
| Research | Workshop + engineers. Tiers: heating, extraction, food, medicine, scouting, Iron Oxen |
| Iron Oxen | Automatons that work 24h, immune to cold. One is recovered on an expedition; more are built in a factory for hearts and steel |

## 4. Expeditions
A Pathfinder Station sends teams across a separate world map. Travel takes hours, and each site has a short event with a choice. Teams can be caught by the cold.

| # | Site | Reward |
|---|---|---|
| 1 | Burnt convoy | Wood, steel |
| 2 | Hunters' cabin | Survivors |
| 3 | Heron Lock | **First Iron Ox**, found holding a canal gate shut |
| 4 | Abandoned mine head | Coal per day |
| 5 | Frozen whaling station | Food per day (outpost) |
| 6 | Weather mast | Early storm warning and forecast |
| 7 | Icebound freighter | Steel or 1 heart |
| 9 | Old Kilnstead | Pressure hearts, and a warning |
| 8 | The Lightning Orchard (iron trees that harvest storms) | **1 heart per day** once the supply line is set up |

## 5. Timeline

| Days | Temperature | Beats |
|---|---|---|
| 1-3 | -20 | Shelter, coal, first law |
| 4-7 | -30 | Cookhouse, medic, workshop, scouts |
| 8-12 | -40 | Iron Ox recovered, outposts, unrest event |
| 13-16 | -50 | Lightning Orchard, factory, stockpiling |
| 17-18 | -60 to -80 | Storm warning, outposts and hunting shut down, teams must be home |
| 19-20 | -100 and lower | The Hollow Night: live off stockpiles |

## 6. Tech
- Plain HTML, JavaScript and Canvas. You double-click `index.html`; nothing to install. Node and Godot are not on this PC.
- 2D angled top-down view, art drawn in code, snow and frost effects, synthesized music and sounds.
- The simulation is separate from the drawing, with all balance numbers in one data file and a seeded random generator, so whole 20-day runs can be tested automatically.

```
index.html  css/  js/data/  js/sim/  js/render/  js/ui/  js/audio/  tests/
```

## 7. Build order
Each milestone is playable and tested before the next.

1. **Core loop:** map, building placement, clock, furnace, heat, coal, wood, steel.
2. **People:** staffing, housing, food, hunger, sickness, medicine, death.
3. **Society:** laws, hope, unrest, demands, events.
4. **Progress:** research, coal mines, building upgrades.
5. **Expeditions:** world map, 9 sites, Iron Oxen, factory, heart supply.
6. **The Hollow Night:** temperature timeline, storm, endings, score screen.
7. **Presentation:** art, effects, audio, tutorial hints, save and load.
8. **Balance:** scripted bot runs plus browser playtests. A careful strategy should win, and doing nothing or one obvious trick should lose.

## 8. Not included
Other scenarios, endless mode, 3D graphics, voice acting and the full law and tech trees.

## Risks
- Balance is the hardest part; automated runs help, but your play feedback will be needed.
- Art will be clean and atmospheric, not at the level of a commercial 3D game.
