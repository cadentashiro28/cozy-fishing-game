extends RefCounted
## The first race track: a winding lap of the whole lake.
## Changing anything here starts a new best lap, because old times would not compare.

const NAME := "First loop"
const LOOPS := true
const HALF_WIDTH := 6.5
const BUOY_SPACING := 6.0
const WIDTHS := []  ## The same width all the way round.

## The middle of the track as x, z. It loops, and the start line is at the first point.
const PATH: Array[Vector2] = [
	Vector2(8, 46), Vector2(14, 28), Vector2(34, 19), Vector2(60, 16), Vector2(72, -14), Vector2(60, -44),
	Vector2(30, -51), Vector2(8, -45), Vector2(-6, -52), Vector2(-18, -68), Vector2(-37, -78), Vector2(-60, -62), Vector2(-60, -34),
	Vector2(-50, -10), Vector2(-58, 18), Vector2(-46, 46), Vector2(-28, 65), Vector2(-9, 75), Vector2(6, 66),
]

## Each obstacle is: how far around the track (0 to 1), metres right of the middle, size.
## Rock and reed sizes are a radius. Log sizes are a length, followed by the angle across the track.
const ROCKS := [
	[0.09, -2.5, 1.1], [0.14, 3.0, 1.3], [0.31, 0.0, 1.2], [0.42, -3.4, 1.4], [0.455, 3.4, 1.4],
	[0.57, 2.2, 1.2], [0.68, 0.5, 1.0], [0.74, -3.0, 1.3], [0.775, 3.0, 1.3], [0.94, -2.8, 1.1],
]
const LOGS := [[0.20, -2.5, 4.5, 70.0], [0.37, 3.0, 4.5, 20.0], [0.62, -3.0, 4.0, 80.0], [0.88, 2.8, 4.5, 60.0]]
const REEDS := [[0.255, 3.8, 2.2], [0.51, -3.8, 2.4], [0.82, 3.6, 2.4]]
