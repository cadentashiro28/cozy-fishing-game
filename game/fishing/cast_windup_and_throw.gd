extends RefCounted
## Casting with both sticks. Pinch the line with the right trigger, pull the left stick back to wind up,
## flick the right stick forward to throw, then let the trigger go as the rod comes over.
## Every part can be sloppy. A lazy cast still lands, only closer.

const SHORTEST := 6.0
const LONGEST := 28.0
const BEST_WINDUP := Vector2(0.4, 0.8)  ## Seconds back at which the rod is fully loaded.
const TIRED_WINDUP := 1.8  ## Waiting this long loses some of the spring.
const BEST_RELEASE := 0.14  ## Seconds from the flick to letting go of the line.
const PERFECT_RELEASE := 0.035
const WORST_RELEASE := 0.2
const LONGEST_SWING := 0.4
const SIDEWAYS := deg_to_rad(40.0)

var windup := 0.0  ## Seconds the rod has been back.
var swing := -1.0  ## Seconds since the flick, or -1 before it.

# Results, valid on the step that step() returns true.
var distance := 0.0
var angle := 0.0  ## Radians left of where the player looks.
var release_quality := 0.0

var _flick_seconds := 0.0
var _power := 0.0
var _pinched := false


func reset() -> void:
	windup = 0.0
	swing = -1.0
	_flick_seconds = 0.0


## Where the rod is, for drawing it: -1 is all the way back and 1 is all the way forward.
func rod_pose() -> float:
	if swing >= 0.0:
		return minf(-1.0 + swing / BEST_RELEASE * 1.6, 1.0)
	return -minf(windup / BEST_WINDUP.x, 1.0)


## Returns true when the lure leaves the rod.
func step(delta: float, left_stick: Vector2, right_stick: Vector2, trigger: float) -> bool:
	if swing >= 0.0:
		swing += delta
		if not _pinched or trigger < 0.35 or swing >= LONGEST_SWING:
			_let_go()
			return true
		return false

	_flick_seconds = _flick_seconds + delta if right_stick.length() > 0.25 else 0.0
	if left_stick.y > 0.6:
		windup += delta
	elif windup > 0.0 and right_stick.length() <= 0.25:
		windup = maxf(windup - delta * 4.0, 0.0)  # Eased back down without throwing.
	if windup > 0.1 and right_stick.y < -0.75:
		var loaded := minf(windup / BEST_WINDUP.x, 1.0) * lerpf(1.0, 0.7, smoothstep(BEST_WINDUP.y, TIRED_WINDUP, windup))
		_power = loaded * lerpf(1.0, 0.5, smoothstep(0.08, 0.3, _flick_seconds))
		angle = clampf(-atan2(right_stick.x, -right_stick.y), -SIDEWAYS, SIDEWAYS)
		_pinched = trigger > 0.5
		swing = 0.0
	return false


func _let_go() -> void:
	release_quality = 0.35
	if _pinched:
		release_quality = 1.0 - 0.75 * smoothstep(PERFECT_RELEASE, WORST_RELEASE, absf(swing - BEST_RELEASE))
	distance = lerpf(SHORTEST, LONGEST, _power * release_quality)
