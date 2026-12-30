extends SceneTree
## Looks at the lake and the race from fixed places, saves a picture of each, and measures how fast they draw.
## Run: godot --path game --script res://tests/measure_visuals.gd -- /folder/for/images
## Add "costs" at the end to also time the first lake view with each effect switched off.
## Add "split" at the end to also measure every view with two players sharing the screen.

const Players := preload("res://world/one_or_two_players.gd")

const SETTLE := 0.4  ## Seconds to wait after moving the camera.
const MEASURE := 1.0

## Each view is a name, where the camera is, and what it looks at.
const LAKE_VIEWS := [
	["lake_ahead", Vector3(0, 1.2, 90), Vector3(0, 0.6, 40)],
	["lake_boat", Vector3(2.6, 1.9, 93.5), Vector3(0, 0.2, 89.5)],
	["lake_shore", Vector3(-10, 1.6, 98), Vector3(-30, 2.5, 118)],
	["lake_island", Vector3(20, 1.2, 8), Vector3(38, 2.5, -14)],
	["lake_sun", Vector3(0, 1.2, 60), Vector3(45, 25, 0)],
]
const RACE_VIEWS := [
	["race_start", Vector3(6, 2.2, 58), Vector3(9, 1.5, 40)],
	["race_rocks", Vector3(66, 2.0, -35), Vector3(55, 0.3, -46)],
	["race_log", Vector3(31, 1.8, 24), Vector3(40, 0.2, 17)],
]

var _folder := "user://"


func _initialize() -> void:
	var extra := OS.get_cmdline_user_args()
	if not extra.is_empty():
		_folder = extra[0]
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0  # The game is capped at 60, which would hide the real speed.
	_run.call_deferred("costs" in extra, "split" in extra)


func _run(with_costs: bool, with_split: bool) -> void:
	for place: Array in [["res://world/paddling_lake.tscn", LAKE_VIEWS], ["res://race/buoy_race.tscn", RACE_VIEWS]]:
		var began := Time.get_ticks_usec()
		var scene: Node3D = load(place[0]).instantiate()
		root.add_child(scene)
		await process_frame
		await process_frame
		print("%-12s ready in %.0f ms" % [scene.name, (Time.get_ticks_usec() - began) / 1000.0])
		scene.get_node("Interface").visible = false
		if scene.has_node("Race/RaceDisplay"):
			scene.get_node("Race/RaceDisplay").visible = false
		var camera := Camera3D.new()
		camera.fov = 70.0
		camera.far = 500.0
		camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		scene.add_child(camera)
		camera.make_current()
		for view: Array in place[1]:
			camera.look_at_from_position(view[1], view[2])
			await _measure(view[0])
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(_folder.path_join(view[0] + ".png"))
		_print_memory()
		if with_costs and place[1] == LAKE_VIEWS:
			camera.look_at_from_position(LAKE_VIEWS[0][1], LAKE_VIEWS[0][2])
			await _measure_costs(scene)
		scene.queue_free()
		await process_frame
		if with_split:
			await _measure_split(place[0], place[1])
	quit()


## Both halves look from the same fixed place, so the numbers compare with one player's.
func _measure_split(path: String, views: Array) -> void:
	Players.two_players = true
	var scene: Node3D = load(path).instantiate()
	root.add_child(scene)
	await process_frame
	await process_frame
	var screen := scene.get_node("SplitScreen")
	screen.set_process(false)  # Otherwise the cameras go back to following the boats.
	for view: SubViewport in screen.find_children("View?", "SubViewport", false, false):
		for display in view.get_children():
			if display is CanvasLayer:
				display.visible = false
	var cameras := screen.find_children("*", "Camera3D", true, false)
	for spot: Array in views:
		for camera: Camera3D in cameras:
			camera.fov = 70.0
			camera.far = 500.0
			camera.look_at_from_position(spot[1], spot[2])
		var label: String = "split_" + spot[0]
		await _measure(label)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(_folder.path_join(label + ".png"))
	_print_memory()
	scene.queue_free()
	await process_frame
	Players.two_players = false


func _print_memory() -> void:
	const MEGABYTE := 1048576.0
	print("memory: %.1f MB of textures, %.1f MB of buffers" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / MEGABYTE,
		Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / MEGABYTE])


func _measure(label: String) -> void:
	await create_timer(SETTLE).timeout
	var frames := 0
	var began := Time.get_ticks_usec()
	while Time.get_ticks_usec() - began < MEASURE * 1000000:
		await process_frame
		frames += 1
	var each := (Time.get_ticks_usec() - began) / 1000.0 / frames
	print("%-22s %6.2f ms a frame (%4.0f fps), %4d draws, %7d triangles" % [label, each, 1000.0 / each,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])


func _measure_costs(scene: Node) -> void:
	var air: Environment = scene.get_node("Environment").environment
	await _measure("everything on")
	air.glow_enabled = false
	await _measure("without bloom")
	air.glow_enabled = true
	scene.get_node("Sun").shadow_enabled = false
	await _measure("without shadows")
	air.glow_enabled = false
	await _measure("without either")
