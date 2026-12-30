extends CanvasLayer
## Turns the buoy race into an online one: the countdown, the other boats, and the standings.
## Removes itself when playing offline.

const Connection := preload("res://online/race_connection.gd")
const OtherBoat := preload("res://online/other_boat.gd")
const Bumping := preload("res://boat/boat_bumping.gd")
const RaceHud := preload("res://race/race_hud.gd")

const STEPS_PER_MESSAGE := 2  ## 30 messages a second.
const LANES: Array[float] = [-0.6, 0.0, 0.6]  ## Shares of the way from the middle to a rope.
const FIRST_ROW := 16.0  ## Metres behind the start line.
const BETWEEN_ROWS := 6.0
const SMALLEST_THUD := 0.6

@export var boat: Node3D
@export var race: Node

var others := {}
var is_done := false

var _connection: Node
var _round := -1
var _steps := 0
var _standings := Label.new()
var _countdown := Label.new()
var _prompt := Label.new()


func _enter_tree() -> void:
	_connection = Connection.current
	if _connection == null:
		queue_free()
		process_mode = Node.PROCESS_MODE_DISABLED
		return
	boat.can_restart = false
	var help: Node = get_parent().get_node("Interface")
	help.help_text = help.help_text.replace(" Start: restart the race.", "").replace("R restart, ", "").replace("F3 two players, ", "").replace("Esc menu", "Esc leave the race")


func _ready() -> void:
	if _connection == null:
		return
	var ghost: Node3D = race.get_node("Ghost")
	ghost.process_mode = Node.PROCESS_MODE_DISABLED
	ghost.visible = false
	for look: Array in [[_standings, 22], [_countdown, 120], [_prompt, 26]]:
		var label: Label = look[0]
		label.add_theme_font_size_override("font_size", look[1])
		label.add_theme_color_override("font_outline_color", Color(0.08, 0.2, 0.25))
		label.add_theme_constant_override("outline_size", 8)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
		add_child(label)
	_standings.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_standings.grow_horizontal = Control.GROW_DIRECTION_END
	_standings.position = Vector2(28, 24)
	_countdown.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_countdown.offset_top = 170
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_prompt.offset_top = -80
	_connection.room_changed.connect(_on_room_changed)
	_connection.boat_moved.connect(_on_boat_moved)
	_connection.lost.connect(_on_lost)
	_on_room_changed()


## Leaving the lake leaves the room.
func _exit_tree() -> void:
	if is_instance_valid(_connection):
		_connection.close()


## True for the moment between losing the server and getting back to the menu.
func _is_cut_off() -> bool:
	return not is_instance_valid(_connection) or _connection.room.is_empty()


## Seconds since the start signal. Negative during the countdown.
func race_seconds() -> float:
	return (_connection.server_now() - _connection.room.go_at) / 1000.0


func _on_room_changed() -> void:
	var here := {}
	var racers: Array = _connection.room.racers
	for slot in racers.size():
		var racer: Dictionary = racers[slot]
		here[racer.id] = true
		if racer.id == _connection.my_id:
			if _connection.room.round != _round:
				_line_up(slot, racer.paint)
		elif not others.has(racer.id):
			var other := OtherBoat.new(_connection, racer.name, racer.paint)
			others[racer.id] = other
			boat.add_sibling.call_deferred(other)  # The scene may still be setting itself up.
	for id: int in others.keys():
		if not here.has(id):
			others[id].queue_free()
			others.erase(id)


func _line_up(slot: int, paint: int) -> void:
	_round = _connection.room.round
	is_done = false
	boat.get_node("Hull").paint(OtherBoat.paint_color(paint))
	race.start_right = LANES[slot % LANES.size()] * race.course.half_width_at(0.0)
	race.run_up = FIRST_ROW + BETWEEN_ROWS * (slot / LANES.size())
	race.begin()
	boat.is_held = true


func _on_boat_moved(id: int, move: Dictionary) -> void:
	if others.has(id):
		others[id].hear(move)


func _on_lost(_why: String) -> void:
	get_tree().change_scene_to_file.call_deferred("res://ui/main_menu.tscn")


func _physics_process(_delta: float) -> void:
	if _is_cut_off():
		return
	boat.is_held = race_seconds() < 0.0
	if not boat.is_held:
		# Each game moves only its own boat. The other game does the same with its half of the bump.
		for other: Node3D in others.values():
			if other.visible and Bumping.separate(boat, other) > SMALLEST_THUD:
				boat.get_node("Sounds").crash()
	if not is_done and race.laps_done >= _connection.room.laps:
		is_done = true
		_connection.finish(race_seconds())
	_steps += 1
	if _steps % STEPS_PER_MESSAGE == 0:
		_connection.send_move(boat, race.progress)


func _process(_delta: float) -> void:
	if _is_cut_off():
		return
	var since := race_seconds()
	_countdown.visible = since < 1.0
	_countdown.text = "Go!" if since >= 0.0 else str(ceili(-since)) if since > -3.0 else "Get ready"
	_standings.text = _describe_standings()
	_prompt.text = ""
	if not _connection.room.is_racing or (is_done and _connection.is_host()):
		_prompt.text = "Enter or Start: race again" if _connection.is_host() else "Waiting for %s to start the next race" % _connection.room.racers[0].name


func _describe_standings() -> String:
	var racers: Array = _connection.room.racers.duplicate()
	racers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if a.finish > 0.0 or b.finish > 0.0:
			return b.finish <= 0.0 or (a.finish > 0.0 and a.finish < b.finish)
		return _progress_of(a.id) > _progress_of(b.id))
	var lines := PackedStringArray()
	for i in racers.size():
		var racer: Dictionary = racers[i]
		var line := "%d  %s" % [i + 1, racer.name]
		if racer.id == _connection.my_id:
			line += " (you)"
		if racer.finish > 0.0:
			line += "   " + RaceHud.clock(racer.finish)
		else:
			line += "   lap %d of %d" % [clampi(int(_progress_of(racer.id) / race.course.length) + 1, 1, _connection.room.laps), _connection.room.laps]
		lines.append(line)
	lines.append("%d ms" % roundi(_connection.delay_ms))
	return "\n".join(lines)


func _progress_of(id: int) -> float:
	return others[id].progress if others.has(id) else race.progress


func _unhandled_input(event: InputEvent) -> void:
	var is_start: bool = (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_ENTER, KEY_KP_ENTER]) \
		or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START)
	if is_start and not _is_cut_off() and _connection.is_host() and (is_done or not _connection.room.is_racing):
		_connection.start_race(_connection.room.laps, _connection.room.track)
