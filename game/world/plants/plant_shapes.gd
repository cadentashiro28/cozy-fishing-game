extends RefCounted
## Builds each plant as one mesh with one material, so a whole grove is drawn in one go.
##
## Branches are flat pictures on bent planes. Their normals point out from the middle of the plant
## rather than out of each plane, so a tree is lit like one soft, round thing.
## Shade where branches cover each other is baked into the colors.

const Atlas := preload("res://world/plants/plant_atlas_layout.gd")
const PLANT := preload("res://world/plants/plant.gdshader")
const IMPOSTOR := preload("res://world/plants/tree_impostor.gdshader")
const ATLAS := preload("res://world/textures/plant_atlas.png")

## Each kind of tree, in metres. Droop is how far a branch tip hangs for each metre of branch.
const TREES: Array[Dictionary] = [
	{tall = 5.2, wide = 1.6, lowest = 0.9, rings = 13, around = 7, droop = 0.55, trunk = 0.2},   # A classic fir.
	{tall = 6.6, wide = 1.15, lowest = 0.8, rings = 17, around = 6, droop = 0.8, trunk = 0.17},  # A slim spruce.
	{tall = 4.6, wide = 1.95, lowest = 1.2, rings = 10, around = 8, droop = 0.3, trunk = 0.25},   # A broad pine.
]

const GRASS_KINDS := 3


## Detail is 1 for a tree up close and 0 for one across a cove.
static func tree(kind: int, detail: int) -> ArrayMesh:
	var its := TREES[kind]
	var random := RandomNumberGenerator.new()
	random.seed = 40 + kind
	var tool := _begin()
	_add_trunk(tool, its, 9 if detail else 4, random)
	_add_core(tool, its, 8 if detail else 6, 0.34 if detail else 0.5)
	# The simple tree keeps every branch, in the same place. With fewer rings you could see between them.
	# It saves triangles by bending each branch less, and hides gaps with a wider middle.
	var rings: int = its.rings
	var around: int = its.around
	var turn := 0.0
	for ring in rings:
		var up := float(ring) / (rings - 1)
		var height := lerpf(its.lowest, its.tall * 0.9, pow(up, 0.92))
		var reach: float = its.wide * lerpf(1.0, 0.2, pow(up, 0.85))
		turn += 2.4
		for i in around:
			var angle := turn + TAU * i / around + random.randf_range(-0.2, 0.2)
			var out := Vector3(cos(angle), 0, sin(angle))
			var length := reach * random.randf_range(0.85, 1.12)
			var shade := lerpf(0.72, 1.05, up) * random.randf_range(0.9, 1.08) * (1.0 if detail else 1.2)  # Matches the full tree from a distance.
			_add_branch(tool, Vector3.UP * (height + random.randf_range(-0.1, 0.1)), out, length, length * (1.0 if detail else 1.1) + 0.25,
				0.12, its.droop, random.randf_range(-0.5, 0.5), 3 if detail else 1, true,
				Atlas.THIN_BOUGH if i % 3 == 2 else Atlas.FULL_BOUGH, shade, its.tall * 0.35)
	# The leader: upright boughs that make the pointed top.
	for i in 2:
		var out := Vector3.BACK.rotated(Vector3.UP, PI * 0.5 * i + 0.4)
		_add_upright(tool, Vector3.UP * its.tall * 0.8, out, 0.55, its.tall * 0.22, Atlas.uv(Atlas.THIN_BOUGH), true, 1.05)
	return tool.commit()


## A square for the impostor shader to place. Its size here only has to be about right, for culling.
static func impostor() -> QuadMesh:
	var picture := QuadMesh.new()
	picture.size = Atlas.IMPOSTOR_SIZE
	return picture


## Three crossed pictures of grass, or a single one for far away.
static func grass(picture: int, planes: int) -> ArrayMesh:
	var tool := _begin()
	for i in planes:
		var out := Vector3.BACK.rotated(Vector3.UP, PI * i / planes)
		_add_upright(tool, out * 0.05, out, 0.85 if planes > 1 else 1.1, 0.5, Atlas.uv(Atlas.GRASS[picture]), false, 1.0, 0.12)
	return tool.commit()


static func reed() -> ArrayMesh:
	var tool := _begin()
	for i in 2:
		var out := Vector3.BACK.rotated(Vector3.UP, PI * 0.5 * i)
		_add_upright(tool, Vector3.DOWN * 0.5, out, 0.5, 1.25, Atlas.uv(Atlas.GRASS[i]), false, 1.0, 0.05)
	return tool.commit()


static func swaying(sway: float, speed: float, dark: Color, light: Color) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = PLANT
	look.set_shader_parameter("atlas", ATLAS)
	look.set_shader_parameter("sway", sway)
	look.set_shader_parameter("speed", speed)
	look.set_shader_parameter("dark_leaf", dark)
	look.set_shader_parameter("light_leaf", light)
	return look


static func _begin() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


## A tapering trunk that flares into roots. The atlas's bark strip repeats along it.
static func _add_trunk(tool: SurfaceTool, its: Dictionary, sides: int, random: RandomNumberGenerator) -> void:
	var bark := Atlas.uv(Atlas.BARK, 6.0)
	var steps := [[-0.3, 1.9], [0.05, 1.35], [0.4, 1.0], [its.lowest + 0.3, 0.85], [its.tall * 0.85, 0.15]]
	if sides < 6:
		steps = [[-0.3, 1.4], [its.lowest + 0.3, 0.85]]
	var lean := Vector3(random.randf_range(-0.05, 0.05), 0, random.randf_range(-0.05, 0.05))
	for i in steps.size() - 1:
		for side in sides:
			var corners: Array[Vector3] = []
			for at: Array in [[i, side], [i + 1, side], [i + 1, side + 1], [i, side + 1]]:
				var angle: float = TAU * at[1] / sides
				var step: Array = steps[at[0]]
				# Roots: every third side bulges near the ground.
				var bulge: float = 1.0 + (0.22 if int(at[1]) % sides % 3 == 0 and step[1] > 1.1 else 0.0)
				corners.append(Vector3(cos(angle), 0, sin(angle)) * its.trunk * step[1] * bulge + Vector3(lean.x * step[0], step[0], lean.z * step[0]))
			for corner: int in [0, 1, 2, 0, 2, 3]:
				var point := corners[corner]
				var across := absf(float(side + (1 if corner >= 2 else 0)) / sides * 2.0 - 1.0)  # Out and back, so there is no seam.
				var light := lerpf(1.0, 0.45, smoothstep(0.2, its.lowest + 0.4, point.y)) * lerpf(0.6, 1.0, smoothstep(-0.1, 0.35, point.y))
				tool.set_uv(Vector2(point.y * 0.35, bark.position.y + across * bark.size.y))
				tool.set_normal(Vector3(point.x, 0, point.z).normalized())
				tool.set_color(Color(light, light, light))
				tool.add_vertex(point)


## A dark cone of solid needles inside, so nobody sees daylight through the middle of the tree.
static func _add_core(tool: SurfaceTool, its: Dictionary, sides: int, share: float) -> void:
	var needles := Atlas.uv(Atlas.NEEDLES, 10.0)
	var low: float = its.lowest + 0.25
	var high: float = its.tall * 0.95
	var wide: float = its.wide * share
	for side in sides:
		var a := Vector3.BACK.rotated(Vector3.UP, TAU * side / sides) * wide + Vector3.UP * low
		var b := Vector3.BACK.rotated(Vector3.UP, TAU * (side + 1) / sides) * wide + Vector3.UP * low
		for corner: Array in [[a, Vector2(0, 1)], [Vector3.UP * high, Vector2(0.5, 0)], [b, Vector2(1, 1)],
				[a, Vector2(0, 1)], [b, Vector2(1, 1)], [Vector3.UP * (low + 0.3), Vector2(0.5, 0.4)]]:
			_add_corner(tool, corner[0], needles.position + corner[1] * needles.size, 0.7, its.tall * 0.35)


## One bough: a plane that rises a little, then droops, and is folded down its middle like a roof.
static func _add_branch(tool: SurfaceTool, root: Vector3, out: Vector3, length: float, width: float, rise: float, droop: float,
		roll: float, pieces: int, is_folded: bool, region: Rect2i, shade: float, middle: float) -> void:
	var picture := Atlas.uv(region, 20.0)
	var across := out.cross(Vector3.UP).rotated(out, roll)
	var rows: Array[Array] = []
	for piece in pieces + 1:
		var along := float(piece) / pieces
		var spine := root + out * length * along * (1.0 - 0.12 * droop * along) + Vector3.UP * length * (rise * along - droop * along * along)
		var fold := Vector3.DOWN * width * 0.16 if is_folded else Vector3.ZERO
		var u := picture.position.x + along * picture.size.x
		var light := shade * lerpf(0.5, 1.0, smoothstep(0.0, 0.7, along))
		var row := [[spine - across * width * 0.5 + fold, Vector2(u, picture.position.y), light], [spine + across * width * 0.5 + fold, Vector2(u, picture.end.y), light]]
		if is_folded:
			row.insert(1, [spine, Vector2(u, picture.get_center().y), light])
		rows.append(row)
	for i in pieces:
		for j in rows[0].size() - 1:
			for corner: Array in [rows[i][j], rows[i + 1][j], rows[i + 1][j + 1], rows[i][j], rows[i + 1][j + 1], rows[i][j + 1]]:
				_add_corner(tool, corner[0], corner[1], corner[2], middle)


## An upright picture in two pieces, bent forward at the top. Sideways turns a bough to point up.
static func _add_upright(tool: SurfaceTool, foot: Vector3, facing: Vector3, width: float, tall: float, picture: Rect2,
		is_sideways: bool, shade: float, bend := 0.0) -> void:
	var across := facing.cross(Vector3.UP) * width * 0.5
	for piece in 2:
		var corners := []
		for at: Vector2 in [Vector2(0, piece), Vector2(0, piece + 1), Vector2(1, piece + 1), Vector2(1, piece)]:
			var up := at.y * 0.5
			var point := foot + across * (at.x * 2.0 - 1.0) + Vector3.UP * tall * up + facing * bend * up * up
			var uv := Vector2(up, at.x) if is_sideways else Vector2(at.x, 1.0 - up)
			corners.append([point, picture.position + uv * picture.size])
		for corner: int in [0, 1, 2, 0, 2, 3]:
			if is_sideways:
				_add_corner(tool, corners[corner][0], corners[corner][1], shade, foot.y)
			else:
				# Grass is lit like the ground it grows from, so the two blend together.
				tool.set_normal(Vector3.UP)
				tool.set_uv(corners[corner][1])
				tool.set_color(Color(shade, shade, shade))
				tool.add_vertex(corners[corner][0])


## Middle is the height of the point that this plant's light spreads out from.
static func _add_corner(tool: SurfaceTool, at: Vector3, uv: Vector2, light: float, middle: float) -> void:
	tool.set_normal((Vector3(at.x, (at.y - middle) * 0.35 + 0.35, at.z)).normalized())
	tool.set_uv(uv)
	tool.set_color(Color(light, light, light))
	tool.add_vertex(at)
