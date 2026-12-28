extends Node3D
## First-person head. Bumpers turn it, and letting go drifts it back to the bow.
## The view widens with speed and pulses on well-timed boosts.

@export var max_turn_degrees := 125.0
@export var turn_time := 0.28
@export var return_time := 0.4
@export var look_down_degrees := 48.0
@export var resting_pitch_degrees := -9.0

var _yaw := 0.0
var _pitch := 0.0
var _speed_widening := 0.0
var _pulse := 0.0
var _shown_pulse := 0.0

@onready var _camera: Camera3D = $Camera
@onready var _resting_fov := _camera.fov


func _physics_process(delta: float) -> void:
	var controls: Node = get_parent().get_node("ControllerInput")
	var both: bool = controls.look_left and controls.look_right
	var target_yaw := 0.0
	var target_pitch := deg_to_rad(resting_pitch_degrees)
	if both:
		# Keep facing whichever side was already being looked at.
		target_yaw = signf(_yaw) * deg_to_rad(50.0) if absf(_yaw) > 0.1 else 0.0
		target_pitch = deg_to_rad(-look_down_degrees)
	elif controls.look_left:
		target_yaw = deg_to_rad(max_turn_degrees)
	elif controls.look_right:
		target_yaw = -deg_to_rad(max_turn_degrees)
	var time := turn_time if controls.look_left or controls.look_right else return_time
	var ease := 1.0 - exp(-delta / time)
	_yaw = lerpf(_yaw, target_yaw, ease)
	_pitch = lerpf(_pitch, target_pitch, ease)
	# Cancel most of the boat's rocking so the view stays comfortable.
	var boat: Node3D = get_parent()
	rotation = Vector3(_pitch - boat.rotation.x * 0.6, _yaw, -boat.rotation.z * 0.7)
	_widen_view(boat, delta)


func _widen_view(boat: Node3D, delta: float) -> void:
	var feel: Resource = boat.tuning
	var speed := clampf(boat.forward_speed() / feel.widest_view_speed, 0.0, 1.0)
	_speed_widening = lerpf(_speed_widening, speed * feel.speed_view_widening, 1.0 - exp(-3.0 * delta))
	_pulse *= exp(-delta / feel.boost_view_pulse_seconds)
	_pulse = maxf(_pulse, maxf(boat.left.boost_quality, boat.right.boost_quality) * feel.boost_view_pulse)
	_shown_pulse = lerpf(_shown_pulse, _pulse, 1.0 - exp(-15.0 * delta))  # Swells in instead of snapping.
	_camera.fov = _resting_fov + _speed_widening + _shown_pulse
