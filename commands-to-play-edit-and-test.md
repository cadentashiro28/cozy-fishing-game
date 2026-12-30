# Commands to play, edit, and test

| Command | What it does |
|---|---|
| `row` | Open the menu |
| `row lake` | Play the calm lake |
| `row learn` | Learn to row: the first lesson. Add `2` for two players |
| `row race` | Play the buoy race on the first track |
| `row race squeeze` | Play the second track, Tight squeeze. Add `2` for two players |
| `row fish` | Try the fishing prototype |
| `row lake 2` | The lake with two players, split screen |
| `row race 2` | The race with two players, split screen |
| `row fish 2` | Fishing with two players, split screen |
| `row server` | Run a race server on this computer |
| `row publish` | Release a new version on GitHub |
| `row deploy root@address` | Put the newest release on the race server |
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
| F4 / F5 | | Swap A/B and X/Y on player 1's / player 2's controller, if they feel backward. Remembered for that controller model |
| F3 | | Switch between one and two players. This starts the lake or race over |
| Esc | Back + Start | Return to the menu. In an online race, this leaves the room |

## Fishing keys

These work once the rod is out. The rod display names each face button by position.

| Controller | Key | Casting | Lure in the water | Fighting |
|---|---|---|---|---|
| Left stick | W A S D | Pull back: wind up | Sideways: twitch. Back: set the hook | Lean against the fish. Back: lift, then reel |
| Right stick | O | Flick forward: throw | Roll slowly: swim the lure | Roll: reel |
| Right trigger | Space | Hold, then let go just after the flick | Hold depth | Tighten the drag |
| Left trigger | Shift | | Let it sink | Give line |
| Bumpers | Q E | Aim left or right | Look left or right | Dig in an oar |
| D-pad | Arrow keys | Up: creep forward slowly. Left, right: steer | | |
| Bottom face button | K | (Takes out the rod) | | Bow when it leaps |
| Right face button | L | Put the rod away | Pull the lure in | Knock three times when it sulks |
| Left face button | J | Bait the hook or change lure | | Net it, once close and tired |
| Top face button | I | Scatter bait | | Hold over weeds |

### Baiting the hook

Press the left face button (J) with the rod out. It is optional, and lasts for one fish.

1. Pick a lure with the bumpers (Q E).
2. Move the left stick (W A S D) to the green dot.
3. Hold the right trigger (Space), trace the path, and let go at the end.
4. Bottom button (K) puts it on. Or trace again for a better score.

With the guide showing, the best score is 50%. The top button (I) hides it, and tracing from memory scores up to 100%. Above 50% is **boosted bait**, which turns the float gold.

### Landing a tired fish

Once a fish is tired and close, there are two ways to finish.

- **Net it:** left face button (J), within 3.5 m.
- **Fly it in,** within 9 m:
  1. Push the left stick forward (W) to load the rod. Heavier fish need a fuller bar.
  2. Yank it straight back (S) to launch the fish.
  3. Roll the right stick (O) to flip it in the air.
  4. Press the left face button (J) as the rings meet to catch it.

A weak yank flops it closer. A missed catch sails over the boat, but the fish stays hooked, so try again.

With a catch: bottom saves it for the cat, top mounts it, right releases it.

## Racing friends online

1. Menu, then **Race friends online**. Check the server address.
2. One person picks **Make a room** and shares the 4 letter code. The others type it and press **Join**. Up to 6 can race.
3. The host picks the laps and starts. Nobody can restart alone.
4. After finishing, the host presses Enter or Start to race again.

To try it alone: run `row server`, open the game twice, and use the address `127.0.0.1` in both.
Setting up a real server: [hosting and latency](docs/production/online-racing-hosting-and-latency.md).

## Checking how it looks and how fast it draws

This saves pictures from fixed places and prints the time per frame. It also prints memory use.
Leave out `costs` to skip timing bloom and shadows. Add `split` to also time two players.

```bash
mkdir -p /tmp/pictures && game/play-prototype.sh --script res://tests/measure_visuals.gd -- /tmp/pictures costs
```

## Two players

Player 1 is on the left and player 2 on the right.

| Controllers connected | Player 1 | Player 2 |
|---|---|---|
| Two | First controller | Second controller, or the keyboard |
| One | Controller | Keyboard |
| None | Keyboard | Nothing until a controller is connected |

- Restarting the race restarts both boats. On the lake it only returns your own.
- Boats nudge each other apart when they touch, without the speed loss of a crash.
- Both players share one best lap. Each sees only their own ghost.

## Your best lap

The violet ghost in the buoy race replays your best lap. It is saved in
`~/.local/share/godot/app_userdata/Cozy Fishing Game/` as `buoy_race_best_lap_....dat`. Delete that file to start fresh.
Each version of the track keeps its own best, so changing the course starts a new one.

## Inside the Godot editor

- **F5** opens the menu. **F6** plays whichever scene is open, such as `race/buoy_race.tscn`.
- Feel settings, including rumble and view, are in `boat/paddling_tuning.tres`.

## How `row` works

`row` is a small script at the top of this project. A link in `~/.local/bin` makes it work from any folder.
If the project moves or you set up another computer, run this from the project's top folder to link it again:

```bash
ln -sfn "$PWD/row" ~/.local/bin/row
```

It expects Godot at `~/.local/opt/godot-4.8/Godot_v4.8-stable_linux.x86_64`. To use another copy, set `GODOT` to its path.
