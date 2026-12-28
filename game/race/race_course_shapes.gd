extends Node3D
## Placeholder buoys, ropes, obstacles, and start gate, built from race_course.gd.

const Course := preload("res://race/race_course.gd")
const CORAL := Color("e8604c")
const CREAM := Color("fbf6ea")
const DARK := Color("2f3e46")
const WOOD := Color("8a5c36")
const STONE := Color("8d949b")
const ROPE_HEIGHT := 0.5
const GATE_HEIGHT := 6.0

var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = 11
	var course: Course = get_parent().course
	_build_buoys(course)
	_build_ropes(course)
	for rock: Array in Course.ROCKS:
		_add(_rock(rock[2]), STONE, Transform3D(Basis(Vector3.UP, _random.randf() * TAU), course.point_at(rock[0] * course.length, rock[1])))
	for log: Array in Course.LOGS:
		_build_log(course.log_ends(log))
	_build_reeds(course)
	_build_gate(course)


func _build_buoys(course: Course) -> void:
	var ball := SphereMesh.new()
	ball.radius = 0.38
	ball.height = 0.76
	ball.radial_segments = 8
	ball.rings = 4
	var red: Array[Transform3D] = []
	var white: Array[Transform3D] = []
	for buoys: PackedVector3Array in [course.left_buoys, course.right_buoys]:
		for i in buoys.size():
			(red if i % 2 == 0 else white).append(Transform3D(Basis(), buoys[i] + Vector3(0, 0.2, 0)))
	_scatter(ball, CORAL, red)
	_scatter(ball, CREAM, white)


func _build_ropes(course: Course) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	const PIECES := 4
	for buoys: PackedVector3Array in [course.left_buoys, course.right_buoys]:
		for i in buoys.size():
			var a := buoys[i]
			var b := buoys[(i + 1) % buoys.size()]
			var across := (b - a).cross(Vector3.UP).normalized() * 0.05
			for piece in PIECES:
				var from := _rope_point(a, b, float(piece) / PIECES)
				var to := _rope_point(a, b, float(piece + 1) / PIECES)
				var rim := [-across, across, Vector3(0, 0.09, 0)]
				for edge in 3:
					var one: Vector3 = rim[edge]
					var two: Vector3 = rim[(edge + 1) % 3]
					for point: Vector3 in [from + one, to + one, to + two, from + one, to + two, from + two]:
						tool.add_vertex(point)
	tool.generate_normals()
	var rope := _add(tool.commit(), Color("f0d9a0"), Transform3D())
	(rope.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED


## Ropes sag between buoys but stay above the highest wave.
func _rope_point(a: Vector3, b: Vector3, along: float) -> Vector3:
	return a.lerp(b, along) + Vector3(0, ROPE_HEIGHT - sin(along * PI) * 0.25, 0)


## A lumpy boulder that is about as wide as its collision circle at the waterline.
func _rock(radius: float) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 7
	ball.rings = 3
	var source := ball.get_mesh_arrays()
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var lumps := {}  # The same corner must move the same way in every triangle.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for index: int in source[Mesh.ARRAY_INDEX]:
		var key := points[index].snappedf(0.01)
		if not lumps.has(key):
			lumps[key] = _random.randf_range(0.85, 1.1)
		tool.add_vertex(points[index] * lumps[key])
	tool.generate_normals()
	return tool.commit()


func _build_log(ends: PackedVector3Array) -> void:
	var trunk := CylinderMesh.new()
	trunk.top_radius = Course.LOG_RADIUS * 0.85
	trunk.bottom_radius = Course.LOG_RADIUS
	trunk.height = ends[0].distance_to(ends[1])
	trunk.radial_segments = 7
	trunk.rings = 0
	var along := (ends[1] - ends[0]).normalized()
	var lying := Basis(along.cross(Vector3.UP), along, Vector3.UP)
	_add(trunk, WOOD, Transform3D(lying.orthonormalized(), (ends[0] + ends[1]) * 0.5 + Vector3(0, 0.15, 0)))


func _build_reeds(course: Course) -> void:
	var blade := CylinderMesh.new()
	blade.top_radius = 0.0
	blade.bottom_radius = 0.05
	blade.height = 1.0
	blade.radial_segments = 3
	blade.rings = 0
	var spots: Array[Transform3D] = []
	for patch: Array in Course.REEDS:
		var middle := course.point_at(patch[0] * course.length, patch[1])
		for i in 70:
			var out := Vector3(sqrt(_random.randf()) * patch[2], 0, 0).rotated(Vector3.UP, _random.randf() * TAU)
			var tilt := Basis(Vector3.RIGHT, _random.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, _random.randf_range(-0.2, 0.2))
			spots.append(Transform3D(tilt.scaled(Vector3(1, _random.randf_range(0.8, 1.4), 1)), middle + out + Vector3(0, 0.3, 0)))
	_scatter(blade, Color("6f9f4f"), spots)


## Two posts and a banner across the track that the boat paddles under.
func _build_gate(course: Course) -> void:
	var gate := Node3D.new()
	gate.transform = Transform3D(Basis.looking_at(course.direction_at(0.0)), course.point_at(0.0))
	add_child(gate)
	var half := Course.HALF_WIDTH + 0.4
	for side: float in [-1.0, 1.0]:
		_box(gate, Vector3(0.35, GATE_HEIGHT + 1.6, 0.35), Vector3(side * half, GATE_HEIGHT * 0.5 - 0.4, 0), CREAM)
		_box(gate, Vector3(1.4, 0.5, 1.4), Vector3(side * half, 0.1, 0), WOOD)
		_box(gate, Vector3(1.3, 0.7, 0.05), Vector3(side * (half + 0.75), GATE_HEIGHT + 0.0, 0), CORAL)
	_box(gate, Vector3(half * 2.0, 1.5, 0.15), Vector3(0, GATE_HEIGHT - 0.9, 0), CORAL)

	# Checkered strips above and below the words.
	const SQUARES := 28
	var size := half * 2.0 / SQUARES
	var light: Array[Transform3D] = []
	var dark: Array[Transform3D] = []
	for column in SQUARES:
		for row in 4:
			var y := GATE_HEIGHT - 0.9 + (0.75 + size * (0.5 + row % 2)) * (1.0 if row < 2 else -1.0)
			var at := Transform3D(Basis(), Vector3(-half + size * (column + 0.5), y, 0))
			(light if (column + row) % 2 == 0 else dark).append(gate.transform * at)
	var square := BoxMesh.new()
	square.size = Vector3(size, size, 0.16)
	_scatter(square, CREAM, light)
	_scatter(square, DARK, dark)

	for facing: float in [0.0, PI]:
		var words := Label3D.new()
		words.text = "START" if facing == 0.0 else "FINISH"
		words.font_size = 160
		words.outline_size = 0
		words.pixel_size = 0.0085
		words.modulate = CREAM
		words.double_sided = false
		words.position = Vector3(0, GATE_HEIGHT - 0.9, 0.1 if facing == 0.0 else -0.1)
		words.rotation.y = facing
		gate.add_child(words)


func _box(parent: Node3D, size: Vector3, at: Vector3, color: Color) -> void:
	var box := BoxMesh.new()
	box.size = size
	var node := MeshInstance3D.new()
	node.mesh = box
	node.material_override = _paint(color)
	node.position = at
	parent.add_child(node)


func _add(mesh: Mesh, color: Color, at: Transform3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _paint(color)
	node.transform = at
	add_child(node)
	return node


func _scatter(mesh: Mesh, color: Color, spots: Array[Transform3D]) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _paint(color)
	add_child(node)


func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	return paint
