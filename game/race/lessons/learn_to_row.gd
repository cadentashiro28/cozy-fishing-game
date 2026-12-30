extends RefCounted
## The first lesson: rowing ahead and steering. It runs from a start to a finish, with nothing to hit but ropes.

const NAME := "Learn to row"
const LOOPS := false
const HALF_WIDTH := 6.5
const BUOY_SPACING := 5.0
const WIDTHS := []

## The middle of the track as x, z, including the water behind the start line and past the finish.
const PATH: Array[Vector2] = [
	Vector2(70, 48), Vector2(56, 51), Vector2(42, 53), Vector2(30, 53), Vector2(18, 49), Vector2(9, 40), Vector2(5, 28),
	Vector2(3, 16), Vector2(-3, 4), Vector2(-13, -4), Vector2(-25, -8), Vector2(-39, -10), Vector2(-52, -12),
]
const ROCKS := []
const LOGS := []
const REEDS := []

## What to say from each place on: metres from the start line, which hands to show, then the words
## for a controller and for the keyboard.
const STEPS := [
	[-99.0, "both", "Roll both sticks: forward, out, and back. Like two oars.", "Hold A and D to swing the oars forward. Let go to pull."],
	[-6.0, "both", "Keep both sticks together to go straight.", "Press A and D together to go straight. Keep a steady beat."],
	[8.0, "left", "Turn right: a few strokes with only the left stick.", "Turn right: a few strokes with only A."],
	[24.0, "both", "Then both together, to get your speed back.", "Then both together, to get your speed back."],
	[38.0, "left", "Still bending right. Left stick again.", "Still bending right. A again."],
	[60.0, "right", "Now turn left: only the right stick.", "Now turn left: only D."],
	[76.0, "both", "Both together again.", "Both together again."],
	[86.0, "right", "Still bending left. Right stick again.", "Still bending left. D again."],
	[104.0, "both", "Now row for the finish!", "Now row for the finish!"],
]
const STUCK := ["back", "Stuck? Roll both sticks the other way to back up.", "Stuck? Hold S and press A and D to back up."]
const DONE := ["", "You can row! Press Start to go again, or Back and Start together for the menu.", "You can row! Press R to go again, or Esc for the menu."]
