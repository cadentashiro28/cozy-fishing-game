extends RefCounted
## Draws many copies of one shape cheaply. Copies are grouped into squares of the map,
## so groups behind the camera are skipped and far groups can use a simpler shape.


## With a simple shape, squares farther away than simple_beyond use it instead.
## Squares farther than unseen_beyond are not drawn at all, and then nothing here casts shadows.
## Tints color each copy, on top of the shape's own colors. The look must be a tinted() one.
static func add(parent: Node3D, mesh: Mesh, look: Material, spots: Array[Transform3D], square := 60.0,
		simple: Mesh = null, simple_beyond := 0.0, tints := PackedColorArray(), unseen_beyond := 0.0) -> void:
	var groups := {}  # Which copies are in each square.
	for i in spots.size():
		var key := Vector2i((Vector2(spots[i].origin.x, spots[i].origin.z) / square).floor())
		if not groups.has(key):
			groups[key] = PackedInt32Array()
		groups[key].append(i)
	for key: Vector2i in groups:
		var middle := Vector3((key.x + 0.5) * square, 0, (key.y + 0.5) * square)
		var close := _group(parent, mesh, look, spots, groups[key], middle, tints)
		if simple != null:
			var far := _group(parent, simple, look, spots, groups[key], middle, tints)
			close.visibility_range_end = simple_beyond
			far.visibility_range_begin = simple_beyond
			far.visibility_range_end = unseen_beyond
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if unseen_beyond > 0.0:
				close.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _group(parent: Node3D, mesh: Mesh, look: Material, spots: Array[Transform3D],
		which: PackedInt32Array, middle: Vector3, tints: PackedColorArray) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = not tints.is_empty()
	many.mesh = mesh
	many.instance_count = which.size()
	for i in which.size():
		var spot := spots[which[i]]
		many.set_instance_transform(i, Transform3D(spot.basis, spot.origin - middle))
		if many.use_colors:
			many.set_instance_color(i, tints[which[i]])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = look
	node.position = middle
	parent.add_child(node)
	return node
