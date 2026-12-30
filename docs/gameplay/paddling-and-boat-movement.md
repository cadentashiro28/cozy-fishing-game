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
- There are two paddle styles. Tab or the top face button switches between them.
  - **Sculling oars** (the default): two separate oars. Stroke both together.
  - **Sweep paddle:** one shaft with a blade on each end. Same motions, but alternate the sides. Pulling both at once is weak.
  - Both reach a similar top average speed: about 5.4 m/s sculling and 5.25 m/s with the sweep paddle.
  - With the sweep paddle on keyboard, one tap of Space as you swap sides ends one boost and starts the next.
- Boost: squeeze as the stick passes forward, release as it reaches the back.
  - Perfect is within 12 degrees on controller (about 0.037 seconds) and 8 on keyboard (about 0.025). The boost fades to nothing by 55 and 42 degrees.
  - The keyboard is stricter because it needs only timing, while the sticks also need steering through the circle.
  - A perfect squeeze and release throws foam up at the bow.
- Release cue: the squeeze has a splash to time against, but by the release the blade is behind you and out of view.
  So a boosted pull builds up, and everything stops at the moment to let go: a faint light runs from the blade to your hands, turning from yellow to white, and peaks there, a hum climbs,
  the controller rumbles harder, and the marker below the thumbstick reddens. The sweep paddle has all but the light.
  The light is subtle on purpose: it helps someone looking for it, without telling everyone what to do.
  It changes no timing. `release_cue_rumble` and `release_cue_volume` in the tuning file adjust it.
- With a perfect squeeze, releasing 20 degrees off costs 2 to 3% of top speed. Far too early is worse than far too late:
  70 degrees early gives 4.0 m/s, and 70 late gives 4.5, against 5.4 for perfect.
- Keyboard: A is the left paddle and D is the right. Hold to swing the blade forward, let go to drop it in and pull. Use both together to go straight, or one to turn.
  - The best rhythm is about 0.55 seconds held, then 0.55 let go. Space goes on the opposite beat: press it as you let go, release it as the pull ends.
  - Pressing or letting go off the beat makes that side weaker, so the boat slows or veers.
  - A key that comes slightly early makes the blade hurry to catch up. Much too early spoils the stroke.
  - Hold S to stroke backward. No key paddles by itself.
- A thumbstick overlay shows live stick positions and trigger timing as a practice aid. F2 hides it.
- Numbers live in `game/boat/paddling_tuning.tres`. Cruising is about 3 m/s, and perfect boosts about 5.4 m/s, on controller and keyboard alike.
- Paddling faster than 0.9 turns per second does not make boosts stronger. Flicking the stick quickly through the return weakens the next stroke. Otherwise the controller could outrun the keyboard.
- First playtest on a Switch Pro Controller: the owner loved it and asked for longer rumble, which was added.
- Still to test: thumb comfort after 15 minutes.

## Turning with one boost
Found by playing: paddle both sides, but boost only one. Simulated with two oars at 0.9 turns per second:

| Paddling | Speed | Turning | Circle radius |
|---|---|---|---|
| Both boosted perfectly | 5.4 m/s | none | straight |
| One perfect, the other squeezed 35 degrees late | 4.4 m/s | 13 degrees a second | 19 m |
| One perfect, the other plain | 3.7 m/s | 20 degrees a second | 11 m |
| One squeezed 35 degrees late, the other plain | 3.4 m/s | 6 degrees a second | 31 m |
| One perfect, the other resting | 1.5 m/s | 48 degrees a second | 2 m |

- The squeeze decides how hard a boost turns the boat. The release only adds forward speed.
- The first track's tightest corner is about 10 m, so one boosted side gets round everything.
  The second track's hairpin needs an oar at rest. See [race tracks](race-tracks-and-tutorials.md).
- A crash at full speed costs about 1.8 seconds.
