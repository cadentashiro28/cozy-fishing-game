extends SceneTree
## Run: godot --headless --path game --script res://tests/test_bait_and_buttons.gd

const Rigging := preload("res://fishing/bait_rigging.gd")
const ButtonSwap := preload("res://player/face_button_swap.gd")
const CHECKS := 28  ## An error stops a function early, so make sure nothing was skipped.
const DELTA := 1.0 / 60.0

var failures := 0
var checked := 0


class KeyboardOnly extends RefCounted:
	func update(_connected: Array[int]) -> void:
		pass

	func pad(_player: int) -> int:
		return -1

	func has_keyboard(_player: int) -> bool:
		return true


func _initialize() -> void:
	check_buttons()
	check_grading()
	check_guide()
	await check_scene()
	check("no check was skipped", checked == CHECKS, checked)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func check_buttons() -> void:
	check("normally each button is itself", range(4).map(func(i: int) -> int: return ButtonSwap.engine_button(i, false)) == [0, 1, 2, 3], 0)
	check("swapping trades A with B and X with Y", range(4).map(func(i: int) -> int: return ButtonSwap.engine_button(i, true)) == [1, 0, 3, 2], 0)
	ButtonSwap.file = OS.get_cache_dir().path_join("button_swap_test_%d.cfg" % OS.get_process_id())
	ButtonSwap.forget_loaded()
	check("nothing is swapped at first", not ButtonSwap.is_swapped("one"), 0)
	ButtonSwap.toggle("one")
	ButtonSwap.forget_loaded()
	check("a swap is remembered after a restart", ButtonSwap.is_swapped("one"), 0)
	check("other controllers are left alone", not ButtonSwap.is_swapped("two"), 0)
	check("pressing it again swaps back", not ButtonSwap.toggle("one"), 0)
	DirAccess.remove_absolute(ButtonSwap.file)


func check_grading() -> void:
	seed(3)
	for lure in 3:
		var path := Rigging.path_of(lure)
		check("path %d can be reached by a stick" % lure, Array(path).all(func(at: Vector2) -> bool: return at.length() <= 0.95), 0)
		check("tracing path %d exactly is perfect" % lure, Rigging.grade(path, path) > 0.99, Rigging.grade(path, path))
		var careful := Rigging.grade(shaky(path, 0.09), path)
		check("a slightly shaky hand still does well on path %d" % lure, careful > 0.6, careful)
		var backward := path.duplicate()
		backward.reverse()
		var worst := Rigging.grade(backward, path) if lure != 1 else 0.0  # An eight is nearly the same both ways.
		for other in 3:
			if other != lure:
				worst = maxf(worst, Rigging.grade(Rigging.path_of(other), path))
		worst = maxf(worst, Rigging.grade(PackedVector2Array([Vector2(-0.9, 0), Vector2(0.9, 0)]), path))
		var circle := PackedVector2Array()
		for i in 40:
			circle.append(Vector2.from_angle(i / 39.0 * TAU) * 0.9)
		worst = maxf(worst, Rigging.grade(circle, path))
		check("the wrong shape is poor work on path %d" % lure, worst < 0.35, worst)


## A slow wander off the path, like a real thumb.
func shaky(path: PackedVector2Array, amount: float) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i in path.size():
		line.append(path[i] + Vector2(sin(i * 0.21), cos(i * 0.17)) * amount)
	return line


func check_guide() -> void:
	var guided := trace(true)
	check("perfect work with the guide is worth 50%", is_equal_approx(guided, 0.5) or absf(guided - 0.5) < 0.02, guided)
	var blind := trace(false)
	check("perfect work from memory is worth 100%", blind > 0.97, blind)
	var rigging := Rigging.new()
	rigging.step(Vector2.ZERO, 0.0)
	rigging.step(Vector2.ZERO, 1.0)
	check("a tap of the trigger is not a trail", not rigging.step(Vector2.ZERO, 0.0) and not rigging.is_graded, 0)


func trace(guide: bool) -> float:
	var rigging := Rigging.new()
	rigging.choose(0)
	rigging.guide_on = guide
	var path := Rigging.path_of(0)
	rigging.step(path[0], 0.0)
	for at in path:
		rigging.step(at, 1.0)
	rigging.step(path[-1], 0.0)
	return rigging.execution()


## Uses the real keys, all the way to bait on the hook.
func check_scene() -> void:
	load("res://world/one_or_two_players.gd").two_players = false
	Engine.time_scale = 6
	Engine.physics_ticks_per_second = 360
	Engine.max_physics_steps_per_frame = 24
	change_scene_to_file("res://fishing/fishing_lake.tscn")
	await scene_changed
	await wait(5)
	var fishing := current_scene.get_node("Boat/Fishing")
	await check_hotkey()
	# A real controller's stick would fight with the keys below.
	current_scene.get_node("Boat/ControllerInput").devices = KeyboardOnly.new()
	await tap(KEY_K)
	await tap(KEY_J)
	check("the left button opens the bait bench", fishing.state == fishing.State.RIGGING, fishing.state)
	await tap(KEY_E)
	await tap(KEY_E)
	check("bumpers change the lure", fishing.lure == 2, fishing.lure)
	await tap(KEY_I)
	check("the top button hides the guide", not fishing.rigging.can_see_path(), 0)
	await follow(fishing, Rigging.path_of(2))
	await tap(KEY_K)
	check("keys alone can make boosted bait", fishing.is_boosted() and fishing.state == fishing.State.READY, fishing.bait)

	var school := current_scene.get_node("FishSchool")
	var biggest: RefCounted = school.biggest_free(Vector3(0, 0, 90), 99.0)
	check("boosted bait tempts the biggest fish", school.all.all(func(fish: RefCounted) -> bool: return fish.weight <= biggest.weight), biggest.weight)
	fishing.fish = biggest
	fishing._hook_fish(1.0)
	check("one fish uses up the bait", fishing.bait == 0.0, fishing.bait)


## With a real controller plugged in, F4 has to change what its buttons do.
func check_hotkey() -> void:
	ButtonSwap.forget_loaded()  # Still the test's own file, not the player's.
	var controls := current_scene.get_node("Boat/ControllerInput")
	var pad: int = controls.pad()
	press(KEY_F4, true)
	for i in 3:
		await process_frame
	press(KEY_F4, false)
	await process_frame
	if pad < 0:
		check("F4 without a controller does nothing (none connected)", not FileAccess.file_exists(ButtonSwap.file), 0)
		return
	var event := InputEventJoypadButton.new()
	event.device = pad
	event.button_index = JOY_BUTTON_X
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	await wait(2)
	check("F4 swaps X and Y on the connected controller", controls.face_down[3] and not controls.face_down[2], 0)
	event = event.duplicate()
	event.pressed = false
	Input.parse_input_event(event)
	Input.flush_buffered_events()
	DirAccess.remove_absolute(ButtonSwap.file)
	ButtonSwap.forget_loaded()
	await wait(2)


func follow(fishing: Node, path: PackedVector2Array) -> void:
	for i in range(0, path.size(), 2):
		for step in 90:
			var off: Vector2 = path[i] - fishing._hand
			if off.length() < 0.06:
				break
			press(KEY_A, off.x < -0.03)
			press(KEY_D, off.x > 0.03)
			press(KEY_W, off.y < -0.03)
			press(KEY_S, off.y > 0.03)
			await physics_frame
		if i == 0:
			press(KEY_SPACE, true)
	for key: Key in [KEY_A, KEY_D, KEY_W, KEY_S, KEY_SPACE]:
		press(key, false)
	await wait(4)


func tap(key: Key) -> void:
	press(key, true)
	await wait(4)
	press(key, false)
	await wait(4)


func wait(steps: int) -> void:
	for i in steps:
		await physics_frame


func press(key: Key, down: bool) -> void:
	if Input.is_physical_key_pressed(key) == down:
		return
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func check(what: String, passed: bool, value: float) -> void:
	checked += 1
	print("%s  %s (%.3f)" % ["ok  " if passed else "FAIL", what, value])
	if not passed:
		failures += 1
