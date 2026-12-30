extends RefCounted
## Plain low-poly trees and reeds for the race, where scenery should stay out of the way.
## Flat colors, flat faces, and no pictures.

const Looks := preload("res://world/surface_looks.gd")
const TRUNK := Color("8a5f3d")
const LEAVES: Array[Color] = [Color("3f9a5f"), Color("4fae68"), Color("63bf74")]
const REED := Color("9ccb4f")

## Each kind of tree is its cones from the bottom up: how wide, lowest point, highest point.
const TREES := [
	[[1.6, 1.0, 3.0], [1.15, 2.4, 4.6]],
	[[1.1, 0.9, 2.8], [0.9, 2.2, 4.2], [0.6, 3.6, 5.6]],
	[[1.8, 1.1, 3.8]],
]


static func tree(kind: int) -> ArrayMesh:
	var tool := _begin()
	_add_cone(tool, 0.22, 0.18, -0.2, 1.4, 5, TRUNK)
	for i in TREES[kind].size():
		var cone: Array = TREES[kind][i]
		_add_cone(tool, cone[0], 0.0, cone[1], cone[2], 6, LEAVES[(i + kind) % LEAVES.size()])
	return _finish(tool)


static func reed() -> ArrayMesh:
	var tool := _begin()
	_add_cone(tool, 0.06, 0.0, -0.5, 0.6, 3, REED)
	return _finish(tool)


static func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	return tool


static func _finish(tool: SurfaceTool) -> ArrayMesh:
	tool.generate_normals()
	tool.set_material(Looks.tinted(Looks.plain(Color.WHITE)))
	return tool.commit()


static func _add_cone(tool: SurfaceTool, bottom: float, top: float, low: float, high: float, sides: int, color: Color) -> void:
	tool.set_color(color)
	for side in sides:
		var a := Vector3.BACK.rotated(Vector3.UP, TAU * side / sides)
		var b := Vector3.BACK.rotated(Vector3.UP, TAU * (side + 1) / sides)
		var down := Vector3.UP * low
		var up := Vector3.UP * high
		var corners := [a * bottom + down, a * top + up, b * bottom + down, a * bottom + down, b * bottom + down, down]
		if top > 0.0:
			corners.append_array([b * bottom + down, a * top + up, b * top + up])
		for corner: Vector3 in corners:
			tool.add_vertex(corner)
