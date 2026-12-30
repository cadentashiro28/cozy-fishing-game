extends Node3D
## One splash, placed anywhere on the lake. The same droplets as the paddles.

var _splash: CPUParticles3D


func _ready() -> void:
	top_level = true
	_splash = get_node("../../LeftPaddle").make_splash()
	_splash.amount = 24
	add_child(_splash)


func burst(at: Vector3, size := 1.0) -> void:
	global_position = Vector3(at.x, 0.05, at.z)
	reset_physics_interpolation()
	_splash.initial_velocity_max = 1.4 + 1.8 * size
	_splash.scale_amount_max = 1.0 + size
	_splash.restart()
