extends "res://world/lake_scenery.gd"
## The same lake as the fishing game, drawn plainly so racers look at the course.
## Land, trees, and lighthouse are in the same places. Only how they look is different.

const SimplePlants := preload("res://world/plants/simple_plant_shapes.gd")
const GRASS := Color("8fce6a")
const SAND := Color("f6dfa4")
const LAKE_BED := Color("4fa3b5")


func _build_land() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	for x in range(-HALF_SIZE, HALF_SIZE, CELL):
		for z in range(-HALF_SIZE, HALF_SIZE, CELL):
			var a := _ground_point(x, z)
			var c := _ground_point(x + CELL, z + CELL)
			_add_facet(tool, a, _ground_point(x + CELL, z), c)
			_add_facet(tool, a, c, _ground_point(x, z + CELL))
	tool.generate_normals()
	tool.set_material(Looks.tinted(Looks.plain(Color.WHITE)))
	_add_solid(tool.commit(), Vector3.ZERO)


## Each facet is all one color, so the shore has a crisp edge.
func _add_facet(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var height := (a.y + b.y + c.y) / 3.0
	tool.set_color(LAKE_BED if height < -1.2 else SAND if height < 0.75 else GRASS)
	for point: Vector3 in [a, b, c]:
		tool.add_vertex(point)


func _plant_trees(spots: Array[Transform3D]) -> void:
	var kinds := SimplePlants.TREES.size()
	for kind in kinds:
		var same: Array[Transform3D] = []
		for i in range(kind, spots.size(), kinds):
			same.append(spots[i])
		Copies.add(self, SimplePlants.tree(kind), null, same, 112.0)


func _build_grass() -> void:
	pass


func _finish_shade() -> void:
	pass


func _shade_ground(_at: Vector3, _radius: float, _darkest: float) -> void:
	pass
