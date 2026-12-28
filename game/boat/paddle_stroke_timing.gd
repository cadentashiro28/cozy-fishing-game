extends RefCounted
## Turns one stick and one trigger into the push from one paddle.
##
## Phase is the stick's angle: 0 is pushed forward (blade enters the water),
## +90 degrees is outward, 180 is pulled back (blade leaves the water).
## Rolling the other way paddles backward.

const TRIGGER_ON := 0.5
const TRIGGER_OFF := 0.35

var side: float  ## -1 is left, +1 is right.
var tuning: Resource

var phase := 0.0
var turns_per_second := 0.0
var is_paddling := false
var in_water := false

# Results of the latest step.
var push := 0.0
var kick := 0.0
var entered_water := false
var boost_quality := 0.0  ## Above 0 only on the step a boosted stroke is completed.

var _trigger_down := false
var _armed := 0.0


func _init(which_side: float, paddling_tuning: Resource) -> void:
	side = which_side
	tuning = paddling_tuning


func step(delta: float, stick: Vector2, trigger: float) -> void:
	push = 0.0
	kick = 0.0
	entered_water = false
	boost_quality = 0.0

	var was_down := _trigger_down
	_trigger_down = trigger > (TRIGGER_OFF if was_down else TRIGGER_ON)

	if stick.length() < tuning.stick_dead_zone:
		is_paddling = false
		in_water = false
		turns_per_second = 0.0
		_armed = 0.0
		return

	var new_phase := atan2(stick.x * side, -stick.y)
	if not is_paddling:
		is_paddling = true
		phase = new_phase
		return
	var turned := wrapf(new_phase - phase, -PI, PI)
	phase = new_phase
	turns_per_second = lerpf(turns_per_second, turned / TAU / delta, 1.0 - exp(-10.0 * delta))

	var was_in_water := in_water
	in_water = phase > 0.0 and absf(turns_per_second) > 0.1
	entered_water = in_water and not was_in_water

	var strength := _strength_at(absf(turns_per_second)) * minf(stick.length() / 0.85, 1.0)
	if in_water:
		push = signf(turns_per_second) * strength * sin(phase) * tuning.stroke_power

	_step_boost(was_down)


func _step_boost(was_down: bool) -> void:
	if turns_per_second <= 0.1:
		_armed = 0.0
		return
	if _trigger_down and not was_down:
		_armed = _timing_quality(phase)
	if _armed <= 0.0:
		return
	if _trigger_down:
		if in_water:
			push *= 1.0 + tuning.boost_strength * _armed
		elif phase > -PI + deg_to_rad(tuning.boost_window_degrees) and phase < -PI * 0.5:
			_armed = 0.0  # Held far past the end of the stroke.
	else:
		var release := _timing_quality(wrapf(phase - PI, -PI, PI))
		boost_quality = _armed * release
		kick = boost_quality * tuning.release_kick
		_armed = 0.0


func _timing_quality(error_radians: float) -> float:
	var error := absf(rad_to_deg(error_radians))
	return 1.0 - smoothstep(tuning.perfect_window_degrees, tuning.boost_window_degrees, error)


func _strength_at(speed: float) -> float:
	if speed < tuning.best_turns_per_second:
		return speed / tuning.best_turns_per_second
	var splash := smoothstep(tuning.too_fast_turns_per_second, tuning.too_fast_turns_per_second * 2.0, speed)
	return lerpf(1.0, tuning.splashing_strength, splash)
