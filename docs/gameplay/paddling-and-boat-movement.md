# Paddling and boat movement

**[Agreed]**
- Rotating both sticks at a certain speed paddles the boat. Sticks alone give full default speed.
- LT/RT are an optional boost on top. Ignoring them is never punished.

**[Proposed]**
- Each stick is one side of the paddle. A left stroke turns the boat right, and a right stroke turns it left.
- Each trigger boosts the stroke on its own side. Squeeze as the blade enters the water and release at the end of the stroke.
- Better timing gives a bigger boost. A mistimed press gives little or none, but never slows the boat.
- Rumble and sound tell the player how clean the stroke was, with no on-screen meter.
- Clean strokes give a long glide, so experts paddle less.
- Sloppy strokes are slower but always work.

**Main risk:** sore thumbs. Test sessions of 15 minutes or more, not just one minute.

## In the prototype
- Roll each stick forward, outward, then back to paddle ahead. Roll it the other way to back up.
- There are two separate paddles, not one double-ended paddle, because the sticks can move independently.
- Boost: squeeze as the stick passes forward, release as it reaches the back.
- Numbers live in `game/boat/paddling_tuning.tres`. Cruising is about 3 m/s, and perfect boosts about 5.4 m/s.
- First playtest on a Switch Pro Controller: the owner loved it and asked for longer rumble, which was added.
- Still to test: thumb comfort after 15 minutes.
