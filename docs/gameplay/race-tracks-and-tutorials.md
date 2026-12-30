# Race tracks and tutorials

**[Agreed]** There are two kinds of track:

| | Tutorial tracks | Race tracks |
|---|---|---|
| Job | Teach one thing: rowing, rocks that kill speed, reeds that slow you, and later ideas | Combine what the tutorials taught |
| Shape | May loop, or run from start to finish | Loop |
| Success | You understand it after one try | You want another lap to shave off a second |

## The lessons
| Lesson | Length | Teaches |
|---|---|---|
| Learn to row | 121 m, about a minute | Rowing ahead, steering with one oar, and backing up if stuck |

Next in line **[Proposed]**: boost timing, boosting one side, resting an oar for tight turns, then rocks and reeds.

- One short sentence at a time, with moving sticks or keys that show what the hands do.
- Prompts depend on where the boat is, so nobody is rushed. There is no clock, no ghost, and no best time.
- It shows a controller or a keyboard, whichever the player is using.
- After 7 seconds of rowing without getting anywhere, it explains how to back up.

## What a race track should do [Proposed]
- Ask **which side to boost, how much, and when**. If the answer is always "both, fully", the track is too easy.
- Give every risky route a safe one beside it. A crash at full speed costs about 1.8 seconds, so a risk that saves
  about 1 second pays off if you make it about two times in three.
- Show each choice early enough to decide.

## The tracks
| Track | Length | Fastest simulated lap | Idea |
|---|---|---|---|
| First loop | 477 m | 89 s | A tour of the lake. Never needs an oar at rest |
| Tight squeeze | 322 m | 64 s | Always boosting both sides is not enough |

**Tight squeeze, in order**
1. A soft bend round the island: boost one side, or squeeze one side late.
2. A narrow hairpin. The simulation could not get round without resting an oar.
3. A rock with a 2.4 m gap on the right. It saves 1.1 seconds over the wide side.
4. A long straight into a 1.9 m gap on the right, also worth 1.1 seconds. The boat is about 1.25 m wide.

Taking both wide sides costs 2.2 seconds a lap. Simulated laps use two oars and near-perfect strokes, so expect to be slower.

## Adding a track
1. Copy a file in `game/race/tracks/`, change its lists, and add it to `TRACKS` in `race_course.gd`.
2. For a lesson, copy the file in `game/race/lessons/` instead. `STEPS` holds the prompts and where they appear.
   `LOOPS := false` gives it a finish line and closes the ropes at both ends. Then give it a menu button like Learn to row.
3. Run `row test`. It checks that the track is in deep water, the ropes behave, and boats have room to line up.

Each version of a track keeps its own best lap, so changing a track starts a fresh record.
