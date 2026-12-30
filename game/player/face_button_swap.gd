extends RefCounted
## Some controllers report A and B, and X and Y, the other way around. This remembers which ones,
## by model, so each controller only has to be fixed once.

const SECTION := "swapped_face_buttons"

static var file := "user://controller_settings.cfg"
static var _swapped := {}
static var _is_loaded := false


## The engine's number for a face button, given its position: bottom, right, left, top.
static func engine_button(position: int, swapped: bool) -> int:
	return position ^ 1 if swapped else position  # Trades 0 with 1, and 2 with 3.


static func is_down(pad: int, position: int) -> bool:
	return Input.is_joy_button_pressed(pad, engine_button(position, is_swapped(Input.get_joy_guid(pad))) as JoyButton)


static func is_swapped(model: String) -> bool:
	_load()
	return _swapped.get(model, false)


## Returns whether the buttons are swapped now.
static func toggle(model: String) -> bool:
	_load()
	_swapped[model] = not _swapped.get(model, false)
	var settings := ConfigFile.new()
	settings.load(file)
	settings.set_value(SECTION, model, _swapped[model])
	if settings.save(file) != OK:
		push_warning("The controller setting could not be saved.")
	return _swapped[model]


static func forget_loaded() -> void:
	_swapped.clear()
	_is_loaded = false


static func _load() -> void:
	if _is_loaded:
		return
	_is_loaded = true
	var settings := ConfigFile.new()
	if settings.load(file) != OK or not settings.has_section(SECTION):
		return
	for model in settings.get_section_keys(SECTION):
		_swapped[model] = settings.get_value(SECTION, model) == true
