extends RefCounted
## Turns one key into a virtual stick, so the keyboard needs the same rhythm as a controller.
##
## Hold the key to swing the blade forward, let go to drop it in and pull.
## A key that comes a little early makes the blade hurry to catch up. Further off the beat:
## - Let go early: the blade goes in before it is all the way forward, for a weaker, shorter stroke.
## - Let go late: the blade waits in front and loses its momentum.
## - Press early: the blade lifts out and the pull is cut short.
## - Press late: the blade waits behind you, doing nothing.

const FULL_REACH := 0.85  ## Stick distance that gives a full-strength stroke.
const WAIT_ANGLE := 0.05  ## The blade waits just out of the water at either end.
const SECONDS_UNTIL_IDLE := 0.5

var stick := Vector2.ZERO
var resting := 0.0  ## Radians the blade would have turned this step, had it not been waiting at either end.
var is_active := false  ## False when the key has been left alone, so a controller can take over.

var _side: float  ## -1 is left, +1 is right.
var _tuning: Resource
## How far through the cycle: 0 is blade in, PI is blade out, and below 0 is swinging forward.
var _travel := PI + WAIT_ANGLE
var _reach := FULL_REACH
var _backward := false
var _was_down := false
var _waited := 0.0


func _init(which_side: float, paddling_tuning: Resource) -> void:
	_side = which_side
	_tuning = paddling_tuning


## Radians from the moment the blade enters the water. Negative is still swinging forward.
func from_entry() -> float:
	return wrapf(_travel, -PI, PI)


func step(delta: float, down: bool, backward: bool) -> void:
	var lifted := false
	if down and not _was_down:
		lifted = _start_swing(backward)
	elif _was_down and not down:
		lifted = _start_pull()
	_was_down = down

	var is_behind := _travel < 0.0 if not down else _travel > 0.0 and _travel < PI
	var before := _travel
	_travel += _tuning.keyboard_turns_per_second * (_tuning.keyboard_catch_up if is_behind else 1.0) * TAU * delta
	if not down:
		_travel = minf(_travel, PI + WAIT_ANGLE)
	elif _travel >= PI:
		_travel -= TAU  # Pressed just before the end, so the pull finished first.
	elif _travel < PI * 0.5:
		_travel = minf(_travel, -WAIT_ANGLE)

	resting = _tuning.keyboard_turns_per_second * TAU * delta if _travel == before else 0.0
	var is_idle := not down and _travel == PI + WAIT_ANGLE
	_waited = _waited + delta if is_idle else 0.0
	is_active = down or (is_active and _waited < SECONDS_UNTIL_IDLE)

	if lifted or not is_active:
		stick = Vector2.ZERO  # Centering the stick takes the blade out, so it can jump without pushing.
		return
	var angle := PI - _travel if _backward else _travel
	stick = Vector2(sin(angle) * _side, -cos(angle)) * _reach


## Both return true when the blade has to lift out and move.
func _start_swing(backward: bool) -> bool:
	var turned_around := backward != _backward
	_backward = backward
	if not turned_around and _travel >= PI - deg_to_rad(_tuning.keyboard_forgiveness_degrees):
		return false
	_travel = -PI  # The whole swing is still owed, so quick half-strokes gain nothing.
	return true


func _start_pull() -> bool:
	_reach = FULL_REACH
	if _travel >= 0.0:
		return false
	var early := rad_to_deg(-_travel - WAIT_ANGLE)
	_reach *= lerpf(1.0, _tuning.keyboard_weakest_stroke, clampf(inverse_lerp(_tuning.keyboard_perfect_window_degrees, _tuning.keyboard_boost_window_degrees, early), 0.0, 1.0))
	if early <= _tuning.keyboard_forgiveness_degrees:
		return false
	_travel = -_travel
	return true
