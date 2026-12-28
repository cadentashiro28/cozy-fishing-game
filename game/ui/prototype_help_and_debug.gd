extends CanvasLayer
## Temporary prototype text. F1 or the Back/Select button shows live numbers for tuning.

const HELP := """Roll both sticks: forward, outward, back. Like two paddles.
Optional boost: squeeze a trigger as its paddle goes in, release as it comes out.
Bumpers: look left or right. Both: look down. Start: return to the beach.

Keyboard: W A S D paddle, Space boost, Q E look, R return, F1 numbers, Esc quit"""

@export var boat: Node3D
@export_multiline var help_text := HELP
## Keeps the help clear of anything shown at the top of the screen.
@export var help_at_bottom := false

var _help := Label.new()
var _numbers := Label.new()
var _toggle_was_down := false
var _help_time := 14.0
var _last_boost := 0.0


func _ready() -> void:
	for label: Label in [_help, _numbers]:
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_outline_color", Color(0.08, 0.2, 0.25))
		label.add_theme_constant_override("outline_size", 6)
		add_child(label)
	_help.text = help_text
	_help.position = Vector2(28, 24)
	if help_at_bottom:
		_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 28)
	_numbers.position = Vector2(28, 210)
	_numbers.visible = false


func _physics_process(_delta: float) -> void:
	_last_boost = maxf(boat.left.boost_quality, boat.right.boost_quality) if maxf(boat.left.boost_quality, boat.right.boost_quality) > 0.0 else _last_boost


func _process(delta: float) -> void:
	_help_time -= delta
	_help.modulate.a = clampf(_help_time, 0.0, 1.0)
	if Input.is_physical_key_pressed(KEY_ESCAPE):
		get_tree().quit()

	var pads := Input.get_connected_joypads()
	var toggle := Input.is_physical_key_pressed(KEY_F1)
	if not pads.is_empty():
		toggle = toggle or Input.is_joy_button_pressed(pads[0], JOY_BUTTON_BACK)
	if toggle and not _toggle_was_down:
		_numbers.visible = not _numbers.visible
		_help_time = 0.0 if not _numbers.visible else 9999.0
	_toggle_was_down = toggle
	if not _numbers.visible:
		return

	var controls: Node = boat.get_node("ControllerInput")
	_numbers.text = "Speed %.1f m/s   FPS %d\nController: %s\nSticks: L %s  R %s\nTriggers: L %.2f  R %.2f\nTurns per second: L %.2f  R %.2f\nLast boost timing: %d%%" % [
		boat.forward_speed(), Engine.get_frames_per_second(),
		Input.get_joy_name(pads[0]) if not pads.is_empty() else "none found",
		controls.left_stick.snappedf(0.01), controls.right_stick.snappedf(0.01),
		controls.left_trigger, controls.right_trigger,
		boat.left.turns_per_second, boat.right.turns_per_second, roundi(_last_boost * 100.0)]
