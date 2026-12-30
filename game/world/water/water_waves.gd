extends RefCounted
## Where the water's surface is, for floating things. Must match water_surface.gdshader.
##
## These are Gerstner waves: water moves toward each crest as well as up, which makes crests
## narrow and troughs wide. Each wave is: direction x and z times wave number, speed, height, sideways reach.
## The heights add up to 0.11, which must stay under the boat's floor. Each reach times its wave
## number adds up to 0.7, which must stay under 1 or crests fold over themselves.

const WAVES: Array[Array] = [
	[Vector2(0.35, 0.0), 0.9, 0.05, 0.85],
	[Vector2(0.15, 0.5), -1.1, 0.04, 0.48],
	[Vector2(0.9, 0.9), 1.7, 0.02, 0.12],
]
const GUESSES := 6


static func time() -> float:
	return Time.get_ticks_msec() / 1000.0


static func height_at(x: float, z: float, t: float) -> float:
	# The water now at this spot was pushed here from nearby. Find where it came from, then its height.
	var here := Vector2(x, z)
	var source := here
	for guess in GUESSES:
		source = here - _push(source, t)
	var height := 0.0
	for wave in WAVES:
		height += wave[2] * sin((wave[0] as Vector2).dot(source) + wave[1] * t)
	return height


static func _push(source: Vector2, t: float) -> Vector2:
	var push := Vector2.ZERO
	for wave in WAVES:
		var along: Vector2 = wave[0]
		push += along.normalized() * wave[3] * cos(along.dot(source) + wave[1] * t)
	return push
