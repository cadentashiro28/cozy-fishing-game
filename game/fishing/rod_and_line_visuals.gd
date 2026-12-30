extends Node3D
## The rod, line, float, and leaping fish. The rod bends as the line tightens.

const Splash := preload("res://effects/splash.gd")
const FishBody := preload("res://fish/fish_body.gd")

const JOINTS := 9
const LENGTH := 2.3

var _rod := MeshInstance3D.new()
var _line := MeshInstance3D.new()
var _float := MeshInstance3D.new()
var _leaper := FishBody.new()
var _drips := Splash.new()  ## Water flying off a fish in the air.
var _painted_for: Variant = null
var _rod_mesh := ImmediateMesh.new()
var _line_mesh := ImmediateMesh.new()
var _lean := Vector2.ZERO
var _bend := 0.0
var _plain := _paint(Color("d9583b"))
var _golden := _paint(Color("ffd23d"))  ## Boosted bait.
var _line_paint := _paint(Color("fbf6ea"))

@onready var _fishing: Node3D = get_parent()
@onready var _boat: Node3D = _fishing.get_parent()


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	_rod.mesh = _rod_mesh
	_line.mesh = _line_mesh
	var ball := SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.18
	ball.radial_segments = 8
	ball.rings = 4
	_float.mesh = ball
	for part: Node3D in [_rod, _line, _float, _leaper]:
		add_child(part)
	_drips.one_shot = false
	_drips.explosiveness = 0.0
	_drips.amount = 50
	_drips.set_speed(0.3, 1.4)
	_drips.aim(Vector3.UP, 70.0)
	_drips.set_mist(0.15)
	_drips.set_size(0.8, 1.4)
	_drips.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_drips)


func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint


func _process(delta: float) -> void:
	_rod_mesh.clear_surfaces()
	_line_mesh.clear_surfaces()
	visible = _fishing.state != _fishing.State.AWAY
	if not visible:
		_drips.emitting = false
		return
	global_transform = Transform3D.IDENTITY
	var boat := _boat.get_global_transform_interpolated()
	var ease := 1.0 - exp(-14.0 * delta)
	var fight: RefCounted = _fishing.fight
	var is_fighting: bool = _fishing.state == _fishing.State.FIGHTING

	# Lean x is to the right, y is back over the shoulder.
	var lean: Vector2 = _fishing.rod
	if _fishing.state == _fishing.State.READY:
		lean = Vector2(lean.x * 0.3, -_fishing.cast.rod_pose())
	elif is_fighting and fight.move == fight.Move.WEEDS and _fishing.get_node("../ControllerInput").face_down[_fishing.TOP]:
		lean.y = 1.0
	elif _fishing.state == _fishing.State.SOARING:
		lean.y = 1.0
	elif _fishing.state == _fishing.State.CAUGHT:
		lean = Vector2(-0.35, -0.55)  # Held out in front, where it can be seen.
	_lean = _lean.lerp(lean, ease)
	var bend: float = maxf(fight.tension, _fishing.flight.load * 1.1) if is_fighting else 0.25 * _fishing.nibble + (0.6 if _fishing.bite_left > 0.0 else 0.05)
	_bend = lerpf(_bend, bend, ease)

	var facing: float = _boat.get_node("Head").rotation.y * 0.8
	var turn := Basis(Vector3.UP, facing)
	var grip := boat * (Vector3(0, _fishing.HANDS.y, 0.35) + turn * Vector3(_fishing.HANDS.x, 0, -0.5))
	var pitch := lerpf(0.55, 1.75, clampf(_lean.y * 0.5 + 0.5, 0.0, 1.0)) if _fishing.state == _fishing.State.READY else 0.75 + _lean.y * 0.5
	var aim := (boat.basis * turn * Basis(Vector3.UP, -_lean.x * 0.8) * Basis(Vector3.RIGHT, pitch) * Vector3.FORWARD).normalized()
	var end := _line_end()
	var points := PackedVector3Array([grip])
	for i in JOINTS:
		var along := float(i + 1) / JOINTS
		var toward := (end - points[-1]).normalized() if _fishing.is_line_out() else Vector3.DOWN
		points.append(points[-1] + aim.lerp(toward, minf(_bend * along * along * 0.95, 0.9)).normalized() * LENGTH / JOINTS)
	if _fishing.state == _fishing.State.CAUGHT:
		# Held up on the line to admire.
		var length := 0.4 + 0.2 * sqrt(_fishing.fish.weight)
		_show_fish(points[-1] + Vector3.DOWN * (0.15 + length * 0.5), length, Vector3(PI * 0.5, Time.get_ticks_msec() * 0.0012, 0))
	_drips.emitting = _leaper.visible and _fishing.state != _fishing.State.CAUGHT
	_drips.position = _leaper.position
	_draw_rod(points)
	_draw_line(points[-1], end if _fishing.is_line_out() else points[-1] + Vector3.DOWN * 0.5, is_fighting)


func _line_end() -> Vector3:
	var end: Vector3 = _fishing.lure_position
	var fight: RefCounted = _fishing.fight
	_float.material_override = _golden if _fishing.is_boosted() else _plain
	_float.visible = _fishing.state in [_fishing.State.FLYING, _fishing.State.WAITING, _fishing.State.READY]
	_leaper.visible = false
	if _fishing.state == _fishing.State.WAITING:
		end.y += 0.07 - 0.12 * _fishing.nibble + sin(Time.get_ticks_msec() * 0.003) * 0.02
		if _fishing.bite_left > 0.0:
			end.y -= 0.35
	elif _fishing.state == _fishing.State.FIGHTING and fight.move == fight.Move.LEAP:
		var up := clampf(fight.move_time / 1.4, 0.0, 1.0)
		end.y += sin(up * PI) * 1.5
		_show_fish(end, 1.0 + 0.45 * sqrt(fight.weight), Vector3(lerpf(1.1, -1.1, up), fight.bearing - fight.side * PI * 0.5, 0))
	elif _fishing.state == _fishing.State.SOARING:
		# Nearly side on, so the flips are easy to see. It goes end over end with the reel stick.
		_show_fish(end, 0.9 + 0.35 * sqrt(fight.weight), Vector3(0.4 + _fishing.flight.turns * TAU, fight.bearing + PI * 0.62, 0))
	return end


func _show_fish(at: Vector3, length: float, turned: Vector3) -> void:
	if _painted_for != _fishing.fish:
		_painted_for = _fishing.fish
		_leaper.paint(_fishing.fish.species.color)
	_leaper.visible = true
	_leaper.position = at
	_leaper.rotation = turned
	_leaper.scale = Vector3.ONE * length


func _draw_rod(points: PackedVector3Array) -> void:
	var camera := get_viewport().get_camera_3d()
	var eye: Vector3 = _boat.get_node("Head/Camera").global_position if camera == null else _boat.get_node("Head/Camera").get_global_transform_interpolated().origin
	_rod_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _paint(Color("6b4427")))
	for i in points.size():
		var along := points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]
		var across := along.cross(eye - points[i]).normalized() * lerpf(0.016, 0.005, float(i) / JOINTS)
		_rod_mesh.surface_add_vertex(points[i] - across)
		_rod_mesh.surface_add_vertex(points[i] + across)
	_rod_mesh.surface_end()


func _draw_line(tip: Vector3, end: Vector3, tight: bool) -> void:
	_float.position = end
	var sag := 0.0 if not _fishing.is_line_out() else (0.8 * clampf(0.4 - _bend, 0.0, 0.4) if tight else 0.6)
	_line_mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, _line_paint)
	for i in 17:
		var along := i / 16.0
		_line_mesh.surface_add_vertex(tip.lerp(end, along) + Vector3.DOWN * sag * 4.0 * along * (1.0 - along))
	_line_mesh.surface_end()
