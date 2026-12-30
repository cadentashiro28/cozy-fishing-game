extends Control
## The words of a lesson, with moving pictures of what the hands should do.

const LIGHT := Color("fbf6ea")
const DARK := Color(0.08, 0.2, 0.25)
const CORAL := Color("f2503b")
const RING := 38.0
const TURNS_PER_SECOND := 0.9
const STUCK_SECONDS := 7.0
const WORDS_TOP := 24.0
const HANDS_DOWN := 0.57  ## How far down the screen. Below the banners and above the boat.
const HANDS_DOWN_SHARED := 0.49  ## Half a screen also has its help text there.

var race: Node
var boat: Node3D

var _words := Label.new()
var _hands := ""
var _uses_keyboard := false
var _time := 0.0
var _farthest := 0.0
var _since_farther := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_words.add_theme_font_size_override("font_size", 32)
	_words.add_theme_color_override("font_color", LIGHT)
	_words.add_theme_color_override("font_outline_color", DARK)
	_words.add_theme_constant_override("outline_size", 10)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_words)
	_words.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	_words.offset_left = 24
	_words.offset_right = -24
	_words.offset_top = WORDS_TOP
	_words.offset_bottom = WORDS_TOP + 90
	_farthest = race.progress
	if boat.get_node("ControllerInput").devices == null:
		race.get_parent().get_node("Interface").show_help(false)  # One thing to read at a time.


func _process(delta: float) -> void:
	_time += delta
	_notice_controls()
	_notice_stuck(delta)
	var step := _step_now()
	_hands = step[0]
	_words.text = step[2 if _uses_keyboard else 1]
	queue_redraw()


## Shows whichever the player last rowed with. Before that, a connected controller wins.
func _notice_controls() -> void:
	if boat.left.is_paddling or boat.right.is_paddling:
		_uses_keyboard = boat.left.is_keyboard or boat.right.is_keyboard
	elif race.progress <= -race.run_up + 1.0:
		_uses_keyboard = boat.get_node("ControllerInput").pad() < 0


## Only counts once they have begun, so nobody is called stuck while still reading.
func _notice_stuck(delta: float) -> void:
	if race.progress < _farthest - 10.0:
		_farthest = race.progress  # They started over.
	if race.progress > _farthest + 1.0:
		_farthest = race.progress
		_since_farther = 0.0
	elif boat.left.is_paddling or boat.right.is_paddling:
		_since_farther += delta


func is_stuck() -> bool:
	return _since_farther > STUCK_SECONDS


## Hands, words for a controller, words for the keyboard.
func _step_now() -> Array:
	var lesson: GDScript = race.course.track
	if race.is_finished():
		return lesson.DONE
	if is_stuck():
		return lesson.STUCK
	var now: Array = lesson.STEPS[0]
	for step: Array in lesson.STEPS:
		if race.progress >= step[0]:
			now = step
	return now.slice(1)


func _draw() -> void:
	if _hands == "":
		return
	for side: float in [-1.0, 1.0]:
		var works := _hands in ["both", "back"] or _hands == ("left" if side < 0.0 else "right")
		var middle := Vector2(size.x * 0.5 + side * 62.0, _hands_y())
		if _uses_keyboard:
			_draw_key(middle, "A" if side < 0.0 else "D", works)
		else:
			_draw_stick(middle, side, works)
	if _uses_keyboard and _hands == "back":
		_draw_key(Vector2(size.x * 0.5, _hands_y()), "S", true, true)


func _hands_y() -> float:
	return size.y * (HANDS_DOWN if boat.get_node("ControllerInput").devices == null else HANDS_DOWN_SHARED)


func _draw_stick(middle: Vector2, side: float, works: bool) -> void:
	draw_circle(middle, RING + 5.0, Color(DARK, 0.55 if works else 0.3))
	draw_arc(middle, RING, 0.0, TAU, 40, Color(LIGHT, 0.6 if works else 0.25), 3.0, true)
	var dot := middle
	if works:
		var turning := -1.0 if _hands == "back" else 1.0
		var angle := _time * TURNS_PER_SECOND * TAU * turning
		for i in 8:  # A fading tail shows which way it goes.
			dot = middle + _around(angle - (8 - i) * 0.14 * turning, side)
			draw_circle(dot, 3.0 + i, Color(CORAL, 0.08 * i))
		dot = middle + _around(angle, side)
	draw_circle(dot, 13.0, LIGHT if works else Color(LIGHT, 0.4))


## Angle 0 is pushed forward, and a quarter turn is outward.
func _around(angle: float, side: float) -> Vector2:
	return Vector2(sin(angle) * side, -cos(angle)) * RING


func _draw_key(middle: Vector2, letter: String, works: bool, stays_down := false) -> void:
	var down := works and (stays_down or fmod(_time, 1.1) < 0.55)
	var box := StyleBoxFlat.new()
	box.bg_color = CORAL if down else Color(LIGHT, 0.95 if works else 0.35)
	box.set_corner_radius_all(10)
	box.border_color = DARK
	box.set_border_width_all(3)
	box.border_width_bottom = 3 if down else 9
	var area := Rect2(middle - Vector2(30, 30) + Vector2(0, 6 if down else 0), Vector2(60, 60 if not down else 54))
	draw_style_box(box, area)
	draw_string(ThemeDB.fallback_font, Vector2(area.position.x, area.get_center().y + 10), letter, HORIZONTAL_ALIGNMENT_CENTER, 60, 30, LIGHT if down else DARK)
