extends SceneTree
## Plays the real scene, faster than life.
## Run: godot --headless --path game --script res://tests/test_fishing_scene.gd

const PlayerDevices := preload("res://player/player_devices.gd")
const Bot := preload("res://tests/fishing_bot.gd")
const SCENE := "res://fishing/fishing_lake.tscn"
const FASTER := 12
const CHECKS := 16  ## An error stops a function early, so make sure nothing was skipped.

var failures := 0
var checked := 0


## Somebody may be playing with a real controller while the tests run.
class NoControllers extends PlayerDevices:
	func update(_connected: Array[int]) -> void:
		super.update([])


func _initialize() -> void:
	seed(11)
	Engine.time_scale = FASTER
	Engine.physics_ticks_per_second = 60 * FASTER  # Keeps every step the length it is in the real game.
	Engine.max_physics_steps_per_frame = FASTER * 4
	load("res://world/one_or_two_players.gd").two_players = false
	await open()
	await check_whole_loop()
	await check_keyboard()
	load("res://world/one_or_two_players.gd").two_players = true
	await open()
	await check_two_players()
	check("no check was skipped", checked == CHECKS, checked)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func open() -> void:
	change_scene_to_file(SCENE)
	await scene_changed
	await wait(20)


func check_whole_loop() -> void:
	var fishing := current_scene.get_node("Boat/Fishing")
	var controls := current_scene.get_node("Boat/ControllerInput")
	var boat := current_scene.get_node("Boat")
	var bot := Bot.new()
	bot.fishing = fishing
	controls.autopilot = bot.drive
	for choice: Array in [["cat", 0], ["freed", 1], ["wall", 3]]:
		bot.choice = choice[1]
		var limit := bot.time + 400.0
		while fishing.tally[choice[0]] == 0 and bot.time < limit:
			await physics_frame
		check("caught one and chose: " + choice[0], fishing.tally[choice[0]] == 1, bot.time)
	check("every stage was visited", bot.states_seen.size() == 6, bot.states_seen.size())
	check("the top button did not switch paddles", not boat.alternating, 0.0)
	check("the lake stays stocked", current_scene.get_node("FishSchool").all.size() >= 15, current_scene.get_node("FishSchool").all.size())
	controls.autopilot = Callable()
	controls.face_down.fill(false)


func check_keyboard() -> void:
	await open()
	var fishing := current_scene.get_node("Boat/Fishing")
	var boat := current_scene.get_node("Boat")
	boat.get_node("ControllerInput").devices = NoControllers.new()
	await tap(KEY_K)
	check("K takes out the rod", fishing.state == fishing.State.READY, fishing.state)
	press(KEY_SPACE, true)
	press(KEY_S, true)
	await wait(30)
	press(KEY_O, true)
	await wait(8)
	press(KEY_SPACE, false)
	press(KEY_S, false)
	await wait(8)
	press(KEY_O, false)
	await wait(120)
	check("a keyboard cast goes far", fishing.last_cast > 15.0, fishing.last_cast)
	check("casting keys never row the boat", absf(boat.forward_speed()) < 0.05, boat.forward_speed())
	await tap(KEY_L)
	await tap(KEY_L)
	check("L pulls the lure in, then puts the rod away", fishing.state == fishing.State.AWAY, fishing.state)

	await tap(KEY_K)
	press(KEY_UP, true)
	await wait(240)
	check("up creeps forward very slowly", boat.forward_speed() > 0.35 and boat.forward_speed() < 0.55, boat.forward_speed())
	var heading: float = boat.heading
	press(KEY_LEFT, true)
	await wait(90)
	check("left steers left", boat.heading > heading + 0.2, boat.heading - heading)
	press(KEY_LEFT, false)
	press(KEY_UP, false)
	await wait(60 * 25)
	check("letting go drifts to a stop", absf(boat.forward_speed()) < 0.08, boat.forward_speed())


func check_two_players() -> void:
	var first := current_scene.get_node("Boat/Fishing")
	var second := current_scene.get_node("Boat2/Fishing")
	var bot := Bot.new()
	bot.fishing = second
	current_scene.get_node("Boat2/ControllerInput").autopilot = bot.drive
	var limit := 400.0
	while second.tally.cat == 0 and bot.time < limit:
		await physics_frame
	check("player 2 can catch a fish", second.tally.cat == 1, bot.time)
	check("without touching player 1's rod", first.state == first.State.AWAY and first.tally.cat == 0, first.state)
	check("each player has a display", current_scene.find_children("FishingDisplay", "", true, false).size() == 2, 0.0)


func tap(key: Key) -> void:
	press(key, true)
	await wait(4)
	press(key, false)
	await wait(4)


func wait(steps: int) -> void:
	for i in steps:
		await physics_frame


func press(key: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func check(what: String, passed: bool, value: float) -> void:
	print("%s  %s (%.3f)" % ["ok  " if passed else "FAIL", what, value])
	checked += 1
	if not passed:
		failures += 1
