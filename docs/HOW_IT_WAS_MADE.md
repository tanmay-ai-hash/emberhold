# How Emberhold was made

I made Emberhold to find out how far I could push AI tools in game development. I directed the project and AI built it: Claude Code wrote the code, not me.

## Who did what

**Me:** the idea and scope, the choice of mechanics, the concept renders, the art feedback, playing the result, and the decisions about what was good enough.

**Claude Code (Claude Opus 5.6):** the plan, all game code and shaders, the Blender scripts, the story text, the interface, the sound, the automated tests, and the trailer.

**Google Gemini (Nano Banana 3):** render sheets made from my prompts, used as design references. Small parts of them are also used as textures in the game (tent faces, crate sides, dials, coal, ice).

**Blender 5.3.1 and Godot 4.8:** the 3D tool and the game engine, both driven by Claude Code.

## The steps

1. **A plan, then a 2D version.** I described the game and asked for a plan before any code. The first playable version ran in a browser. It is kept in [`prototype-2d`](../prototype-2d).

   ![The 2D version on day 16](media/process/stage1_2d_version.jpg)

2. **Into 3D.** The 2D game worked but had no atmosphere, so I asked for real 3D and the project moved to Godot.

   ![The first 3D scene](media/process/stage2_first_3d.webp)

3. **Concept renders.** I made render sheets to show what I wanted instead of only describing it. My first furnace, automaton and map were too close to Frostpunk's own designs, so they were set aside and I designed new ones.

   | Furnace | Automaton |
   |---|---|
   | ![Furnace concept](media/process/concept_furnace.webp) | ![Automaton concept](media/process/concept_automaton.webp) |

4. **Rounds of feedback.** I sent back people walking on snow instead of the paths, coal that looked flat, characters without detail, and designs that didn't fit, like this furnace:

   ![A furnace design I turned down](media/process/stage3_rejected_furnace.webp)

   The characters were then rebuilt in Blender from real 3D bodies, and the materials replaced with scanned ones.

5. **The whole game in 3D.** All twenty days were moved into the new scene. The same day of the game now looks like this:

   ![The city by day](media/screenshots/01_city_by_day.jpg)

6. **Playing it.** I played the prototype and listed what to refine. That list is in the [README](../README.md#status).

From first idea to playable prototype took about six hours.

## Claude Code skills used

Skills are written guides that Claude Code loads for a type of task. These 11 came from the open collection [awesome-gamedev-agent-skills](https://github.com/gamedev-skills/awesome-gamedev-agent-skills):

`router`, `game-loop`, `survival-crafting`, `game-ui-ux`, `game-visuals`, `create-game-assets`, `godot-3d-essentials`, `godot-shaders`, `godot-ui-control`, `web-game-playtest`, `camera-systems`

## How it was checked

The rules of the 3D game have no drawing code in them, so whole games can be played by a script in seconds.

- Seven recorded games from the 2D version replay in the 3D version with identical results, over 2,710 game hours.
- A careful scripted player wins. A careless one and one that does nothing both lose.

I have played it myself. Nobody else has tested it yet.

## About the trailer and pictures

They are the real game, rendered slowly in 4K with the brightness raised for some shots, and without the interface. The pictures in [`media/interface`](media/interface) show normal play.
