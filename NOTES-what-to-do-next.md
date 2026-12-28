# Notes: what to do next

## Next up
- [ ] **Backward paddling should also get the boost when it is timed right.**
  Right now only forward strokes can boost.
  - Where: `_step_boost()` in `game/boat/paddle_stroke_timing.gd`. It cancels the boost whenever the stick rolls backward.
  - Backward strokes are mirrored: the paddle goes in at the back of the stick circle and comes out at the front. The release kick must push backward too.
  - Add checks to `game/tests/test_paddling_feel.gd`: a timed backward boost is faster, and a mistimed one never slows the boat.
