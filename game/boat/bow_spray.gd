extends Node3D
## Foam thrown up on both sides of the bow by a perfect boost. The paddles' splash, but bigger.

const Splash := preload("res://effects/splash.gd")

var _sprays: Array[Splash] = []


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var spray := Splash.new()
		spray.position.x = side * 0.3
		spray.amount = 90
		spray.explosiveness = 0.75
		spray.aim(Vector3(side * 0.7, 1.0, -0.3), 28.0)
		spray.set_speed(2.0, 4.0)
		spray.set_size(0.8, 1.5)
		spray.set_mist(0.4)
		spray.local_coords = true  # Travels with the boat, which would otherwise outrun it.
		add_child(spray)
		_sprays.append(spray)
	_sprays[0].warm_up()


func _physics_process(_delta: float) -> void:
	var boat := get_parent()
	if boat.left.is_perfect_boost or boat.right.is_perfect_boost:
		for spray in _sprays:
			spray.restart()
