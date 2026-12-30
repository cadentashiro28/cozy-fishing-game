extends SceneTree
## Run: godot --headless --path game --script res://tests/test_two_players.gd

const PlayerDevices := preload("res://player/player_devices.gd")
const Bumping := preload("res://boat/boat_bumping.gd")
const Boat := preload("res://boat/boat_movement.gd")

var failures := 0


## Somebody may be playing with a real controller while the tests run.
class NoControllers extends PlayerDevices:
	func update(_connected: Array[int]) -> void:
		super.update([])


func _initialize() -> void:
	check_devices()
	check_bumping()
	await check_scene("res://world/paddling_lake.tscn")
	await check_scene("res://race/buoy_race.tscn")
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func check_devices() -> void:
	var devices := PlayerDevices.new()
	devices.update([])
	check("with no controllers, player 1 has the keyboard", devices.has_keyboard(0) and devices.pad(0) < 0 and devices.pad(1) < 0)
	devices.update([4])
	check("with one, player 2 has the keyboard", devices.pad(0) == 4 and devices.pad(1) < 0 and devices.has_keyboard(1))
	devices.update([4, 7])
	check("with two, each player has one", devices.pad(0) == 4 and devices.pad(1) == 7)
	devices.update([7])
	check("losing player 1's leaves player 2's alone", devices.pad(1) == 7 and devices.pad(0) < 0 and devices.has_keyboard(0))
	devices.update([4, 7])
	check("reconnecting gives it back", devices.pad(0) == 4 and devices.pad(1) == 7)
	devices.update([4])
	devices.update([])
	check("a lost controller never takes the other player's keyboard", devices.has_keyboard(1))


func check_bumping() -> void:
	var a := Boat.new()
	var b := Boat.new()
	b.position = Vector3(5, 0, 0)
	check("boats apart do not touch", Bumping.separate(a, b) == 0.0 and a.position == Vector3.ZERO)
	b.position = Vector3(0.9, 0, 0)
	a.velocity = Vector3(2, 0, 0)
	var impact := Bumping.separate(a, b)
	check("a bump passes speed along", impact > 1.5 and b.velocity.x > 0.5 and a.velocity.x < 1.5)
	for i in 20:
		Bumping.separate(a, b)
	check("boats end up apart", b.position.x - a.position.x > 1.2)
	a.free()
	b.free()


func check_scene(path: String) -> void:
	var setup: GDScript = load("res://world/one_or_two_players.gd")
	setup.two_players = true
	change_scene_to_file(path)
	await scene_changed
	await wait(10)
	var scene := current_scene
	var is_race := scene.has_node("Race")
	var boats := [scene.get_node("Boat"), scene.get_node("Boat2")]
	if is_race:
		for race: String in ["Race", "Race2"]:
			scene.get_node(race).save_folder = OS.get_cache_dir()
	check("both boats start side by side in " + path.get_file(), absf(boats[0].position.distance_to(boats[1].position) - 5.0) < 0.3)
	check("the race course is built once", scene.find_children("CourseShapes*", "", true, false).size() == (1 if is_race else 0))
	if is_race:
		var ghost: MeshInstance3D = scene.get_node("Race2/Ghost").get_child(0)
		var seen := []
		for player in 2:
			var camera: Camera3D = scene.get_node("SplitScreen/View%d" % (player + 1)).get_camera_3d()
			seen.append(camera.cull_mask & ghost.layers != 0)
		check("player 2's ghost shows only to player 2", seen == [false, true])
	check("the main window skips the hidden third view", root.disable_3d)

	var devices := NoControllers.new()
	for boat: Node3D in boats:
		boat.get_node("ControllerInput").devices = devices
	var starts := [boats[0].position, boats[1].position]
	for stroke in 3:
		press(KEY_A, true)
		press(KEY_D, true)
		await wait(33)
		press(KEY_A, false)
		press(KEY_D, false)
		await wait(33)
	var keyboard_boat := 0
	var other := 1 - keyboard_boat
	check("the keyboard moves only its own boat", boats[keyboard_boat].forward_speed() > 0.3 and absf(boats[other].forward_speed()) < 0.1)

	var rowed: float = boats[keyboard_boat].position.distance_to(starts[keyboard_boat])
	boats[other].get_node("ControllerInput").autopilot = func(controls: Node, _delta: float) -> void: controls.reset_pressed = true
	await wait(3)
	var is_back: bool = boats[keyboard_boat].position.distance_to(starts[keyboard_boat]) < rowed * 0.5
	check("the boat had really moved (%.2f m)" % rowed, rowed > 1.0)
	check("one restart resets both racers" if is_race else "on the lake, a restart is only for yourself", is_back == is_race)

	press(KEY_F3, true)
	press(KEY_F3, false)
	await scene_changed
	await wait(10)
	check("F3 goes back to one player", not setup.two_players and not current_scene.has_node("Boat2") and not root.disable_3d)
	press(KEY_F3, true)
	press(KEY_F3, false)
	await scene_changed
	await wait(10)
	check("F3 brings player 2 back", current_scene.has_node("Boat2") and current_scene.has_node("SplitScreen"))


func wait(steps: int) -> void:
	for i in steps:
		await physics_frame


func press(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)


func check(what: String, passed: bool) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		failures += 1
