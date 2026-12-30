extends Node3D
## Moves the boat from paddle strokes. Forward is -Z.

const PaddleStroke := preload("res://boat/paddle_stroke_timing.gd")
const LakeGround := preload("res://world/lake_ground_shape.gd")
const Waves := preload("res://world/water/water_waves.gd")

const AVERAGE_SPEED_SECONDS := 4.0  ## Long enough to cover several strokes.
const FLOAT_DEPTH := 0.35
const HULL_PROBES: Array[Vector3] = [Vector3(0, 0, -1.6), Vector3(0, 0, 1.4)]

@export var tuning: Resource = preload("res://boat/paddling_tuning.tres")

var left: PaddleStroke
var right: PaddleStroke
## False is two sculling oars. True is one sweep paddle with a blade on each end, for alternating strokes.
var alternating := false
var velocity := Vector3.ZERO
var heading := 0.0
var turn_speed := 0.0
## Waiting for a start signal. The paddles move but the boat stays put.
var is_held := false
## Off in online races, where nobody can start over alone.
var can_restart := true

var _start_position := Vector3.ZERO
var _recent_speeds := PackedFloat32Array()
var _start_heading := 0.0


func _init() -> void:
	left = PaddleStroke.new(-1.0, tuning)
	right = PaddleStroke.new(1.0, tuning)


func _ready() -> void:
	left.tuning = tuning
	right.tuning = tuning
	heading = rotation.y
	_start_position = position
	_start_heading = heading


func _physics_process(delta: float) -> void:
	var controls: Node = $ControllerInput
	controls.alternating = alternating
	controls.read(delta)
	controls.describe_to(left, right)
	if controls.hands_busy:
		# A stick held straight out dips its oar without rowing.
		step(delta, Vector2.LEFT if controls.left_oar_dug else Vector2.ZERO, Vector2.RIGHT if controls.right_oar_dug else Vector2.ZERO, 0.0, 0.0)
	else:
		step(delta, controls.left_stick, controls.right_stick, controls.left_trigger, controls.right_trigger)
	if is_held:
		velocity = Vector3.ZERO
		turn_speed = 0.0
		position = _start_position
		heading = _start_heading
	_float_on_waves(delta)
	if controls.switch_paddle_pressed and not controls.hands_busy:
		alternating = not alternating
	if controls.reset_pressed and can_restart:
		return_to_start()


## Pure movement, so tests can run it without a scene.
func step(delta: float, left_stick: Vector2, right_stick: Vector2, left_trigger: float, right_trigger: float) -> void:
	var left_depth := left.depth() if alternating else 0.0
	var right_depth := right.depth() if alternating else 0.0
	left.step(delta, left_stick, left_trigger, right_depth)
	right.step(delta, right_stick, right_trigger, left_depth)

	# A stroke on the left pushes the bow right, and the other way around.
	turn_speed += (right.push - left.push) * tuning.turn_power * delta
	turn_speed *= exp(-tuning.turn_drag * delta)
	heading += turn_speed * delta

	var forward := Vector3(-sin(heading), 0.0, -cos(heading))
	var ahead := velocity.dot(forward)
	var sideways := velocity - forward * ahead
	ahead += (left.push + right.push) * delta + left.kick + right.kick
	ahead *= exp(-(tuning.glide_drag + tuning.speed_drag * absf(ahead)) * delta)
	sideways *= exp(-tuning.sideways_drag * delta)
	velocity = forward * ahead + sideways

	_nudge_off_shore(delta)
	position += velocity * delta

	_recent_speeds.append(absf(forward_speed()))
	while _recent_speeds.size() > roundi(AVERAGE_SPEED_SECONDS / delta):
		_recent_speeds.remove_at(0)


func forward_speed() -> float:
	return velocity.dot(Vector3(-sin(heading), 0.0, -cos(heading)))


## Smooths out the surge of each stroke. Right after a reset, it covers only the time since then.
func average_speed() -> float:
	var total := 0.0
	for speed in _recent_speeds:
		total += speed
	return total / maxi(_recent_speeds.size(), 1)


## Moves the boat to a new starting place, which the reset button then returns to.
func set_start(at: Vector3, facing: float) -> void:
	_start_position = at
	_start_heading = facing
	return_to_start()


func return_to_start() -> void:
	velocity = Vector3.ZERO
	_recent_speeds.clear()
	turn_speed = 0.0
	heading = _start_heading
	position = _start_position
	rotation = Vector3(0, heading, 0)
	if is_inside_tree():
		reset_physics_interpolation()


## Soft shores: the boat slows and drifts back out instead of crashing.
func _nudge_off_shore(delta: float) -> void:
	for probe in HULL_PROBES:
		var point := position + probe.rotated(Vector3.UP, heading)
		var too_shallow := LakeGround.height_at(point.x, point.z) + FLOAT_DEPTH
		if too_shallow <= 0.0:
			continue
		var out := LakeGround.toward_deep_water(point.x, point.z)
		var into_shore := minf(velocity.dot(out), 0.0)
		velocity -= out * into_shore * minf(12.0 * delta, 1.0)
		velocity += out * minf(too_shallow * 6.0, 4.0) * delta


func _float_on_waves(delta: float) -> void:
	var now := Waves.time()
	position.y = Waves.height_at(position.x, position.z, now)
	var bow := position + Vector3(0, 0, -1.5).rotated(Vector3.UP, heading)
	var starboard := position + Vector3(0.7, 0, 0).rotated(Vector3.UP, heading)
	var pitch := atan2(Waves.height_at(bow.x, bow.z, now) - position.y, 1.5)
	var roll := atan2(Waves.height_at(starboard.x, starboard.z, now) - position.y, 0.7)
	roll = roll * 0.4 + turn_speed * 0.05
	var ease := 1.0 - exp(-4.0 * delta)
	rotation = Vector3(lerpf(rotation.x, pitch * 0.6, ease), heading, lerpf(rotation.z, roll, ease))
