extends CanvasLayer
## Lap timer at the top, speed and its recent average at the bottom right.

const Lesson := preload("res://race/lesson_display.gd")
const FULL_BAR_KMH := 22.0

@export var boat: Node3D

var _timer := Label.new()
var _laps := Label.new()
var _message := Label.new()
var _speed := Label.new()
var _average := Label.new()
var _bar := ProgressBar.new()
var _message_left := 0.0
var _crashes_seen := 0
var _laps_seen := 0

## Set when this display is moved away from its race, for a split screen.
var race: Node


func _ready() -> void:
	if race == null:
		race = get_parent()
	_place(_timer, 44, Control.PRESET_CENTER_TOP, Vector2(-200, 16), Vector2(400, 56), HORIZONTAL_ALIGNMENT_CENTER)
	_place(_laps, 20, Control.PRESET_CENTER_TOP, Vector2(-300, 74), Vector2(600, 28), HORIZONTAL_ALIGNMENT_CENTER)
	_place(_message, 34, Control.PRESET_CENTER_TOP, Vector2(-300, 112), Vector2(600, 48), HORIZONTAL_ALIGNMENT_CENTER)
	_place(_speed, 40, Control.PRESET_BOTTOM_RIGHT, Vector2(-268, -100), Vector2(240, 52), HORIZONTAL_ALIGNMENT_RIGHT)
	_place(_average, 22, Control.PRESET_BOTTOM_RIGHT, Vector2(-268, -134), Vector2(240, 32), HORIZONTAL_ALIGNMENT_RIGHT)
	if race.is_lesson():
		var lesson := Lesson.new()
		lesson.race = race
		lesson.boat = boat
		add_child(lesson)
		for label: Label in [_timer, _laps, _message]:
			label.visible = false  # A clock would only rush them.
	_bar.max_value = FULL_BAR_KMH
	_bar.step = 0.0
	_bar.show_percentage = false
	for look: Array in [["background", Color(0.08, 0.2, 0.25, 0.5)], ["fill", Color("fbf6ea")]]:
		var box := StyleBoxFlat.new()
		box.bg_color = look[1]
		box.set_corner_radius_all(6)
		_bar.add_theme_stylebox_override(look[0], box)
	add_child(_bar)
	_bar.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bar.offset_left = -268
	_bar.offset_top = -42
	_bar.offset_right = -28
	_bar.offset_bottom = -30


func _process(delta: float) -> void:
	var kmh := absf(boat.forward_speed()) * 3.6
	_speed.text = "%.1f km/h" % kmh
	_bar.value = kmh
	_average.text = "avg %.1f km/h" % (boat.average_speed() * 3.6)
	_timer.text = clock(race.lap_time)

	var parts := PackedStringArray(["Lap %d" % (race.laps_done + 1) if race.has_started else "The clock starts at the banner"])
	if race.last_lap > 0.0:
		parts.append("Last " + clock(race.last_lap))
	if race.best_lap > 0.0:
		parts.append("Best " + clock(race.best_lap))
	_laps.text = "   ".join(parts)

	if race.crashes > _crashes_seen:
		_show("Bump!")
	if race.laps_done > _laps_seen:
		_show("New best lap!" if race.last_lap <= race.best_lap else "Lap finished")
	_crashes_seen = race.crashes
	_laps_seen = race.laps_done
	_message_left -= delta
	_message.modulate.a = clampf(_message_left, 0.0, 1.0)


static func clock(seconds: float) -> String:
	var hundredths := floori(seconds * 100.0)
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]


func _show(words: String) -> void:
	_message.text = words
	_message_left = 1.8


func _place(label: Label, font_size: int, corner: Control.LayoutPreset, offset: Vector2, size: Vector2, align: HorizontalAlignment) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", Color(0.08, 0.2, 0.25))
	label.add_theme_constant_override("outline_size", 8)
	label.horizontal_alignment = align
	add_child(label)
	label.set_anchors_preset(corner)
	label.offset_left = offset.x
	label.offset_top = offset.y
	label.offset_right = offset.x + size.x
	label.offset_bottom = offset.y + size.y
