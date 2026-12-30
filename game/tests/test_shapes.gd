extends SceneTree
## Built shapes must face outward, and the boat and paddles must keep their size.
## Run: godot --headless --path game --script res://tests/test_shapes.gd

const Shapes := preload("res://world/shape_builder.gd")
const Hull := preload("res://boat/hull_placeholder_shape.gd")
const Paddle := preload("res://boat/paddle_visuals_and_splash.gd")
const Plants := preload("res://world/plants/plant_shapes.gd")
const Oars := preload("res://boat/oar_shapes.gd")

var failures := 0


func _initialize() -> void:
	var shapes := Shapes.new()
	shapes.add_box(Vector3(2, 1, 1), Vector3(5, 0, 0), Color.WHITE, 0.01)
	var box := shapes.finish(null)
	check("a box is solid and faces outward", absf(volume(box) - 2.0) < 0.01, volume(box))
	shapes.add_round([Vector2(0, 0), Vector2(0, 1), Vector2(2, 1), Vector2(2, 0)], 48, Color.WHITE)
	var can := shapes.finish(null)
	check("a turned shape is solid and faces outward", absf(volume(can) - TAU) < 0.05, volume(can))

	var hull := Hull.new()
	hull.paint(Color.RED)
	for each: Array in [["box", box], ["turned shape", can], ["hull", hull.mesh], ["oar", Oars.oar(1.55)], ["sweep paddle", Oars.sweep(1.75)]]:
		# A blade's edge is so thin that a few slivers share light with the other side.
		check("%s: light and faces agree" % each[0], backward_faces(each[1]) < 0.02, backward_faces(each[1]))
	var size: Vector3 = hull.mesh.get_aabb().size
	check("the boat is about as wide as before", absf(size.x - 1.38) < 0.06, size.x)
	check("the boat is about as long as before", absf(size.z - 3.6) < 0.12, size.z)
	hull.free()

	# The oar's first material is its handle and shaft. The second is its blade.
	var parts: Array[AABB] = []
	for surface in 2:
		var points: PackedVector3Array = Oars.oar(1.55).surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		var around := AABB(points[0], Vector3.ZERO)
		for point in points:
			around = around.expand(point)
		parts.append(around)
	check("the oar's handle is round", absf(parts[0].size.y - parts[0].size.z) < 0.002, parts[0].size.y - parts[0].size.z)
	var slimness := parts[1].size.x / parts[1].size.z
	check("the oar's blade is as slim as a real spoon blade", slimness > 2.5 and slimness < 4.0, slimness)
	check("the blade is upright as it goes in and as it pulls", minf(Paddle.uprightness(0.0), Paddle.uprightness(PI * 0.5)) == 1.0, Paddle.uprightness(0.0))
	check("the blade is flat on the way back", Paddle.uprightness(-PI * 0.5) == 0.0, Paddle.uprightness(-PI * 0.5))

	# Seeing between rings of branches is what makes a simple tree look hollow.
	for kind in Plants.TREES.size():
		var full := Plants.tree(kind, 1)
		var simple := Plants.tree(kind, 0)
		var shrunk := simple.get_aabb().size.x / full.get_aabb().size.x
		check("simple tree %d keeps its outline" % kind, absf(shrunk - 1.0) < 0.12, shrunk)
		var share := float(simple.surface_get_array_len(0)) / full.surface_get_array_len(0)
		check("simple tree %d is much cheaper" % kind, share < 0.4, share)
	quit(1 if failures else 0)


func volume(mesh: ArrayMesh) -> float:
	var total := 0.0
	for face in faces(mesh):
		total -= face[0].dot(face[1].cross(face[2])) / 6.0
	return total


## The share of faces whose light comes from behind them.
func backward_faces(mesh: ArrayMesh) -> float:
	var wrong := 0.0
	for face in faces(mesh):
		var front: Vector3 = (face[2] - face[0]).cross(face[1] - face[0])
		if front.normalized().dot(face[3] + face[4] + face[5]) < -0.01:
			wrong += 1.0
	return wrong / faces(mesh).size()


func faces(mesh: ArrayMesh) -> Array[PackedVector3Array]:
	var found: Array[PackedVector3Array] = []
	for surface in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var light: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var corners: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for i in range(0, corners.size(), 3):
			var a := corners[i]
			var b := corners[i + 1]
			var c := corners[i + 2]
			found.append(PackedVector3Array([points[a], points[b], points[c], light[a], light[b], light[c]]))
	return found


func check(what: String, passed: bool, value: float) -> void:
	print("%s: %s (%.4f)" % ["ok" if passed else "FAILED", what, value])
	if not passed:
		failures += 1
