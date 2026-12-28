extends Node3D
## One visible paddle. It copies its stick exactly, so the player can see their timing.

@export_enum("Left:-1", "Right:1") var side := -1

var _splash: CPUParticles3D
var _lift := 1.0
var _swing := 0.0


func _ready() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("a9713f")
	var blade_paint := StandardMaterial3D.new()
	blade_paint.albedo_color = Color("d9583b")
	_add_box(Vector3(1.9, 0.05, 0.05), Vector3(side * 0.5, 0, 0), wood)
	_add_box(Vector3(0.5, 0.03, 0.2), Vector3(side * 1.55, 0, 0), blade_paint)

	_splash = make_splash()
	_splash.position = Vector3(side * 1.55, 0, 0)
	add_child(_splash)


func make_splash() -> CPUParticles3D:
	var splash := CPUParticles3D.new()
	splash.emitting = false
	splash.one_shot = true
	splash.explosiveness = 0.9
	splash.amount = 14
	splash.lifetime = 0.6
	splash.direction = Vector3.UP
	splash.spread = 40.0
	splash.initial_velocity_min = 0.8
	splash.initial_velocity_max = 1.8
	var drop := BoxMesh.new()
	drop.size = Vector3.ONE * 0.04
	var drop_look := StandardMaterial3D.new()
	drop_look.albedo_color = Color("e8fbff")
	drop_look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop.material = drop_look
	splash.mesh = drop
	return splash


func _physics_process(delta: float) -> void:
	var boat := get_parent()
	var stroke: RefCounted = boat.left if side < 0 else boat.right
	var ease := 1.0 - exp(-18.0 * delta)
	var target_swing := cos(stroke.phase) * 0.6 if stroke.is_paddling else 0.0
	var target_lift := -sin(stroke.phase) * 0.22 - 0.12 if stroke.is_paddling else 0.12
	_swing = lerpf(_swing, target_swing, ease)
	_lift = lerpf(_lift, target_lift, ease)
	rotation = Vector3(0, side * _swing, side * _lift)
	if stroke.entered_water:
		_splash.restart()


func _add_box(size: Vector3, at: Vector3, look: Material) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = look
	box.mesh = mesh
	box.position = at
	add_child(box)
