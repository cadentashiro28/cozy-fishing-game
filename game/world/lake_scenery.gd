extends Node3D
## Builds the placeholder land, trees, and lighthouse from lake_ground_shape.gd.

const Ground := preload("res://world/lake_ground_shape.gd")
const HALF_SIZE := 168
const CELL := 4
const GRASS := Color("7fb069")
const SAND := Color("f0d9a0")
const LAKE_BED := Color("5fa8a0")


func _ready() -> void:
	_build_land()
	_build_trees()
	_build_lighthouse()


func _build_land() -> void:
	# Neighbouring cells share corners, so work out each height only once.
	var side := 2 * HALF_SIZE / CELL + 1
	var points := PackedVector3Array()
	for x in range(-HALF_SIZE, HALF_SIZE + 1, CELL):
		for z in range(-HALF_SIZE, HALF_SIZE + 1, CELL):
			points.append(_ground_point(x, z))
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for x in side - 1:
		for z in side - 1:
			var corner := x * side + z
			var a := points[corner]
			var c := points[corner + side + 1]
			_triangle(tool, a, points[corner + side], c)
			_triangle(tool, a, c, points[corner + 1])
	tool.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = tool.commit()
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.roughness = 1.0
	land.material_override = look
	add_child(land)


func _ground_point(x: float, z: float) -> Vector3:
	return Vector3(x, Ground.height_at(x, z), z)


func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var height := (a.y + b.y + c.y) / 3.0
	var color := GRASS
	if height < 0.75:
		color = SAND
	if height < -1.2:
		color = LAKE_BED
	color = color.lightened(0.06 * fposmod(sin(a.x * 12.9 + a.z * 78.2) * 43758.5, 1.0))
	for point in [a, b, c]:
		tool.set_color(color)
		tool.add_vertex(point)


func _build_trees() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var spots: Array[Transform3D] = []
	for attempt in 6000:
		if spots.size() >= 420:
			break
		var x := random.randf_range(-160, 160)
		var z := random.randf_range(-160, 160)
		var height := Ground.height_at(x, z)
		if height < 1.1:
			continue
		var size := random.randf_range(0.8, 1.7)
		spots.append(Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * size), Vector3(x, height, z)))
	_scatter(_cone(0.22, 0.16, 1.4), Color("8a5c36"), Vector3(0, 0.6, 0), spots)
	_scatter(_cone(1.5, 0.0, 2.6), Color("4f8f5b"), Vector3(0, 2.3, 0), spots)
	_scatter(_cone(1.1, 0.0, 2.0), Color("63a868"), Vector3(0, 3.6, 0), spots)


func _cone(bottom: float, top: float, height: float) -> CylinderMesh:
	var cone := CylinderMesh.new()
	cone.bottom_radius = bottom
	cone.top_radius = top
	cone.height = height
	cone.radial_segments = 6
	cone.rings = 0
	return cone


func _scatter(mesh: Mesh, color: Color, offset: Vector3, spots: Array[Transform3D]) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = spots.size()
	for i in spots.size():
		many.set_instance_transform(i, spots[i].translated_local(offset))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _paint(color)
	add_child(node)


func _build_lighthouse() -> void:
	# On the far shore, as something to paddle toward.
	var z := -90.0
	while Ground.height_at(0, z) < 1.2:
		z -= 1.0
	var base := Vector3(0, Ground.height_at(0, z) - 0.5, z)
	var parts := [
		[_cone(2.6, 1.8, 11.0), 5.5, Color("fbf6ea")],
		[_cone(2.35, 2.15, 2.2), 4.4, Color("d9583b")],
		[_cone(2.3, 2.3, 0.4), 11.2, Color("5b4a42")],
		[_cone(1.3, 1.3, 1.8), 12.3, Color("ffe9a8")],
		[_cone(2.0, 0.0, 1.6), 14.0, Color("d9583b")],
	]
	for part in parts:
		var node := MeshInstance3D.new()
		var mesh: CylinderMesh = part[0]
		mesh.radial_segments = 10
		node.mesh = mesh
		node.material_override = _paint(part[2])
		node.position = base + Vector3(0, part[1], 0)
		add_child(node)


func _paint(color: Color) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 1.0
	return paint
