extends RefCounted
## Turns one stick and one trigger into the push from one paddle.
##
## Phase is the stick's angle: 0 is pushed forward (blade enters the water),
## +90 degrees is outward, 180 is pulled back (blade leaves the water).
## Rolling the other way paddles backward.

const KeyboardPaddle := preload("res://player/keyboard_paddle.gd")

const TRIGGER_ON := 0.5
const TRIGGER_OFF := 0.35
const MOSTLY_CLEAN := 0.6  ## A perfect boost also needs the sweep paddle's other blade out of the way.

var side: float  ## -1 is left, +1 is right.
var tuning: Resource

var phase := 0.0
var turns_per_second := 0.0
var is_paddling := false
var in_water := false
var trigger_down := false
var squeeze_timing := 0.0  ## How well the latest squeeze was timed. 1 is perfect, 0 earns no boost.
var release_timing := 0.0  ## The same for the latest release.

# Set before each step while this paddle is worked by a key.
var is_keyboard := false
var resting := 0.0  ## Radians a waiting blade would have turned this step. Waiting is not free time.

# Results of the latest step.
var push := 0.0
var kick := 0.0
var entered_water := false
var boost_quality := 0.0  ## Above 0 only on the step a boosted stroke is completed.
var is_perfect_boost := false  ## True on that step if the squeeze and the release were both perfect.

var _armed := 0.0
var _squeeze_error := 0.0  ## Radians. Grows while the blade waits to go in.
var _late := 0.0  ## Radians the blade has waited since the end of its pull.
var _pull_time := 0.0  ## Recent seconds with the blade on the pulling side.
var _return_time := 0.0  ## Recent seconds with it anywhere else.
var _was_pulling := false
var _fullness := 1.0  ## Strength of this stroke after a rushed return. 1 is unhurried.
var _since_kick := 99.0
var _cleanest := 1.0  ## Least freedom the blade had during this stroke.


func _init(which_side: float, paddling_tuning: Resource) -> void:
	side = which_side
	tuning = paddling_tuning


## How much this blade is in the way of the other end of a shared shaft, from 0 to 1.
func depth() -> float:
	return sin(phase) if in_water else 0.0


## Counts up through a boosted pull, from 0 as the blade goes in to 1 at the moment to let go. Then it drops to 0.
## The blade is out of sight behind the player by then, so everything that announces the release reads this.
func release_cue() -> float:
	return phase / PI if in_water and trigger_down and _armed > 0.0 else 0.0


## Hindrance is how much the other blade is in the way, from 0 to 1. Separate oars never are.
func step(delta: float, stick: Vector2, trigger: float, hindrance := 0.0) -> void:
	push = 0.0
	kick = 0.0
	entered_water = false
	boost_quality = 0.0
	is_perfect_boost = false
	_since_kick += delta

	var was_down := trigger_down
	trigger_down = trigger > (TRIGGER_OFF if was_down else TRIGGER_ON)
	if trigger_down and not was_down:
		squeeze_timing = 0.0
	elif was_down and not trigger_down:
		release_timing = 0.0

	if stick.length() < tuning.stick_dead_zone:
		is_paddling = false
		in_water = false
		turns_per_second = 0.0
		_armed = 0.0
		_late = 0.0
		_track_return(delta, false)
		return

	var new_phase := atan2(stick.x * side, -stick.y)
	if not is_paddling:
		is_paddling = true
		phase = new_phase
		return
	var turned := wrapf(new_phase - phase, -PI, PI)
	phase = new_phase
	_track_return(delta, phase > 0.0)
	turns_per_second = lerpf(turns_per_second, turned / TAU / delta, 1.0 - exp(-10.0 * delta))

	var was_in_water := in_water
	in_water = phase > 0.0 and absf(turns_per_second) > 0.1
	entered_water = in_water and not was_in_water
	var freedom := lerpf(1.0, tuning.sweep_overlap_strength, hindrance)
	if entered_water:
		_cleanest = 1.0
	if in_water:
		_cleanest = minf(_cleanest, freedom)

	var strength := _strength_at(absf(turns_per_second)) * minf(stick.length() / 0.85, 1.0)
	if in_water:
		push = signf(turns_per_second) * strength * _fullness * freedom * sin(phase) * tuning.stroke_power

	_step_boost(was_down)


## Flicking through the return would leave the blade pulling most of the time, so a rushed
## return weakens the next stroke by as much as it would have gained.
func _track_return(delta: float, pulling: bool) -> void:
	if pulling and not _was_pulling:
		_return_time = minf(_return_time, _pull_time + 1.0)
		_fullness = minf(2.0 * _return_time / maxf(_pull_time + _return_time, 0.001), 1.0)
		_pull_time *= 0.5  # Older strokes fade, but one wobble cannot wipe the memory.
		_return_time *= 0.5
	_was_pulling = pulling
	if pulling:
		_pull_time += delta
	else:
		_return_time += delta


func _step_boost(was_down: bool) -> void:
	if turns_per_second <= 0.1:
		_armed = 0.0
		return
	_count_waiting()
	if trigger_down and not was_down:
		_squeeze_error = absf(phase)
		squeeze_timing = _timing_quality(_squeeze_error)
		_armed = squeeze_timing
	elif was_down and not trigger_down:
		release_timing = _timing_quality(absf(wrapf(phase - _pull_end(), -PI, PI)) + _late)
	if _armed <= 0.0:
		return
	if trigger_down:
		if in_water:
			push *= 1.0 + tuning.boost_strength * _armed
		elif phase > -PI + deg_to_rad(tuning.boost_window_degrees) and phase < -PI * 0.5:
			_armed = 0.0  # Held far past the end of the stroke.
	else:
		boost_quality = _armed * release_timing * _cleanest
		is_perfect_boost = _armed >= 1.0 and release_timing >= 1.0 and _cleanest > MOSTLY_CLEAN
		# Quicker strokes release more often, so each kick shrinks to keep the total the same.
		kick = boost_quality * tuning.release_kick * minf(_since_kick * tuning.fastest_boost_pace, 1.0)
		_since_kick = 0.0
		_armed = 0.0


## A key's blade comes to rest just past the end, so that is where its pull is over.
func _pull_end() -> float:
	return PI + (KeyboardPaddle.WAIT_ANGLE if is_keyboard else 0.0)


## A key's blade waits at each end of the stroke, so its angle alone would hide a badly timed Space.
func _count_waiting() -> void:
	if entered_water:
		_late = 0.0
	if absf(phase) > PI * 0.5:
		_late += resting
	elif _armed > 0.0 and trigger_down and resting > 0.0:
		_squeeze_error += resting
		squeeze_timing = _timing_quality(_squeeze_error)
		_armed = squeeze_timing


func _timing_quality(error_radians: float) -> float:
	var error := absf(rad_to_deg(error_radians))
	if is_keyboard:
		return 1.0 - smoothstep(tuning.keyboard_perfect_window_degrees, tuning.keyboard_boost_window_degrees, error)
	return 1.0 - smoothstep(tuning.perfect_window_degrees, tuning.boost_window_degrees, error)


func _strength_at(speed: float) -> float:
	if speed < tuning.best_turns_per_second:
		return speed / tuning.best_turns_per_second
	var splash := smoothstep(tuning.too_fast_turns_per_second, tuning.too_fast_turns_per_second * 2.0, speed)
	return lerpf(1.0, tuning.splashing_strength, splash)
