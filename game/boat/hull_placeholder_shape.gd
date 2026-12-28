extends MeshInstance3D
## Placeholder boat built from flat panels. Replace with a real model later.

const HALF_WIDTHS := [0.0, 0.45, 0.62, 0.62, 0.5]
const Z_STEPS := [-2.0, -1.3, -0.4, 0.8, 1.6]

const HULL_BOTTOM := -0.1
const FLOOR := 0.16  ## Above the highest wave, so water never shows inside.


func _ready() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for i in Z_STEPS.size() - 1:
		for side in [-1.0, 1.0]:
			var top_a := Vector3(side * HALF_WIDTHS[i], 0.34 + (0.14 if i == 0 else 0.0), Z_STEPS[i])
			var top_b := Vector3(side * HALF_WIDTHS[i + 1], 0.34, Z_STEPS[i + 1])
			var low_a := Vector3(side * HALF_WIDTHS[i] * 0.65, HULL_BOTTOM, Z_STEPS[i])
			var low_b := Vector3(side * HALF_WIDTHS[i + 1] * 0.65, HULL_BOTTOM, Z_STEPS[i + 1])
			var mid_a := Vector3(0, FLOOR, Z_STEPS[i])
			var mid_b := Vector3(0, FLOOR, Z_STEPS[i + 1])
			_quad(tool, top_a, top_b, low_b, low_a, Color("b5814e"))
			var floor_a := Vector3(side * HALF_WIDTHS[i] * 0.857, FLOOR, Z_STEPS[i])
			var floor_b := Vector3(side * HALF_WIDTHS[i + 1] * 0.857, FLOOR, Z_STEPS[i + 1])
			_quad(tool, floor_a, floor_b, mid_b, mid_a, Color("8a5c36"))
			var rim := Vector3(side * 0.07, 0, 0)
			_quad(tool, top_a, top_b, top_b + rim, top_a + rim, Color("e3c08a"))
	var stern := HALF_WIDTHS.size() - 1
	var w: float = HALF_WIDTHS[stern]
	var z: float = Z_STEPS[stern]
	_quad(tool, Vector3(-w, 0.34, z), Vector3(w, 0.34, z), Vector3(w * 0.65, HULL_BOTTOM, z), Vector3(-w * 0.65, HULL_BOTTOM, z), Color("b5814e"))
	for seat_z in [-1.0, 0.55]:
		_quad(tool, Vector3(-0.5, 0.25, seat_z - 0.13), Vector3(0.5, 0.25, seat_z - 0.13), Vector3(0.5, 0.25, seat_z + 0.13), Vector3(-0.5, 0.25, seat_z + 0.13), Color("cf9d63"))
	tool.generate_normals()
	mesh = tool.commit()
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = look


func _quad(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, color: Color) -> void:
	for point in [a, b, c, a, c, d]:
		tool.set_color(color)
		tool.add_vertex(point)
