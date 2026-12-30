extends SceneTree
## Opens every way to play from the menu, and comes back with Esc.
## Run: godot --headless --path game --script res://tests/test_menu.gd

const Connection := preload("res://online/race_connection.gd")
const RaceServer := preload("res://online/race_server.gd")

var failures := 0
var port := 30000 + (OS.get_process_id() + 7777) % 20000


func _initialize() -> void:
	load("res://ui/main_menu.gd").settings_file = OS.get_cache_dir().path_join("menu_test_%d.cfg" % OS.get_process_id())
	change_scene_to_file("res://ui/main_menu.tscn")
	await scene_changed
	await steps(3)
	check("something is ready to press", root.gui_get_focus_owner() is Button)
	for words: String in ["Learn to row", "Paddle the lake", "Buoy race", "Fishing"]:
		push(words)
		await scene_changed
		await steps(5)
		var opened := current_scene.name
		if words in ["Learn to row", "Buoy race"]:
			check("%s starts the right track" % words, current_scene.get_node("Race").is_lesson() == (words == "Learn to row"))
		press(KEY_ESCAPE)
		await scene_changed
		await steps(5)
		check("%s opens %s, and Esc comes back" % [words, opened], current_scene.name == "MainMenu" and opened != "MainMenu")
	push("Track: First loop")
	push("Buoy race")
	await scene_changed
	await steps(5)
	check("the menu picks the track", current_scene.get_node("Race").course.track.NAME == "Tight squeeze")
	press(KEY_ESCAPE)
	await scene_changed
	await steps(5)
	check("the menu remembers the track", find_button("Track: Tight squeeze") != null)
	push("Race friends online")
	await check_online()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func check_online() -> void:
	var menu := current_scene
	push("Join")
	check("joining needs a code", menu.status.text.contains("code"))
	menu._address.text = ""
	push("Make a room")
	check("and a server", menu.status.text.contains("address"))
	var server := RaceServer.new()
	root.add_child(server)
	server.listen(port)
	menu._address.text = "127.0.0.1:%d" % port
	menu._name.text = "Ada"
	push("Make a room")
	await steps(40)
	check("making a room shows its code", menu._pages.room.visible and menu._room_code.text.length() == 4 and menu._racers.text == "Ada (you)")
	push("Start the race")
	await scene_changed
	await steps(5)
	check("starting opens the race", current_scene.name == "BuoyRace" and current_scene.has_node("OnlineRace") and current_scene.get_node("Race").course.track.NAME == "Tight squeeze")
	press(KEY_ESCAPE)
	await scene_changed
	await steps(10)
	check("Esc leaves the room", Connection.current == null and server.rooms.is_empty())
	push("Race friends online")
	check("the name and server are remembered", current_scene._name.text == "Ada" and current_scene._address.text.ends_with(str(port)))
	push("Make a room")
	await steps(40)
	server.free()
	for i in 60 * 12:
		await physics_frame
		if Connection.current == null:
			break
	check("losing the server says so (%s)" % current_scene.status.text, current_scene.status.text.contains("lost") and current_scene._pages.online.visible)
	DirAccess.remove_absolute(load("res://ui/main_menu.gd").settings_file)


func push(words: String) -> void:
	var button := find_button(words)
	check("found the button: " + words, button != null)
	if button != null:
		button.pressed.emit()


func find_button(words: String) -> Button:
	for button: Button in current_scene.find_children("*", "Button", true, false):
		if button.text == words and button.is_visible_in_tree() and not button.disabled:
			return button
	return null


func press(key: Key) -> void:
	for down in [true, false]:
		var event := InputEventKey.new()
		event.physical_keycode = key
		event.keycode = key
		event.pressed = down
		Input.parse_input_event(event)


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func check(what: String, passed: bool) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		failures += 1
