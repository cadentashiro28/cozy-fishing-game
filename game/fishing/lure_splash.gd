extends Node3D
## One splash, placed anywhere on the lake. The same droplets as the paddles.

const Splash := preload("res://effects/splash.gd")

var _splash := Splash.new()


func _ready() -> void:
	top_level = true
	_splash.amount = 60
	add_child(_splash)


func burst(at: Vector3, size := 1.0) -> void:
	global_position = Vector3(at.x, 0.05, at.z)
	reset_physics_interpolation()
	_splash.set_speed(0.9, 1.6 + 1.8 * size)
	_splash.set_size(0.6, 0.8 + 0.5 * size)
	_splash.restart()
