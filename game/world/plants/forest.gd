extends Node3D
## Draws every tree at the right level of detail for where the players are.
##
## Close trees are full shapes, farther ones are simple shapes, and distant ones are flat pictures.
## Each tree moves between them on its own. Near an edge it is drawn at both levels, and the
## shader dissolves one into the other, so nothing pops.

const Plants := preload("res://world/plants/plant_shapes.gd")
const Atlas := preload("res://world/plants/plant_atlas_layout.gd")
const PICTURES := preload("res://world/textures/tree_impostors.png")
const DARK_LEAF := Color("2c6142")
const LIGHT_LEAF := Color("86bd5c")

const FULL_UNTIL := 38.0  ## Metres.
const SIMPLE_UNTIL := 85.0
const DISSOLVE := 6.0  ## How long the change between levels takes, in metres.
const CHECK_EVERY := 2.0  ## Look again once a camera has moved this far.

var _spots: Array[Transform3D] = []
var _tints := PackedColorArray()
var _levels: Array[Array] = []  # Full, simple, and distant. Each has one MultiMesh for each kind it draws.
var _shown: Array[PackedInt32Array] = []
var _checked_from := PackedVector3Array()


func plant(spots: Array[Transform3D]) -> void:
	_spots = spots
	var random := RandomNumberGenerator.new()
	random.seed = 3
	for spot in spots:
		var light := random.randf_range(0.82, 1.12)
		_tints.append(Color(light * random.randf_range(0.92, 1.12), light, light * random.randf_range(0.85, 1.05)))
	var kinds := Plants.TREES.size()
	for level in 2:
		var look := Plants.swaying(0.007, 1.1, DARK_LEAF, LIGHT_LEAF)
		look.set_shader_parameter("fade_out", Vector2(-DISSOLVE, 0) + Vector2.ONE * [FULL_UNTIL, SIMPLE_UNTIL][level])
		if level == 1:
			look.set_shader_parameter("fade_in", Vector2(FULL_UNTIL - DISSOLVE, FULL_UNTIL))
		var meshes := []
		for kind in kinds:
			meshes.append(_add_copies(Plants.tree(kind, 1 - level), look, ceili(float(spots.size()) / kinds)))
		_levels.append(meshes)
	var flat := ShaderMaterial.new()
	flat.shader = Plants.IMPOSTOR
	flat.set_shader_parameter("atlas", PICTURES)
	flat.set_shader_parameter("dark_leaf", DARK_LEAF)
	flat.set_shader_parameter("light_leaf", LIGHT_LEAF)
	flat.set_shader_parameter("fade_in", Vector2(SIMPLE_UNTIL - DISSOLVE, SIMPLE_UNTIL))
	flat.set_shader_parameter("cells", Vector2(Atlas.IMPOSTOR_SIDES, kinds))
	flat.set_shader_parameter("size", Atlas.IMPOSTOR_SIZE)
	flat.set_shader_parameter("sunk", Atlas.IMPOSTOR_SUNK)
	_levels.append([_add_copies(Plants.impostor(), flat, spots.size(), true)])


func _add_copies(mesh: Mesh, look: Material, most: int, is_flat := false) -> MultiMesh:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = is_flat
	many.mesh = mesh
	many.instance_count = most
	many.visible_instance_count = 0
	# They are spread all over the map, so working out where they are each time would be wasted.
	many.custom_aabb = AABB(Vector3(-170, -5, -170), Vector3(340, 30, 340))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = look
	# Trees never move, but they swap places in these lists. Smoothing would make them fly across the map.
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	if is_flat:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_shown.append(PackedInt32Array())
	return many


func _process(_delta: float) -> void:
	var eyes := _cameras()
	if eyes.is_empty() or not _has_moved(eyes):
		return
	_checked_from = eyes
	var kinds := Plants.TREES.size()
	var wanted: Array[PackedInt32Array] = []
	for list in _shown:
		wanted.append(PackedInt32Array())
	# A little extra on both sides covers movement until the next check.
	const EXTRA := CHECK_EVERY + 0.5
	for i in _spots.size():
		var at := _spots[i].origin
		var nearest := INF
		var farthest := 0.0
		for eye in eyes:
			var away := Vector2(at.x - eye.x, at.z - eye.z).length()
			nearest = minf(nearest, away)
			farthest = maxf(farthest, away)
		if nearest < FULL_UNTIL + EXTRA:
			wanted[i % kinds].append(i)
		if nearest < SIMPLE_UNTIL + EXTRA and farthest > FULL_UNTIL - DISSOLVE - EXTRA:
			wanted[kinds + i % kinds].append(i)
		if farthest > SIMPLE_UNTIL - DISSOLVE - EXTRA:
			wanted[kinds * 2].append(i)
	for list in wanted.size():
		if wanted[list] != _shown[list]:
			_shown[list] = wanted[list]
			_fill(_levels[list / kinds][list % kinds], wanted[list])


func _fill(many: MultiMesh, trees: PackedInt32Array) -> void:
	many.visible_instance_count = trees.size()
	for slot in trees.size():
		var i := trees[slot]
		many.set_instance_transform(slot, _spots[i])
		many.set_instance_color(slot, _tints[i])
		if many.use_custom_data:
			many.set_instance_custom_data(slot, Color(i / 3 % Atlas.IMPOSTOR_SIDES, i % Plants.TREES.size(), 0))


## Every camera looking at this world. Split screen has two.
func _cameras() -> PackedVector3Array:
	var eyes := PackedVector3Array()
	var world := get_world_3d()
	for view: Viewport in [get_viewport()] + get_tree().root.find_children("*", "SubViewport", true, false):
		var camera := view.get_camera_3d()
		if camera != null and camera.get_world_3d() == world:
			eyes.append(camera.global_position)
	return eyes


func _has_moved(eyes: PackedVector3Array) -> bool:
	if eyes.size() != _checked_from.size():
		return true
	for i in eyes.size():
		if eyes[i].distance_squared_to(_checked_from[i]) > CHECK_EVERY * CHECK_EVERY:
			return true
	return false
