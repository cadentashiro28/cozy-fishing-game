extends Node3D
## Foam thrown up on both sides of the bow by a perfect boost. The paddles' splash, but bigger.

var _sprays: Array[CPUParticles3D] = []


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var spray: CPUParticles3D = get_parent().get_node("LeftPaddle").make_splash()
		spray.position.x = side * 0.3
		spray.direction = Vector3(side * 0.7, 1.0, -0.3)
		spray.spread = 28.0
		spray.amount = 36
		spray.lifetime = 0.75
		spray.explosiveness = 0.75
		spray.initial_velocity_min = 2.0
		spray.initial_velocity_max = 4.0
		spray.scale_amount_min = 0.8
		spray.scale_amount_max = 1.8
		spray.local_coords = true  # Travels with the boat, which would otherwise outrun it.
		add_child(spray)
		_sprays.append(spray)


func _physics_process(_delta: float) -> void:
	var boat := get_parent()
	if boat.left.is_perfect_boost or boat.right.is_perfect_boost:
		for spray in _sprays:
			spray.restart()
