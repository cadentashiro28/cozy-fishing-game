extends RefCounted
## A short race track where always boosting is not the fastest way. In order:
## a soft bend for boosting one side, a hairpin that needs an oar at rest, a risky gap with a
## safe way round, and a straight that arrives at a tighter gap at full speed.
## Changing anything here starts a new best lap, because old times would not compare.

const NAME := "Tight squeeze"
const LOOPS := true
const HALF_WIDTH := 5.5
const BUOY_SPACING := 3.0  ## Close together, so the ropes curve smoothly round the hairpin.

## The middle of the track as x, z. It loops, and the start line is at the first point.
const PATH: Array[Vector2] = [
	Vector2(28, -41), Vector2(38, -41), Vector2(51.5, -37.4), Vector2(61.4, -27.5), Vector2(65, -14),
	Vector2(61.4, -0.5), Vector2(51.5, 9.4), Vector2(38, 13), Vector2(27, 13), Vector2(17, 13),
	Vector2(13.8, 14.3), Vector2(12.5, 17.5), Vector2(13.8, 20.7), Vector2(17, 22),
	Vector2(26, 22), Vector2(35, 23), Vector2(42.1, 25.9), Vector2(45, 33), Vector2(42.1, 40.1), Vector2(35, 43),
	Vector2(20, 43), Vector2(8, 42), Vector2(-1, 37), Vector2(-4, 28), Vector2(-4, 14), Vector2(-4, 0), Vector2(-4, -14), Vector2(-4, -26),
	Vector2(-1, -36), Vector2(7, -41), Vector2(16, -41),
]

## How far around the track (0 to 1), and half the width there. The width blends between them.
const WIDTHS := [[0.0, 5.5], [0.263, 5.5], [0.323, 3.6], [0.393, 3.6], [0.443, 5.5]]

## Each obstacle is: how far around the track (0 to 1), metres right of the middle, size.
## Rock and reed sizes are a radius. Log sizes are a length, followed by the angle across the track.
## The way to the right of each rock is narrow, and about a second faster.
const ROCKS := [[0.513, 1.6, 1.3], [0.888, 1.75, 1.7]]
const LOGS := []
const REEDS := []
