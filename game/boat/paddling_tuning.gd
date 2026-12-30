extends Resource
## Every number that affects how paddling feels. Edit paddling_tuning.tres, not this file.

@export_group("Strokes")
## Push from one blade at mid-stroke, in m/s².
@export var stroke_power := 1.04
## Stick turns per second where strokes reach full strength.
@export var best_turns_per_second := 0.8
## Above this, extra spinning only splashes.
@export var too_fast_turns_per_second := 1.5
## Strength left when spinning far too fast.
@export var splashing_strength := 0.55
## How far the stick must be pushed to count as paddling.
@export var stick_dead_zone := 0.45

@export_group("Sweep paddle")
## Strength left when both ends pull at once. Lower values demand cleaner alternating.
@export var sweep_overlap_strength := 0.3

@export_group("Trigger boost")
## Extra stroke strength from a perfect squeeze. 0.7 means 70% more.
@export var boost_strength := 0.7
## Speed added by releasing cleanly at the end of a stroke, in m/s.
@export var release_kick := 0.18
## Stick turns per second where boosts stop getting stronger. Matches the keyboard's pace, so neither input wins by spinning.
@export var fastest_boost_pace := 0.9
## Timing error, in degrees of stick rotation, that still counts as perfect.
@export var perfect_window_degrees := 12.0
## Timing error where the boost fades to nothing.
@export var boost_window_degrees := 55.0

@export_group("Keyboard")
## The same two windows for the keyboard. Tighter, because keys take timing but no stick control.
## 8 degrees is about 0.025 seconds either way.
@export var keyboard_perfect_window_degrees := 8.0
@export var keyboard_boost_window_degrees := 42.0
## Pace of a keyboard paddle. At 0.9, swing forward for about 0.55 seconds, then pull for 0.55.
@export var keyboard_turns_per_second := 0.9
## Strength left when the key is let go far too early. Keep above 0.55, or the stroke stops counting.
@export var keyboard_weakest_stroke := 0.6
## Degrees a key can be early before the stroke is spoiled. 45 degrees is about 0.14 seconds.
@export var keyboard_forgiveness_degrees := 45.0
## How much faster the blade moves to catch up with an early key.
@export var keyboard_catch_up := 2.0

@export_group("Rumble")
## How long each paddle stroke rumbles. A full stroke is about 0.55 seconds in the water.
@export var stroke_rumble_seconds := 0.3
@export var stroke_rumble_strength := 0.075
## How long a well-timed boost rumbles.
@export var boost_rumble_seconds := 0.45
@export var boost_rumble_strength := 0.3

## Builds through a boosted pull and stops at the moment to let go. 0 turns it off.
@export var release_cue_rumble := 0.35
## How loud the rising hum gets, in decibels. -80 turns it off.
@export var release_cue_volume := -17.0

@export_group("View")
## Degrees the view widens at full speed. 0 turns this off.
@export var speed_view_widening := 8.0
## Boat speed, in m/s, where the view is widest.
@export var widest_view_speed := 5.0
## Extra degrees for a moment after a perfectly timed boost. 0 turns this off.
@export var boost_view_pulse := 3.0
## Seconds for that pulse to mostly fade.
@export var boost_view_pulse_seconds := 0.35

@export_group("Boat")
## Low values glide farther.
@export var glide_drag := 0.16
## Resistance that grows with speed and limits the top speed.
@export var speed_drag := 0.02
## How strongly the hull resists sliding sideways.
@export var sideways_drag := 2.0
@export var turn_power := 1.8
@export var turn_drag := 1.2
