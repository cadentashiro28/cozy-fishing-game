extends Node
## Reads the controller, with temporary keyboard controls as a fallback.

const KeyboardPaddle := preload("res://player/keyboard_paddle.gd")
const TUNING := preload("res://boat/paddling_tuning.tres")

var left_stick := Vector2.ZERO
var right_stick := Vector2.ZERO
var left_trigger := 0.0
var right_trigger := 0.0
var look_left := false
var look_right := false
var reset_pressed := false
var switch_paddle_pressed := false

## Set by the boat. Changes how Space works, because alternating strokes boost one side at a time.
var alternating := false

## Set by tests to play the game without a person. Called with (self, delta).
var autopilot := Callable()

var _left_key := KeyboardPaddle.new(-1.0, TUNING)
var _right_key := KeyboardPaddle.new(1.0, TUNING)
var _reset_was_down := false
var _switch_was_down := false
var _space_was_down := false
var _boosting: KeyboardPaddle = null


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
	var switch_down := Input.is_physical_key_pressed(KEY_TAB)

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
		switch_down = switch_down or Input.is_joy_button_pressed(pad, JOY_BUTTON_Y)

	_add_keyboard(delta)
	reset_pressed = reset_down and not _reset_was_down
	_reset_was_down = reset_down
	switch_paddle_pressed = switch_down and not _switch_was_down
	_switch_was_down = switch_down


## A and D swing the left and right paddles forward, and letting go pulls. S reverses the strokes. Space boosts.
func _add_keyboard(delta: float) -> void:
	var backward := Input.is_physical_key_pressed(KEY_S)
	_left_key.step(delta, Input.is_physical_key_pressed(KEY_A), backward)
	_right_key.step(delta, Input.is_physical_key_pressed(KEY_D), backward)
	if _left_key.is_active:
		left_stick = _left_key.stick
	if _right_key.is_active:
		right_stick = _right_key.stick
	var space := Input.is_physical_key_pressed(KEY_SPACE)
	if alternating:
		_tap_boost(space and not _space_was_down)
		left_trigger = maxf(left_trigger, 1.0 if _boosting == _left_key else 0.0)
		right_trigger = maxf(right_trigger, 1.0 if _boosting == _right_key else 0.0)
	else:
		_boosting = null
		if space:
			left_trigger = 1.0
			right_trigger = 1.0
	_space_was_down = space


## With alternating strokes, one pull ends as the other begins. So one tap does both jobs:
## it releases the boost on the finishing side and squeezes it on the starting side.
func _tap_boost(tapped: bool) -> void:
	if _boosting != null:
		var where := _boosting.from_entry()
		if not _boosting.is_active or (where < -PI * 0.5 and where > -PI + deg_to_rad(TUNING.boost_window_degrees)):
			_boosting = null  # Too late to release cleanly.
	if not tapped:
		return
	var starting: KeyboardPaddle = null
	for key: KeyboardPaddle in [_left_key, _right_key]:
		if key.is_active and key != _boosting and (starting == null or absf(key.from_entry()) < absf(starting.from_entry())):
			starting = key
	_boosting = starting
