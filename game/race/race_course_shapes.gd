extends Node3D
## Placeholder buoys, ropes, obstacles, and start gate, built from race_course.gd.
## Racers have to read these at full speed, so they are flat, bold colors with no texture.
## Rocks are dark with a white collar of foam, which marks exactly where a boat would hit.

const Course := preload("res://race/race_course.gd")
const Looks := preload("res://world/surface_looks.gd")
const Plants := preload("res://world/plants/simple_plant_shapes.gd")
const Shapes := preload("res://world/shape_builder.gd")
const Copies := preload("res://world/scattered_copies.gd")
const CORAL := Color("f2503b")
const CREAM := Color("fbf6ea")
const DARK := Color("2f3e46")
const WOOD := Color("a5622f")
const STONE := Color("5b5468")
const FOAM := Color("ffffff")
const CUT_WOOD := Color("ffd98f")
const ROPE_HEIGHT := 0.5
const GATE_HEIGHT := 6.0
const SIMPLE_BUOYS_BEYOND := 40.0  ## Metres.
const UPRIGHT := Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK)  ## Stands a turned shape on end.

var _random := RandomNumberGenerator.new()


func _ready() -> void:
	_random.seed = 11
	var course: Course = get_parent().course
	_build_buoys(course)
	_build_ropes(course)
	var stone := Looks.tinted(Looks.plain(Color.WHITE))
	for rock: Array in course.track.ROCKS:
		_add(_rock(rock[2]), stone, Transform3D(Basis(Vector3.UP, _random.randf() * TAU), course.point_at(rock[0] * course.length, rock[1])))
	for log: Array in course.track.LOGS:
		_build_log(course.log_ends(log))
	_build_reeds(course)
	if course.track.LOOPS:
		_build_gate(course, 0.0, "START", "FINISH")
	else:
		_build_gate(course, 0.0, "START", "START")
		_build_gate(course, course.length, "FINISH", "FINISH")


## A plump float with a neck on top for the rope.
func _build_buoys(course: Course) -> void:
	var shapes := Shapes.new()
	shapes.place = Transform3D(UPRIGHT)
	var wet := func(point: Vector3) -> Color: return Shapes.shaded(Color.WHITE, lerpf(0.55, 1.0, smoothstep(-0.22, 0.0, point.x)))
	shapes.add_round([Vector2(-0.36, 0.0), Vector2(-0.33, 0.17), Vector2(-0.2, 0.32), Vector2(0.0, 0.39), Vector2(0.16, 0.35),
		Vector2(0.27, 0.23), Vector2(0.31, 0.13)], 14, wet)
	shapes.add_round([Vector2(0.27, 0.12), Vector2(0.42, 0.1), Vector2(0.44, 0.14), Vector2(0.49, 0.14), Vector2(0.52, 0.1), Vector2(0.52, 0.0)], 10, Color(0.8, 0.8, 0.8))
	var look := Looks.tinted(Looks.plain(Color.WHITE))
	var buoy := shapes.finish(look)
	shapes.add_round([Vector2(-0.36, 0.0), Vector2(-0.2, 0.32), Vector2(0.08, 0.38), Vector2(0.3, 0.16), Vector2(0.52, 0.0)], 7, wet)
	var simple := shapes.finish(look)

	var spots: Array[Transform3D] = []
	var tints := PackedColorArray()
	for buoys in course.ropes:
		for i in buoys.size():
			spots.append(Transform3D(Basis(), buoys[i] + Vector3(0, 0.12, 0)))
			tints.append(CORAL if i % 2 == 0 else CREAM)
	Copies.add(self, buoy, look, spots, 40.0, simple, SIMPLE_BUOYS_BEYOND, tints)


func _build_ropes(course: Course) -> void:
	const PIECES := 6  # Between two buoys.
	const AROUND := 6
	const THICK := 0.045
	var shapes := Shapes.new()
	for buoys in course.ropes:
		var rows: Array[PackedVector3Array] = []
		for i in buoys.size() * PIECES + 1:
			var a := buoys[(i / PIECES) % buoys.size()]
			var b := buoys[(i / PIECES + 1) % buoys.size()]
			var middle := _rope_point(a, b, float(i % PIECES) / PIECES)
			var out := (b - a).cross(Vector3.UP).normalized()
			var row := PackedVector3Array()
			for step in AROUND + 1:
				var angle := TAU * (step % AROUND) / AROUND
				row.append(middle + (out * cos(angle) + Vector3.UP * sin(angle)) * THICK)
			rows.append(row)
		shapes.add_sheet(rows, Color("f0d9a0"))
	var look := Looks.tinted(Looks.plain(Color.WHITE))
	_add(shapes.finish(look), look, Transform3D())


## Ropes sag between buoys but stay above the highest wave.
func _rope_point(a: Vector3, b: Vector3, along: float) -> Vector3:
	return a.lerp(b, along) + Vector3(0, ROPE_HEIGHT - sin(along * PI) * 0.25, 0)


## A lumpy boulder that is about as wide as its collision circle at the waterline.
func _rock(radius: float) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radius = radius
	ball.height = radius * 2.0
	ball.radial_segments = 9
	ball.rings = 5
	var source := ball.get_mesh_arrays()
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	var corners: PackedInt32Array = source[Mesh.ARRAY_INDEX]
	var tall := _random.randf_range(0.9, 1.25)
	var lean := Vector3(_random.randf_range(-0.25, 0.25), 0, _random.randf_range(-0.25, 0.25))
	var lumps := {}  # The same corner must move the same way in every triangle.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for first in range(0, corners.size(), 3):
		var face := PackedVector3Array()
		for i in 3:
			var point := points[corners[first + i]]
			var key := point.snappedf(0.01)
			if not lumps.has(key):
				# Never wider than the foam, so the foam's edge is always where a boat hits.
				var moved := point * _random.randf_range(0.8, 0.97) * Vector3(1, tall, 1)
				lumps[key] = moved + lean * maxf(moved.y, 0.0)
			face.append(lumps[key])
		var normal := (face[2] - face[0]).cross(face[1] - face[0]).normalized()
		var color := STONE.lightened(0.25 if normal.y > 0.75 else _random.randf_range(0.0, 0.06))
		for point in face:
			tool.set_color(color)
			tool.set_normal(normal)
			tool.add_vertex(point)
	_add_foam(tool, radius)
	return tool.commit()


## A low white ring whose outer edge is the rock's collision circle. It stays above the highest wave.
func _add_foam(tool: SurfaceTool, radius: float) -> void:
	const SIDES := 14
	tool.set_color(FOAM)
	for side in SIDES:
		var a := Vector3.BACK.rotated(Vector3.UP, TAU * side / SIDES)
		var b := Vector3.BACK.rotated(Vector3.UP, TAU * (side + 1) / SIDES)
		var low := Vector3.DOWN * 0.15
		var high := Vector3.UP * 0.14
		var inner := radius * 0.78
		tool.set_normal((a + b).normalized())
		for point: Vector3 in [a * radius + low, a * radius + high, b * radius + high, a * radius + low, b * radius + high, b * radius + low]:
			tool.add_vertex(point)
		tool.set_normal(Vector3.UP)
		for point: Vector3 in [a * radius + high, a * inner + high, b * inner + high, a * radius + high, b * inner + high, b * radius + high]:
			tool.add_vertex(point)


## A fallen trunk with bright cut ends, and stubs where branches broke off.
func _build_log(ends: PackedVector3Array) -> void:
	const AROUND := 12
	var half := ends[0].distance_to(ends[1]) * 0.5
	var thick := Course.LOG_RADIUS
	var shapes := Shapes.new()
	var rows: Array[PackedVector3Array] = []
	for step in 8:
		var along := lerpf(-half, half, step / 7.0)
		var radius := thick * lerpf(1.0, 0.84, step / 7.0) * _random.randf_range(0.95, 1.05)
		var row := PackedVector3Array()
		for i in AROUND + 1:
			var angle := TAU * (i % AROUND) / AROUND
			row.append(Vector3(along, cos(angle) * radius, sin(angle) * radius))
		rows.append(row)
	shapes.add_sheet(rows, WOOD)
	for stub: Array in [[-0.45, 0.5], [0.3, -0.7]]:
		var lean: Vector3 = Vector3(0.35, cos(stub[1]), sin(stub[1])).normalized()
		shapes.place = Transform3D(Basis(Quaternion(Vector3.RIGHT, lean)), Vector3(stub[0] * half, 0, 0))
		shapes.add_round([Vector2(0.1, 0.1), Vector2(thick + 0.2, 0.065)], 7, WOOD)
	var trunk := shapes.finish(Looks.tinted(Looks.plain(Color.WHITE)))

	for stub: Array in [[-0.45, 0.5], [0.3, -0.7]]:
		var lean: Vector3 = Vector3(0.35, cos(stub[1]), sin(stub[1])).normalized()
		shapes.place = Transform3D(Basis(Quaternion(Vector3.RIGHT, lean)), Vector3(stub[0] * half, 0, 0))
		shapes.add_round([Vector2(thick + 0.2, 0.065), Vector2(thick + 0.2, 0.0)], 7, CUT_WOOD, Vector3.RIGHT)
	shapes.place = Transform3D.IDENTITY
	for end: float in [-1.0, 1.0]:
		# Growth rings, from the bark inward.
		var rim := rows[0 if end < 0.0 else -1][0].y
		var rings: Array[Vector2] = []
		for size: float in [1.0, 0.93, 0.72, 0.68, 0.46, 0.42, 0.2, 0.0]:
			rings.append(Vector2(end * half, rim * size))
		shapes.add_round(rings, AROUND, func(point: Vector3) -> Color:
			var out := Vector2(point.y, point.z).length() / rim
			var is_line: bool = [0.93, 0.68, 0.42].any(func(line: float) -> bool: return absf(out - line) < 0.02)
			return Shapes.shaded(CUT_WOOD, 0.4 if out > 0.97 else 0.78 if is_line else 1.0), Vector3(end, 0, 0))
	shapes.finish(Looks.tinted(Looks.plain(Color.WHITE)), trunk)

	var along := (ends[1] - ends[0]).normalized()
	_add(trunk, null, Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), (ends[0] + ends[1]) * 0.5 + Vector3(0, 0.15, 0)))


func _build_reeds(course: Course) -> void:
	var spots: Array[Transform3D] = []
	for patch: Array in course.track.REEDS:
		var middle := course.point_at(patch[0] * course.length, patch[1])
		for i in 70:
			var out := Vector3(sqrt(_random.randf()) * patch[2], 0, 0).rotated(Vector3.UP, _random.randf() * TAU)
			var tilt := Basis(Vector3.RIGHT, _random.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, _random.randf_range(-0.2, 0.2))
			spots.append(Transform3D(tilt.scaled(Vector3(1, _random.randf_range(0.8, 1.4), 1)), middle + out + Vector3(0, 0.3, 0)))
	Copies.add(self, Plants.reed(), null, spots)


## Two posts and a banner across the track that the boat paddles under.
func _build_gate(course: Course, at: float, front: String, back: String) -> void:
	var gate := Node3D.new()
	gate.transform = Transform3D(Basis.looking_at(course.direction_at(at)), course.point_at(at))
	add_child(gate)
	var half := course.half_width_at(at) + 0.4
	# One mesh for all the boxes, with a surface for the paint and one for the wood.
	var painted := Shapes.new()
	var wooden := Shapes.new()
	for side: float in [-1.0, 1.0]:
		_box(painted, Vector3(0.35, GATE_HEIGHT + 1.6, 0.35), Vector3(side * half, GATE_HEIGHT * 0.5 - 0.4, 0), CREAM)
		_box(wooden, Vector3(1.4, 0.5, 1.4), Vector3(side * half, 0.1, 0), WOOD)
		_box(painted, Vector3(1.3, 0.7, 0.05), Vector3(side * (half + 0.75), GATE_HEIGHT + 0.0, 0), CORAL)
	_box(painted, Vector3(half * 2.0, 1.5, 0.15), Vector3(0, GATE_HEIGHT - 0.9, 0), CORAL)
	var frame := MeshInstance3D.new()
	frame.mesh = painted.finish(Looks.tinted(Looks.plain(Color.WHITE)))
	wooden.finish(Looks.tinted(Looks.plain(Color.WHITE)), frame.mesh)
	gate.add_child(frame)

	# Checkered strips above and below the words.
	const SQUARES := 28
	var size := half * 2.0 / SQUARES
	var spots: Array[Transform3D] = []
	var tints := PackedColorArray()
	for column in SQUARES:
		for row in 4:
			var y := GATE_HEIGHT - 0.9 + (0.75 + size * (0.5 + row % 2)) * (1.0 if row < 2 else -1.0)
			spots.append(gate.transform * Transform3D(Basis(), Vector3(-half + size * (column + 0.5), y, 0)))
			tints.append(CREAM if (column + row) % 2 == 0 else DARK)
	var square := BoxMesh.new()
	square.size = Vector3(size, size, 0.16)
	Copies.add(self, square, Looks.tinted(Looks.plain(Color.WHITE)), spots, 60.0, null, 0.0, tints)

	for facing: float in [0.0, PI]:
		var words := Label3D.new()
		words.text = front if facing == 0.0 else back
		words.font_size = 160
		words.outline_size = 0
		words.pixel_size = 0.0085
		words.modulate = CREAM
		words.double_sided = false
		words.position = Vector3(0, GATE_HEIGHT - 0.9, 0.1 if facing == 0.0 else -0.1)
		words.rotation.y = facing
		gate.add_child(words)


func _box(shapes: Shapes, size: Vector3, at: Vector3, color: Color) -> void:
	shapes.add_box(size, at, color, 0.05)


func _add(mesh: Mesh, look: Material, at: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.transform = at
	add_child(node)
