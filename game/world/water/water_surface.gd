extends MeshInstance3D
## Keeps the visible waves in step with the ones the boat floats on.

const Waves := preload("res://world/water/water_waves.gd")


func _process(_delta: float) -> void:
	(material_override as ShaderMaterial).set_shader_parameter("wave_time", Waves.time())
