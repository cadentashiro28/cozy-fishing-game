extends SceneTree
## Plays the real scene by itself, saves screenshots, and measures frame rate.
## Run: godot --path game --script res://tests/capture_screenshots.gd -- /folder/for/images

var _folder := "user://"
var _controls: Node
var _angle := -0.6
var _time := 0.0
var _shots := {1.0: "start", 4.5: "paddling", 6.0: "look_left", 7.8: "look_down", 9.5: "numbers"}
var _frames := 0
var _slowest := 0.0


func _initialize() -> void:
	var extra := OS.get_cmdline_user_args()
	if not extra.is_empty():
		_folder = extra[0]
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0  # The game is capped at 60, which would hide the real speed.
	var scene: Node = load("res://world/paddling_lake.tscn").instantiate()
	root.add_child(scene)
	_controls = scene.get_node("Boat/ControllerInput")
	_controls.autopilot = _drive


func _drive(controls: Node, delta: float) -> void:
	_angle = wrapf(_angle + 0.9 * TAU * delta, -PI, PI)
	controls.left_stick = Vector2(-sin(_angle), -cos(_angle))
	controls.right_stick = Vector2(sin(_angle), -cos(_angle))
	var squeeze := 1.0 if _time > 1.5 and _angle > 0.0 else 0.0
	controls.left_trigger = squeeze
	controls.right_trigger = squeeze
	controls.look_left = _time > 5.0 and _time < 7.9
	controls.look_right = _time > 6.5 and _time < 7.9


func _process(delta: float) -> bool:
	_time += delta
	if _time > 1.5:
		_frames += 1
		_slowest = maxf(_slowest, delta)
	if _time > 8.5:
		root.get_node("PaddlingLake/Interface")._numbers.visible = true
	for at: float in _shots.keys():
		if _time >= at:
			root.get_texture().get_image().save_png(_folder.path_join(_shots[at] + ".png"))
			_shots.erase(at)
			break
	if _time > 10.0:
		var boat: Node = root.get_node("PaddlingLake/Boat")
		print("Average FPS %.0f, slowest frame %.1f ms (includes saving images), boat speed %.2f, window %s" % [_frames / (_time - 1.5), _slowest * 1000.0, boat.forward_speed(), root.size])
		return true
	return false
