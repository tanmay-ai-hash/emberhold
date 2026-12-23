# Testing and rebuilding

Run these from the `game` folder. `godot` stands for the Godot 4.8 console program, for example `..\godot\Godot_v4.8-stable_win64_console.exe`.

If you have never started the game, prepare the project first:

```
godot --headless --path . --import
```

## Where things are

| Path | What it is |
|---|---|
| `game/sim.gd` | The rules, with no drawing in them |
| `game/story.gd` | Events and Frontier choices |
| `data/rules.json`, `data/story.json` | All numbers and all words |
| `game/plots.gd`, `game/builds.gd` | Where things can be built, and the 24 buildings |
| `game/town.gd` | Shows the state of the game in the scene. It never changes the rules' state |
| `game/game.gd`, `game/hud.gd`, `game/panels.gd` | Clock, orders, saves, interface |
| `game/bot.gd` | Scripted players for testing |
| `scripts/`, `shaders/` | Scenery, light, weather, people, materials |
| `tools/` | Scripts that made the art, the sound and the trailer |

## Tests

| Command | What it does |
|---|---|
| `godot --headless --path . --script res://tests/parity.gd` | Replays seven recorded games of the 2D version and compares every game hour |
| `godot --headless --path . --script res://tests/plots.gd -- good 1 0` | Plays a whole game. The three values are the player (`good`, `basic` or `idle`), the seed and which choice to take |
| `godot --headless --path . -- paths` | Checks that people keep to the walkways |
| `godot --path . --windowed --resolution 1920x1080 --script res://tests/hands.gd` | Plays with real mouse clicks and keys. **It deletes your saved game** |

The 2D version has its own tests: run `python tests/serve.py` in `prototype-2d` and open `http://127.0.0.1:8123/tests/`.

## Rebuilding the art

You don't need this to play or change the game, because the finished files are included. The scripts expect the source downloads in a `tools` folder at the top of the repository:

- `tools/body_models`: Human Base Meshes 1.4.1 from Blender Studio
- `tools/polyhaven_download`: the Poly Haven files listed in [CREDITS.md](../CREDITS.md)

| Script | Makes |
|---|---|
| `tools/blender/people.py`, then `tools/build_folk.gd` | People |
| `tools/blender/props.py`, then `tools/build_props.gd` | Props and rocks |
| `tools/bake_scans.gd`, `tools/bake_noise.gd` | Materials |
| `tools/bake_surfaces.gd` | Tent, crate and dial pictures. Its source render sheets are not included |
| `tools/synth.ps1` | Every sound |

## Filming the trailer

```
godot --headless --path . --script res://tools/film/film.gd -- <folder> state
godot --path . --windowed --resolution 960x540 --fixed-fps 60 --disable-vsync --audio-driver Dummy --script res://tools/film/film.gd -- <folder> film a_noon
blender -b --factory-startup -P tools/film/edit.py -- <folder> <out file> mp4 clean 2160
```

The first line plays a city to its last days and keeps it. The second films one shot in 4K (`scout` previews it, `still` takes a picture). The third cuts the loop. Camera moves are in `tools/film/shots.gd`. The filming scripts never touch your saved game.
