# Emberhold

**Eighty people. One furnace. Twenty days until the Hollow Night.**

Emberhold is a playable prototype of a 3D city-survival game set at the bottom of a frozen gorge. It is a personal learning project, inspired by Frostpunk and built by directing AI tools.

[![Moving preview of the city by day, at night and in the storm](docs/media/trailer/preview.webp)](docs/media/trailer/emberhold_trailer_4k.mp4)

**[Get the 4K trailer](docs/media/trailer/emberhold_trailer_4k.mp4)** (27 seconds, no sound, 65 MB)

> **Built with AI, openly.** I came up with the idea, set the scope, made the concept renders, judged the results and sent work back. Claude Code wrote the code. I did not hand-code this game. [Read how it was made](docs/HOW_IT_WAS_MADE.md).

## The game

The temperature falls from -20° to -110° over twenty days, and a great storm is coming. You decide who works, who eats, what gets built and what survival costs.

- **Keep the Furnace lit.** Every building has its own warmth, worked out from the weather, the Furnace, its walls and its heaters.
- **Feed the fire.** Dig coal by hand, then build Seam Drills and Deep Mines.
- **Pass laws.** Choose from 22 on work, food, medicine and order. They shape Hope and Unrest.
- **Look beyond the gorge.** Send teams to nine Frontier sites, including a whaling station, a colliery and the Lightning Orchard.
- **Find the automaton.** A four-legged machine is holding a canal gate shut. Bring it home, and you can learn to build more.
- **Survive the Hollow Night.** Be standing at dawn on day 21.

There are 24 buildings, 31 technologies, 22 laws and 9 expedition sites.

## Screenshots

| The city at dusk | The city by day |
| --- | --- |
| ![The city around its furnace at dusk](docs/media/screenshots/07_city_at_dusk.jpg) | ![The city in daylight](docs/media/screenshots/01_city_by_day.jpg) |

| The automaton | A fire at night |
| --- | --- |
| ![A four-legged machine beside the furnace](docs/media/screenshots/02_automaton.jpg) | ![Three people around a fire at night](docs/media/screenshots/03_night_fire.jpg) |

| The furnace crown | The storm |
| --- | --- |
| ![Flames at the top of the furnace tower](docs/media/screenshots/05_furnace_crown.jpg) | ![Snow driving across the city](docs/media/screenshots/06_storm.jpg) |

| Day 17, with the interface | The Frontier map |
| --- | --- |
| ![The city on day 17 with resources, hope and news on screen](docs/media/interface/city_day17.webp) | ![A map of expedition sites](docs/media/interface/frontier_map.webp) |

The trailer and scenery pictures were rendered from the game in 4K, without the interface and with some shots brightened. The last two show normal play. There are more in [docs/media](docs/media).

## Play it

You need Windows 10 or 11 (64-bit) and a dedicated graphics card.

1. Clone this repository, or choose **Code > Download ZIP** and unzip it.
2. Download the standard Windows 64-bit version of [Godot 4.8](https://godotengine.org/download/archive/). Unzip it into a folder called `godot`, next to `Play Emberhold.bat`.
3. Double-click `Play Emberhold.bat`. The first start takes a little longer while it prepares the project.

A full game takes about an hour at normal speed. It saves every morning.

| Key | Action |
| --- | --- |
| Space | Pause or resume |
| 1, 2, 3 | Normal, double and quadruple speed |
| B, K, L, R, F | Build, Furnace, Laws, Research, Frontier |
| H | Show warmth |
| WASD or arrow keys | Move the camera |
| Q, E or right-drag | Turn the camera |
| Mouse wheel | Zoom |
| M | Sound on or off |
| Esc | Back, or the menu |

**Prefer a quick look?** The first version was a 2D browser game. Download the repository and open `prototype-2d/index.html`. There is nothing to install.

## Status

This is a prototype. All twenty days can be played from start to finish, but it is not a finished game. After playing it, these are the areas I want to improve:

- [ ] **Playability:** make it more fun, not just functional
- [ ] **Mechanics:** refine how the systems work
- [ ] **Maps:** the city map and the Frontier map
- [ ] **Story:** develop it further
- [ ] **Art and design:** keep raising the quality of the look

## How it was made

| Who or what | What it did |
| --- | --- |
| Me | Idea, scope, creative direction, concept renders, feedback, playtesting, decisions |
| Claude Code (Claude Opus 5.6) | Planning, code, shaders, Blender scripts, story text, interface, sound, tests, trailer |
| Google Gemini (Nano Banana 3) | Concept renders, from my prompts. Small parts are used as textures |
| Blender 5.3.1 | Characters, clothing, animation and props, through scripts |
| Godot 4.8 | Game engine |

It took about six hours to get from the first idea to a playable prototype. [How it was made](docs/HOW_IT_WAS_MADE.md) tells the full story, including the designs I turned down.

## Tests

The rules are kept separate from the graphics, so scripts can play whole games in seconds:

- Seven recorded games from the 2D version give identical results in the 3D version, over 2,710 game hours.
- A careful scripted player wins. A careless one and one that does nothing both lose.

To run the tests or rebuild the art, see [Testing and rebuilding](docs/BUILDING.md).

## What's in here

| Path | Contents |
| --- | --- |
| `game/` | The 3D game, as a Godot project |
| `prototype-2d/` | The first version, in plain HTML and JavaScript |
| `docs/` | How it was made, how to test and rebuild it, the original plan, pictures and the trailer |
| `Play Emberhold.bat` | Starts the game |
| `CREDITS.md` | Third-party art and its licences |
| `CLAUDE.md` | The instruction file Claude Code worked from |

## Credits

The characters are built on Blender Studio's Human Base Meshes, and the scanned materials and props come from Poly Haven. Both are CC0. The full list is in [CREDITS.md](CREDITS.md).

Emberhold is a non-commercial learning project. It is inspired by Frostpunk by 11 bit studios, and is not affiliated with or endorsed by them.
