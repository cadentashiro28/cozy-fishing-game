# Commands to play, edit, and test

| Command | What it does |
|---|---|
| `row` | Play the calm lake |
| `row race` | Play the buoy race |
| `row edit` | Open the project in the Godot editor |
| `row test` | Run all the tests |
| `row help` | List these commands |

Godot options go after the command, for example `row race --max-fps 30`. For the lake, use `row lake --max-fps 30`.

## Keys while playing

| Key | Controller | Action |
|---|---|---|
| A / D | Roll the left / right stick | Left / right paddle: hold to swing forward, let go to pull |
| S (hold) | Roll the sticks the other way | Paddle backward with A / D |
| Space | Triggers | Boost: press as you let go of A / D, release as the pull ends. With the sweep paddle, tap it each time you swap sides |
| Tab | Top face button | Switch between two sculling oars and one sweep paddle |
| Q E | Bumpers | Look left or right |
| R | Start | Back to the start |
| F1 | Back / Select | Show live numbers, including your average speed |
| F2 | | Show or hide the thumbsticks. The notches mark where to squeeze (top) and release (bottom). Holding a trigger draws an arc between the two. Red ends were timed perfectly, orange partly, yellow barely |
| Esc | | Quit |

## Your best lap

The violet ghost in the buoy race replays your best lap. It is saved in
`~/.local/share/godot/app_userdata/Cozy Fishing Game/` as `buoy_race_best_lap_....dat`. Delete that file to start fresh.
Each version of the track keeps its own best, so changing the course starts a new one.

## Inside the Godot editor

- **F5** plays the calm lake. **F6** plays whichever scene is open, such as `race/buoy_race.tscn`.
- Feel settings, including rumble and view, are in `boat/paddling_tuning.tres`.

## How `row` works

`row` is a small script at the top of this project. A link in `~/.local/bin` makes it work from any folder.
If the project moves or you set up another computer, run this from the project's top folder to link it again:

```bash
ln -sfn "$PWD/row" ~/.local/bin/row
```

It expects Godot at `~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64`. To use another copy, set `GODOT` to its path.
