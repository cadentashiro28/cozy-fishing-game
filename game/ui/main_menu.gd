extends Control
## The first screen: every way to play, and rooms for racing friends online. The lake drifts by behind it.
## Works with a mouse, the keyboard, or a controller.

const Connection := preload("res://online/race_connection.gd")
const RaceServer := preload("res://online/race_server.gd")
const Messages := preload("res://online/online_messages.gd")
const Course := preload("res://race/race_course.gd")
const TwoPlayers := preload("res://world/one_or_two_players.gd")

const LAKE := "res://world/paddling_lake.tscn"
const RACE := "res://race/buoy_race.tscn"
const FISHING := "res://fishing/fishing_lake.tscn"

const CREAM := Color("fbf6ea")
const DEEP := Color(0.08, 0.2, 0.25)
const CORAL := Color("e8604c")

static var settings_file := "user://online_settings.cfg"

var status := Label.new()

var _pages := {}
var _camera: Camera3D
var _players := Button.new()
var _name := LineEdit.new()
var _address := LineEdit.new()
var _code := LineEdit.new()
var _online_buttons: Array[Button] = []
var _room_code := Label.new()
var _racers := Label.new()
var _laps := Button.new()
var _start := Button.new()
var _lap_count := 2
var _track_buttons: Array[Button] = []


func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	if "server" in words:
		_become_server(words)
		return
	_show_lake()
	_build_look()
	_build_pages()
	_load_settings()
	_show_page("main")
	if Connection.why_lost != "":
		_show_page("online")
		status.text = Connection.why_lost
		Connection.why_lost = ""


## The same program is also the race server: add -- server when starting it.
func _become_server(words: PackedStringArray) -> void:
	var port := Messages.DEFAULT_PORT
	for word in words:
		if word.begins_with("port="):
			port = int(word.trim_prefix("port="))
	var server := RaceServer.new()
	add_child(server)
	if server.listen(port) != OK:
		printerr("Port %d is not free. Is a race server already running?" % port)
		get_tree().quit(1)
		return
	server.take_over_program()
	print("Race server ready on UDP port %d. Ctrl+C stops it." % port)


func _process(delta: float) -> void:
	if _camera != null:
		_camera.rotate_y(delta * 0.02)


func _show_lake() -> void:
	var lake: Node = load(LAKE).instantiate()
	lake.set_script(null)
	for part: String in ["Boat", "Interface"]:
		lake.get_node(part).free()
	add_child(lake)
	_camera = Camera3D.new()
	_camera.position = Vector3(0, 3.5, 40)
	_camera.rotation_degrees = Vector3(-4, 20, 0)
	_camera.rotation_order = EULER_ORDER_YXZ
	_camera.far = 500.0
	add_child(_camera)
	_camera.make_current()


func _build_look() -> void:
	var look := Theme.new()
	look.default_font_size = 24
	for state: Array in [["normal", CREAM], ["hover", Color.WHITE], ["pressed", Color("f0d9a0")], ["disabled", Color(CREAM, 0.45)]]:
		look.set_stylebox(state[0], "Button", _box(state[1]))
	var ring := _box(Color.TRANSPARENT)
	ring.draw_center = false
	ring.set_border_width_all(4)
	ring.border_color = CORAL
	look.set_stylebox("focus", "Button", ring)
	for shade in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		look.set_color(shade, "Button", DEEP)
	look.set_color("font_disabled_color", "Button", Color(DEEP, 0.6))
	look.set_stylebox("normal", "LineEdit", _box(Color(CREAM, 0.92)))
	look.set_stylebox("focus", "LineEdit", ring)
	look.set_color("font_color", "LineEdit", DEEP)
	look.set_color("caret_color", "LineEdit", DEEP)
	look.set_color("font_placeholder_color", "LineEdit", Color(DEEP, 0.55))
	look.set_color("font_color", "Label", CREAM)
	look.set_color("font_outline_color", "Label", DEEP)
	look.set_constant("outline_size", "Label", 8)
	theme = look


func _box(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(10)
	box.content_margin_left = 18
	box.content_margin_right = 18
	box.content_margin_top = 9
	box.content_margin_bottom = 9
	return box


func _build_pages() -> void:
	var main := _add_page("main", "Cozy Fishing Game")
	_add_button(main, "Learn to row", _play_race.bind(Course.LEARN_TO_ROW))
	_add_button(main, "Paddle the lake", _play.bind(LAKE))
	_add_button(main, "Buoy race", _play_race.bind(null))
	_add_track_button(main)
	_add_button(main, "Fishing", _play.bind(FISHING))
	_players.pressed.connect(func() -> void:
		TwoPlayers.two_players = not TwoPlayers.two_players
		_describe_players())
	main.add_child(_players)
	_describe_players()
	_add_button(main, "Race friends online", _show_page.bind("online"))
	_add_button(main, "Quit", get_tree().quit)

	var online := _add_page("online", "Race friends online")
	_add_field(online, "Your name", _name, Messages.LONGEST_NAME)
	_add_field(online, "Server", _address, 100)
	_address.placeholder_text = "Address of the race server"
	_online_buttons.append(_add_button(online, "Make a room", _connect_then.bind(false)))
	_add_field(online, "Room code", _code, Messages.CODE_LENGTH)
	_code.placeholder_text = "4 letters from a friend"
	_code.text_submitted.connect(func(_text: String) -> void: _connect_then(true))
	_online_buttons.append(_add_button(online, "Join", _connect_then.bind(true)))
	_add_button(online, "Back", _go_back)

	var room := _add_page("room", "Your room")
	_room_code.add_theme_font_size_override("font_size", 64)
	for label: Label in [_room_code, _racers]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		room.add_child(label)
	_laps.pressed.connect(func() -> void:
		_lap_count = _lap_count % Messages.MAX_LAPS + 1
		_describe_room())
	room.add_child(_laps)
	_add_track_button(room)
	_start.text = "Start the race"
	_start.pressed.connect(func() -> void: Connection.current.start_race(_lap_count, Course.chosen))
	room.add_child(_start)
	_add_button(room, "Leave", _go_back)

	var version := Label.new()
	version.text = "v" + str(ProjectSettings.get_setting("application/config/version"))
	version.add_theme_font_size_override("font_size", 16)
	add_child(version)
	version.set_anchors_and_offsets_preset(PRESET_BOTTOM_RIGHT, PRESET_MODE_MINSIZE, 16)
	add_child(status)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	status.offset_top = -56
	status.offset_bottom = -16


func _add_page(page_name: String, title: String) -> VBoxContainer:
	var middle := CenterContainer.new()
	add_child(middle)
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var page := VBoxContainer.new()
	page.custom_minimum_size.x = 440
	page.add_theme_constant_override("separation", 12)
	middle.add_child(page)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 48)
	page.add_child(heading)
	_pages[page_name] = middle
	return page


func _add_button(page: Node, words: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.pressed.connect(action)
	page.add_child(button)
	return button


## Each press moves on to the next track. Every track button shows the same choice.
func _add_track_button(page: Node) -> void:
	_track_buttons.append(_add_button(page, "", func() -> void:
		Course.chosen = (Course.chosen + 1) % Course.TRACKS.size()
		_describe_track()))
	_describe_track()


func _describe_track() -> void:
	for button in _track_buttons:
		button.text = "Track: " + Course.TRACKS[Course.chosen].NAME


func _add_field(page: Node, words: String, field: LineEdit, longest: int) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = words
	label.custom_minimum_size.x = 130
	row.add_child(label)
	field.max_length = longest
	field.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(field)
	page.add_child(row)


func _show_page(page_name: String) -> void:
	for other: String in _pages:
		_pages[other].visible = other == page_name
	status.text = ""
	_focus_first(page_name)


func _focus_first(page_name: String) -> void:
	for button: Button in _pages[page_name].find_children("*", "Button", true, false):
		if button.visible and not button.disabled:
			button.grab_focus()
			return


func _describe_players() -> void:
	_players.text = "Players here: 2, split screen" if TwoPlayers.two_players else "Players here: 1"


func _play_race(lesson: GDScript) -> void:
	Course.lesson = lesson
	_play(RACE)


func _play(scene: String) -> void:
	get_tree().change_scene_to_file(scene)


## Esc, or the right face button.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _pages.is_empty():
		_go_back()


func _go_back() -> void:
	if Connection.current != null:
		Connection.current.close()
		_allow_connecting(true)
		_show_page("online")
	else:
		_show_page("main")


func _connect_then(join: bool) -> void:
	if join and _code.text.strip_edges().length() != Messages.CODE_LENGTH:
		status.text = "Type the 4 letter room code first."
		return
	if _address.text.strip_edges() == "":
		status.text = "Type the race server's address first."
		return
	_save_settings()
	var connection := Connection.new()
	get_tree().root.add_child(connection)
	if not connection.open(_address.text, _name.text):
		connection.close()
		status.text = "That server address does not work."
		return
	Connection.current = connection
	_allow_connecting(false)
	status.text = "Connecting..."
	connection.welcomed.connect(func() -> void:
		if join:
			connection.join_room(_code.text)
		else:
			connection.create_room())
	connection.refused.connect(_on_failed)
	connection.lost.connect(_on_failed)
	connection.room_changed.connect(_on_room_changed)


func _allow_connecting(allowed: bool) -> void:
	for button in _online_buttons:
		button.disabled = not allowed


func _on_failed(why: String) -> void:
	Connection.why_lost = ""
	if Connection.current != null:
		Connection.current.close()
	_allow_connecting(true)
	_show_page("online")
	status.text = why


func _on_room_changed() -> void:
	if Connection.current.room.is_racing:
		TwoPlayers.two_players = false
		Course.lesson = null
		Course.chosen = Connection.current.room.track
		get_tree().change_scene_to_file.call_deferred(RACE)
		return
	if not _pages.room.visible:
		_show_page("room")
	_describe_room()


func _describe_room() -> void:
	var room: Dictionary = Connection.current.room
	var is_host: bool = Connection.current.is_host()
	_room_code.text = room.code
	var names := PackedStringArray()
	for racer: Dictionary in room.racers:
		names.append(racer.name + (" (you)" if racer.id == Connection.current.my_id else ""))
	_racers.text = "\n".join(names)
	_laps.text = "Laps: %d" % _lap_count
	_laps.visible = is_host
	_track_buttons[1].visible = is_host
	_start.visible = is_host
	status.text = "Tell your friends the code, then start when everyone is here." if is_host else "Waiting for %s to start." % room.racers[0].name
	if get_viewport().gui_get_focus_owner() == null or not get_viewport().gui_get_focus_owner().is_visible_in_tree():
		_focus_first("room")


func _load_settings() -> void:
	var settings := ConfigFile.new()
	settings.load(settings_file)
	_name.text = settings.get_value("online", "name", "")
	_address.text = settings.get_value("online", "server", "")
	if _address.text == "":
		_address.text = ProjectSettings.get_setting("online/server_address", "")


## The usual server is not written down, so everyone follows if it ever moves.
func _save_settings() -> void:
	var settings := ConfigFile.new()
	settings.set_value("online", "name", _name.text)
	var is_usual: bool = _address.text == ProjectSettings.get_setting("online/server_address", "")
	settings.set_value("online", "server", "" if is_usual else _address.text)
	settings.save(settings_file)
