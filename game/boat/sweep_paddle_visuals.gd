extends Node3D
## The sweep style's single paddle with a blade on each end. Shown instead of the two oars.

const REACH := 1.75
const SWING := 0.6
const DIP := 0.45

var _splashes: Array[CPUParticles3D] = []
var _yaw := 0.0
var _roll := 0.0


func _ready() -> void:
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("a9713f")
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("d9583b")
	_add_box(Vector3(REACH * 2.0, 0.05, 0.05), 0.0, wood)
	for side: float in [-1.0, 1.0]:
		_add_box(Vector3(0.5, 0.2, 0.03), side * REACH, paint)
		_splashes.append(_add_splash(side * REACH))


func _physics_process(delta: float) -> void:
	var boat := get_parent()
	visible = boat.alternating
	boat.get_node("LeftPaddle").visible = not visible
	boat.get_node("RightPaddle").visible = not visible
	if not visible:
		return
	var yaw := 0.0
	var roll := 0.0
	var working := 0
	for stroke: RefCounted in [boat.left, boat.right]:
		if stroke.is_paddling:
			working += 1
			yaw += stroke.side * cos(stroke.phase) * SWING
			roll -= stroke.side * sin(stroke.phase) * DIP
	var ease := 1.0 - exp(-18.0 * delta)
	_yaw = lerpf(_yaw, yaw / maxi(working, 1), ease)
	_roll = lerpf(_roll, roll / maxi(working, 1), ease)
	rotation = Vector3(0, _yaw, _roll)
	if boat.left.entered_water:
		_splashes[0].restart()
	if boat.right.entered_water:
		_splashes[1].restart()


func _add_box(size: Vector3, x: float, look: Material) -> void:
	var box := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.material = look
	box.mesh = mesh
	box.position.x = x
	add_child(box)


func _add_splash(x: float) -> CPUParticles3D:
	# The same splash as the oars, so both styles feel like one game.
	var splash: CPUParticles3D = get_parent().get_node("LeftPaddle").make_splash()
	splash.position = Vector3(x, 0, 0)
	add_child(splash)
	return splash
