extends Node
## Reads the controller, with temporary keyboard controls as a fallback.

const KeyboardPaddle := preload("res://player/keyboard_paddle.gd")
const ButtonSwap := preload("res://player/face_button_swap.gd")
const TUNING := preload("res://boat/paddling_tuning.tres")

const FACE_KEYS: Array[Key] = [KEY_K, KEY_L, KEY_J, KEY_I]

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

## Face buttons by position: bottom, right, left, top. The same order as the engine's A, B, X, Y,
## but Nintendo prints different letters on them.
var face_down: Array[bool] = [false, false, false, false]
var face_pressed: Array[bool] = [false, false, false, false]

## Set while the hands hold something other than the paddles. The boat then ignores the sticks,
## and the keyboard uses its fishing keys.
var hands_busy := false
## The D-pad or arrow keys: x is right, y is forward. Creeps the boat along while the rod is out.
var crawl := Vector2.ZERO
var key_lean := Vector2.ZERO  ## W A S D while fishing, before it becomes the left stick.
var key_reel_turns := 0.0  ## Turns per second the O key rolls the right stick. At 0 it pushes it forward.
## Oars held still in the water, one on each side.
var left_oar_dug := false
var right_oar_dug := false

## Set by tests to play the game without a person. Called with (self, delta).
var autopilot := Callable()

## Set when two people share the screen. Alone, one player has the first controller and the keyboard.
var devices: RefCounted = null
var player := 0

var _left_key := KeyboardPaddle.new(-1.0, TUNING)
var _right_key := KeyboardPaddle.new(1.0, TUNING)
var _reset_was_down := false
var _switch_was_down := false
var _space_was_down := false
var _boosting: KeyboardPaddle = null
var _reel_angle := 0.0


func read(delta: float) -> void:
	var face_before := face_down.duplicate()
	if autopilot.is_valid():
		autopilot.call(self, delta)
	else:
		_read_devices(delta)
	for i in 4:
		face_pressed[i] = face_down[i] and not face_before[i]


func _read_devices(delta: float) -> void:
	left_stick = Vector2.ZERO
	right_stick = Vector2.ZERO
	left_trigger = 0.0
	right_trigger = 0.0
	look_left = _key(KEY_Q)
	look_right = _key(KEY_E)
	var reset_down := _key(KEY_R)
	var switch_down := _key(KEY_TAB)

	if devices != null:
		devices.update(Input.get_connected_joypads())
	var pad_id := pad()
	if pad_id >= 0:
		left_stick = Vector2(Input.get_joy_axis(pad_id, JOY_AXIS_LEFT_X), Input.get_joy_axis(pad_id, JOY_AXIS_LEFT_Y))
		right_stick = Vector2(Input.get_joy_axis(pad_id, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad_id, JOY_AXIS_RIGHT_Y))
		left_trigger = Input.get_joy_axis(pad_id, JOY_AXIS_TRIGGER_LEFT)
		right_trigger = Input.get_joy_axis(pad_id, JOY_AXIS_TRIGGER_RIGHT)
		look_left = look_left or Input.is_joy_button_pressed(pad_id, JOY_BUTTON_LEFT_SHOULDER)
		look_right = look_right or Input.is_joy_button_pressed(pad_id, JOY_BUTTON_RIGHT_SHOULDER)
		reset_down = reset_down or Input.is_joy_button_pressed(pad_id, JOY_BUTTON_START)
		switch_down = switch_down or ButtonSwap.is_down(pad_id, 3)
	for i in 4:
		face_down[i] = _key(FACE_KEYS[i]) or (pad_id >= 0 and ButtonSwap.is_down(pad_id, i))

	crawl = Vector2(
		float(_crawl_key(KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, pad_id)) - float(_crawl_key(KEY_LEFT, JOY_BUTTON_DPAD_LEFT, pad_id)),
		float(_crawl_key(KEY_UP, JOY_BUTTON_DPAD_UP, pad_id)))
	if hands_busy:
		_add_fishing_keys(delta)
	else:
		_add_keyboard(delta)
	reset_pressed = reset_down and not _reset_was_down
	_reset_was_down = reset_down
	switch_paddle_pressed = switch_down and not _switch_was_down
	_switch_was_down = switch_down


## Tells each paddle whether a key is working it, because keys are timed more strictly.
func describe_to(left: RefCounted, right: RefCounted) -> void:
	for pair: Array in [[_left_key, left], [_right_key, right]]:
		pair[1].is_keyboard = pair[0].is_active
		pair[1].resting = pair[0].resting if pair[0].is_active else 0.0


## This player's controller, or -1 without one.
func pad() -> int:
	if devices != null:
		return devices.pad(player)
	var pads := Input.get_connected_joypads()
	return -1 if pads.is_empty() else pads[0]


func has_keyboard() -> bool:
	return devices == null or devices.has_keyboard(player)


func _key(key: Key) -> bool:
	return has_keyboard() and Input.is_physical_key_pressed(key)


func _crawl_key(key: Key, button: JoyButton, pad_id: int) -> bool:
	return _key(key) or (pad_id >= 0 and Input.is_joy_button_pressed(pad_id, button))


## W A S D is the left stick, O works the right stick, Space and Shift are the triggers.
func _add_fishing_keys(delta: float) -> void:
	key_lean = Vector2(float(_key(KEY_D)) - float(_key(KEY_A)), float(_key(KEY_S)) - float(_key(KEY_W)))
	if key_lean != Vector2.ZERO:
		left_stick = key_lean.normalized()
	if _key(KEY_O):
		_reel_angle = wrapf(_reel_angle + key_reel_turns * TAU * delta, -PI, PI) if key_reel_turns > 0.0 else 0.0
		right_stick = Vector2(sin(_reel_angle), -cos(_reel_angle))
	right_trigger = 1.0 if _key(KEY_SPACE) else right_trigger
	left_trigger = 1.0 if _key(KEY_SHIFT) else left_trigger


## A and D swing the left and right paddles forward, and letting go pulls. S reverses the strokes. Space boosts.
func _add_keyboard(delta: float) -> void:
	var backward := _key(KEY_S)
	_left_key.step(delta, _key(KEY_A), backward)
	_right_key.step(delta, _key(KEY_D), backward)
	if _left_key.is_active:
		left_stick = _left_key.stick
	if _right_key.is_active:
		right_stick = _right_key.stick
	var space := _key(KEY_SPACE)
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
		if not _boosting.is_active or (where < -PI * 0.5 and where > -PI + deg_to_rad(TUNING.keyboard_boost_window_degrees)):
			_boosting = null  # Too late to release cleanly.
	if not tapped:
		return
	var starting: KeyboardPaddle = null
	for key: KeyboardPaddle in [_left_key, _right_key]:
		if key.is_active and key != _boosting and (starting == null or absf(key.from_entry()) < absf(starting.from_entry())):
			starting = key
	_boosting = starting
