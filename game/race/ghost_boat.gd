extends Node3D
## A see-through boat that replays the best lap, paddles included. You can row straight through it.

const PaddleStroke := preload("res://boat/paddle_stroke_timing.gd")
const Waves := preload("res://world/water/water_waves.gd")
const Hull := preload("res://boat/hull_placeholder_shape.gd")
const Paddle := preload("res://boat/paddle_visuals_and_splash.gd")

## The paddles read these, just like on the real boat.
var left := PaddleStroke.new(-1.0, null)
var right := PaddleStroke.new(1.0, null)

@onready var _race: Node = get_parent()


func _ready() -> void:
	visible = false
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(0.42, 0.27, 0.75, 0.6)  # Violet, because nothing else on the lake is.
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.render_priority = 1  # Drawn after the water, which would otherwise cover it.
	# Fades out up close, so it never blocks the view.
	look.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	look.distance_fade_min_distance = 2.5
	look.distance_fade_max_distance = 7.0

	var hull := Hull.new()
	add_child(hull)
	hull.material_override = look
	for side: int in [-1, 1]:
		var paddle := Paddle.new()
		paddle.side = side
		paddle.position = Vector3(side * 0.62, 0.42, -0.65)
		add_child(paddle)
		for part in paddle.get_children():
			if part is MeshInstance3D:
				part.material_override = look


func _physics_process(_delta: float) -> void:
	var best: RefCounted = _race.best_run
	var was_visible := visible
	visible = best != null and _race.has_started and _race.lap_time <= best.lap_seconds
	if not visible:
		return
	var now: Dictionary = best.at(_race.lap_time)
	var jumped: bool = not was_visible or position.distance_to(now.position) > 3.0
	position = now.position
	position.y = Waves.height_at(position.x, position.z, Waves.time())
	rotation.y = now.heading
	_pose(left, now.left)
	_pose(right, now.right)
	if jumped:
		reset_physics_interpolation()


func _pose(stroke: PaddleStroke, angle: float) -> void:
	stroke.is_paddling = angle < 90.0
	if stroke.is_paddling:
		stroke.phase = angle
