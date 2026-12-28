extends Node
## Reads the controller, with temporary keyboard controls as a fallback.

const KEYBOARD_TURNS_PER_SECOND := 0.9

var left_stick := Vector2.ZERO
var right_stick := Vector2.ZERO
var left_trigger := 0.0
var right_trigger := 0.0
var look_left := false
var look_right := false
var reset_pressed := false

## Set by tests to play the game without a person. Called with (self, delta).
var autopilot := Callable()

var _left_angle := 0.0
var _right_angle := 0.0
var _reset_was_down := false


func read(delta: float) -> void:
	if autopilot.is_valid():
		autopilot.call(self, delta)
		return

	left_stick = Vector2.ZERO
	right_stick = Vector2.ZERO
	left_trigger = 0.0
	right_trigger = 0.0
	look_left = Input.is_physical_key_pressed(KEY_Q)
	look_right = Input.is_physical_key_pressed(KEY_E)
	var reset_down := Input.is_physical_key_pressed(KEY_R)

	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		var pad := pads[0]
		left_stick = Vector2(Input.get_joy_axis(pad, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad, JOY_AXIS_LEFT_Y))
		right_stick = Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
		left_trigger = Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_LEFT)
		right_trigger = Input.get_joy_axis(pad, JOY_AXIS_TRIGGER_RIGHT)
		look_left = look_left or Input.is_joy_button_pressed(pad, JOY_BUTTON_LEFT_SHOULDER)
		look_right = look_right or Input.is_joy_button_pressed(pad, JOY_BUTTON_RIGHT_SHOULDER)
		reset_down = reset_down or Input.is_joy_button_pressed(pad, JOY_BUTTON_START)

	_add_keyboard(delta)
	reset_pressed = reset_down and not _reset_was_down
	_reset_was_down = reset_down


## W paddles both sides, A and D paddle one side to turn, S backs up, Space squeezes both triggers.
func _add_keyboard(delta: float) -> void:
	var ahead := Input.is_physical_key_pressed(KEY_W)
	var back := Input.is_physical_key_pressed(KEY_S)
	var turn_left := Input.is_physical_key_pressed(KEY_A)
	var turn_right := Input.is_physical_key_pressed(KEY_D)
	var direction := -1.0 if back else 1.0
	var use_left := (ahead or back or turn_right) and not (turn_left and not turn_right)
	var use_right := (ahead or back or turn_left) and not (turn_right and not turn_left)
	var turned := direction * KEYBOARD_TURNS_PER_SECOND * TAU * delta
	if use_left:
		_left_angle = wrapf(_left_angle + turned, -PI, PI)
		left_stick = Vector2(-sin(_left_angle), -cos(_left_angle))
	else:
		_left_angle = _right_angle if use_right else -0.6
	if use_right:
		_right_angle = wrapf(_right_angle + turned, -PI, PI)
		right_stick = Vector2(sin(_right_angle), -cos(_right_angle))
	else:
		_right_angle = _left_angle if use_left else -0.6
	if Input.is_physical_key_pressed(KEY_SPACE):
		left_trigger = 1.0
		right_trigger = 1.0
