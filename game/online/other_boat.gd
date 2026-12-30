extends Node3D
## Another racer's boat, drawn where it is now rather than where it was when the message left.
##
## Messages arrive a little late, so this rolls each one forward along the boat's speed and turn.
## Any small mistake that makes is faded away instead of snapping.

const Messages := preload("res://online/online_messages.gd")
const PaddleStroke := preload("res://boat/paddle_stroke_timing.gd")
const Waves := preload("res://world/water/water_waves.gd")
const Hull := preload("res://boat/hull_placeholder_shape.gd")
const Paddle := preload("res://boat/paddle_visuals_and_splash.gd")
const SweepPaddle := preload("res://boat/sweep_paddle_visuals.gd")

const LONGEST_GUESS := 0.4  ## Seconds. After this without news, the boat stops.
const FADE := 10.0  ## How quickly mistakes fade, per second.
const TOO_FAR := 5.0  ## Metres. A bigger mistake is a real jump, such as a new race.
const PAINTS: Array[Color] = [Color("e8604c"), Color("3f8fc4"), Color("f0b83c"), Color("5fa856"), Color("8a63c9"), Color("ec8fb0")]

# The paddles and the bumping rules read these, just like on the real boat.
var left := PaddleStroke.new(-1.0, null)
var right := PaddleStroke.new(1.0, null)
var alternating := false
var velocity := Vector3.ZERO
var heading := 0.0
var turn_speed := 0.0

var progress := 0.0

var _connection: Node
var _latest := {}
var _off_by := Vector3.ZERO
var _turned_off_by := 0.0
var _name := Label3D.new()


func _init(connection: Node, racer_name: String, paint: int) -> void:
	_connection = connection
	visible = false
	var hull := Hull.new()
	add_child(hull)
	hull.ready.connect(func() -> void: hull.material_override = painted(paint))
	for side: int in [-1, 1]:
		var paddle := Paddle.new()
		paddle.name = "LeftPaddle" if side < 0 else "RightPaddle"
		paddle.side = side
		paddle.position = Vector3(side * 0.62, 0.42, -0.65)
		add_child(paddle)
	var sweep := SweepPaddle.new()
	sweep.position = Vector3(0, 0.72, -0.65)
	add_child(sweep)
	_name.text = racer_name
	_name.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_name.modulate = PAINTS[paint % PAINTS.size()].lightened(0.6)
	_name.outline_modulate = Color(0.08, 0.2, 0.25)
	_name.font_size = 64
	_name.outline_size = 20
	_name.pixel_size = 0.007
	_name.position.y = 1.7
	add_child(_name)


static func painted(paint: int) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = PAINTS[paint % PAINTS.size()]
	look.roughness = 1.0
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	return look


func hear(move: Dictionary) -> void:
	if not _latest.is_empty() and move.time <= _latest.time:
		return  # Overtaken on the way by a newer one.
	var is_first := _latest.is_empty()
	var shown := position
	var shown_heading := heading
	_latest = move
	progress = move.progress
	alternating = move.alternating
	_guess()
	_off_by = shown - position
	_off_by.y = 0.0
	_turned_off_by = angle_difference(heading, shown_heading)
	if is_first or _off_by.length() > TOO_FAR:
		_off_by = Vector3.ZERO
		_turned_off_by = 0.0
		visible = true
		if is_inside_tree():
			_float()
			reset_physics_interpolation()
	_pose(left, move.left)
	_pose(right, move.right)


func _physics_process(delta: float) -> void:
	if _latest.is_empty() or not is_instance_valid(_connection):
		return
	_guess()
	_off_by *= exp(-FADE * delta)
	_turned_off_by *= exp(-FADE * delta)
	position += _off_by
	heading += _turned_off_by
	_float()
	# A splash is only for the step in which the blade went in.
	for stroke: RefCounted in [left, right]:
		stroke.entered_water = stroke.has_meta("dipped")
		if stroke.entered_water:
			stroke.remove_meta("dipped")


func _guess() -> void:
	var age := clampf((_connection.server_now() - _latest.time) / 1000.0, 0.0, LONGEST_GUESS)
	velocity = _latest.velocity
	turn_speed = _latest.turn_speed
	heading = _latest.heading + turn_speed * age
	position = _latest.position + velocity * age


func _float() -> void:
	position.y = Waves.height_at(position.x, position.z, Waves.time())
	rotation.y = heading


func _pose(stroke: PaddleStroke, packed: int) -> void:
	var was := stroke.phase if stroke.is_paddling else -PI
	stroke.is_paddling = packed != Messages.PADDLE_RESTING
	if not stroke.is_paddling:
		return
	stroke.phase = Messages.paddle_angle(packed)
	if sin(was) <= 0.0 and sin(stroke.phase) > 0.0:
		stroke.set_meta("dipped", true)
