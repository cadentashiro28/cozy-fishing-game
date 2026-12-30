extends MeshInstance3D
## A low-poly fish, one metre long and facing -Z. Scale it to size.

## Along the body: how far back, half the height, half the width.
const SECTIONS: Array[Vector3] = [Vector3(-0.5, 0.015, 0.015), Vector3(-0.38, 0.09, 0.06), Vector3(-0.15, 0.15, 0.085),
	Vector3(0.1, 0.12, 0.065), Vector3(0.3, 0.045, 0.025)]
const SIDES := 6


func paint(color: Color) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var belly := color.lightened(0.6)
	for i in SECTIONS.size() - 1:
		for side in SIDES:
			var a := _corner(SECTIONS[i], side)
			var b := _corner(SECTIONS[i], side + 1)
			var c := _corner(SECTIONS[i + 1], side + 1)
			var d := _corner(SECTIONS[i + 1], side)
			var shade := belly if a.y + b.y < -0.01 else color
			for point: Vector3 in [a, b, c, a, c, d]:
				tool.set_color(shade)
				tool.add_vertex(point)
	var fin := color.darkened(0.25)
	for corners: Array in [
		[Vector3(0, 0, 0.26), Vector3(0, 0.17, 0.5), Vector3(0, 0, 0.42)],
		[Vector3(0, 0, 0.26), Vector3(0, 0, 0.42), Vector3(0, -0.17, 0.5)],
		[Vector3(0, 0.13, -0.18), Vector3(0, 0.25, 0.04), Vector3(0, 0.12, 0.12)],
		[Vector3(0.06, -0.06, -0.2), Vector3(0.2, -0.12, -0.04), Vector3(0.07, -0.08, -0.08)],
		[Vector3(-0.06, -0.06, -0.2), Vector3(-0.2, -0.12, -0.04), Vector3(-0.07, -0.08, -0.08)],
	]:
		for point: Vector3 in corners:
			tool.set_color(fin)
			tool.add_vertex(point)
	for side: float in [-1.0, 1.0]:
		var eye := Vector3(side * 0.066, 0.035, -0.36)
		for point: Vector3 in [eye + Vector3(0, 0.022, 0), eye + Vector3(0, -0.012, 0.022), eye + Vector3(0, -0.012, -0.022)]:
			tool.set_color(Color("14242a"))
			tool.add_vertex(point)
	tool.generate_normals()
	mesh = tool.commit()
	var look := StandardMaterial3D.new()
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.roughness = 0.5
	material_override = look


func _corner(section: Vector3, side: int) -> Vector3:
	var angle := TAU * side / SIDES
	return Vector3(cos(angle) * section.z, sin(angle) * section.y, section.x)
