extends CanvasLayer
## Temporary prototype text. F1 or the Back/Select button shows live numbers for tuning.

const HELP := """Roll both sticks: forward, outward, back. Like two paddles.
Optional boost: squeeze a trigger as its paddle goes in, release as it comes out.
Bumpers: look left or right. Both: look down. Start: return to the beach.

Keyboard: hold A and D to swing the left and right paddles forward, let go to pull. Keep a steady rhythm.
Boost: press Space as you let go, release it as the pull ends. Hold S to paddle backward.
Q E look, R return, F1 numbers, F2 thumbsticks, F3 two players, F4 swap A/B and X/Y, Esc menu
Tab or the top face button: switch between two sculling oars and one sweep paddle."""

const ButtonSwap := preload("res://player/face_button_swap.gd")

const SHARED_CONTROLLER_HELP := """Roll both sticks to paddle, or one to turn.
Boost: squeeze a trigger as its paddle goes in, release as it comes out.
Bumpers: look. Start: restart. Top face button: switch paddles.
%s: swap A/B and X/Y. F3: one player."""
const SHARED_KEYBOARD_HELP := """Hold A and D to swing the paddles forward, let go to pull. S: backward.
Boost: press Space as you let go, release it as the pull ends.
Q E: look. R: restart. Tab: switch paddles. F3: one player."""

@export var boat: Node3D
@export_multiline var help_text := HELP
## Keeps the help clear of anything shown at the top of the screen.
@export var help_at_bottom := false

var _help := Label.new()
var _numbers := Label.new()
var _toggle_was_down := false
var _help_time := 14.0
var _style := Label.new()
var _style_time := 0.0
var _was_alternating := false
var _last_boost := 0.0
var _shared_help := ""
var _swap_was_down := false


func _ready() -> void:
	for label: Label in [_help, _numbers, _style]:
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_outline_color", Color(0.08, 0.2, 0.25))
		label.add_theme_constant_override("outline_size", 6)
		add_child(label)
	_help.text = help_text
	_help.position = Vector2(28, 24)
	if _is_shared():
		# Half a screen is narrow. In the race, the bottom right corner is also taken.
		for label: Label in [_help, _style]:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_help.custom_minimum_size.x = 340 if help_at_bottom else 560
		_style.custom_minimum_size.x = 560
		_help.text = _describe_devices()
	if help_at_bottom:
		_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	_numbers.position = Vector2(28, 285)
	_numbers.visible = false
	_style.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_style.grow_horizontal = Control.GROW_DIRECTION_BOTH


func _physics_process(_delta: float) -> void:
	_last_boost = maxf(boat.left.boost_quality, boat.right.boost_quality) if maxf(boat.left.boost_quality, boat.right.boost_quality) > 0.0 else _last_boost


func _is_shared() -> bool:
	return boat.get_node("ControllerInput").devices != null


func _describe_devices() -> String:
	var controls: Node = boat.get_node("ControllerInput")
	var who := "Player %d: " % (controls.player + 1)
	if controls.pad() >= 0:
		return who + ("controller or keyboard\n" if controls.has_keyboard() else "controller\n") + SHARED_CONTROLLER_HELP % ("F4" if controls.player == 0 else "F5")
	if controls.has_keyboard():
		return who + "keyboard\n" + SHARED_KEYBOARD_HELP
	return who + "connect a controller to join in.\nF3: back to one player."


## Shows the help again whenever a player's controller or keyboard changes.
func _show_devices() -> void:
	var controls: Node = boat.get_node("ControllerInput")
	var now := _describe_devices()
	if now != _shared_help:
		_shared_help = now
		_help.text = now
		_help_time = maxf(_help_time, 14.0)
		if help_at_bottom:
			_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	if controls.pad() < 0 and not controls.has_keyboard():
		_help_time = maxf(_help_time, 1.0)  # Stays up until this player can play.


## Lets another display use the space.
func show_help(shown: bool) -> void:
	_help.visible = shown


## Says how to use the paddle for a few seconds after switching.
func _show_style(delta: float) -> void:
	_style_time -= delta
	if boat.alternating != _was_alternating:
		_was_alternating = boat.alternating
		_style_time = 6.0
		_style.text = "Sweep paddle: alternate left and right.\nTriggers: boost each side in turn. Keyboard: tap Space each time you swap sides." if boat.alternating \
			else "Sculling oars: stroke both sides together."
	_style.modulate.a = clampf(_style_time, 0.0, 1.0)


## F4 fixes player 1's controller and F5 fixes player 2's. The choice is remembered for that model.
func _swap_buttons(controls: Node, pad: int) -> void:
	var down := Input.is_physical_key_pressed(KEY_F4 if controls.player == 0 else KEY_F5)
	if down and not _swap_was_down:
		_style_time = 4.0
		_style.text = "Connect a controller first, then swap its buttons."
		if pad >= 0:
			var swapped := ButtonSwap.toggle(Input.get_joy_guid(pad))
			_style.text = "A/B and X/Y are now swapped on this controller. Saved." if swapped else "A/B and X/Y are back to normal on this controller. Saved."
	_swap_was_down = down


func _process(delta: float) -> void:
	_help_time -= delta
	if _is_shared():
		_show_devices()
	_help.modulate.a = clampf(_help_time, 0.0, 1.0)
	_show_style(delta)

	var controls: Node = boat.get_node("ControllerInput")
	var pad: int = controls.pad()
	_swap_buttons(controls, pad)
	var toggle := Input.is_physical_key_pressed(KEY_F1)
	if pad >= 0:
		toggle = toggle or Input.is_joy_button_pressed(pad, JOY_BUTTON_BACK)
	if toggle and not _toggle_was_down:
		_numbers.visible = not _numbers.visible
		_help_time = 0.0 if not _numbers.visible else 9999.0
	_toggle_was_down = toggle
	if not _numbers.visible:
		return

	_numbers.text = "Speed %.1f m/s   Average %.1f m/s   FPS %d\nController: %s\nSticks: L %s  R %s\nTriggers: L %.2f  R %.2f\nTurns per second: L %.2f  R %.2f\nLast boost timing: %d%%" % [
		boat.forward_speed(), boat.average_speed(), Engine.get_frames_per_second(),
		Input.get_joy_name(pad) if pad >= 0 else "none found",
		controls.left_stick.snappedf(0.01), controls.right_stick.snappedf(0.01),
		controls.left_trigger, controls.right_trigger,
		boat.left.turns_per_second, boat.right.turns_per_second, roundi(_last_boost * 100.0)]
