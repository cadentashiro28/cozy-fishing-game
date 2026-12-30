extends Node3D
## Builds the placeholder land, trees, and lighthouse from lake_ground_shape.gd.
## This is the fishing game's detailed look. The race draws the same places plainly, in race_scenery.gd.

const Ground := preload("res://world/lake_ground_shape.gd")
const Looks := preload("res://world/surface_looks.gd")
const Plants := preload("res://world/plants/plant_shapes.gd")
const Shapes := preload("res://world/shape_builder.gd")
const Copies := preload("res://world/scattered_copies.gd")
const Forest := preload("res://world/plants/forest.gd")
const GROUND := preload("res://world/ground.gdshader")
const GROUND_DETAIL := preload("res://world/textures/ground_detail.png")
const GROUND_BUMPS := preload("res://world/textures/ground_normal.png")
const HALF_SIZE := 168
const CELL := 4
const GROUND_COLORS := {dark_grass = Color("5c9449"), light_grass = Color("8fbf62"), dry_grass = Color("bcc36c"),
	sand = Color("f0d9a0"), lake_bed = Color("5fa8a0")}
const LAMP := Color("ffe9a8")
## Grass grows from the sand up to this height, which is as far inland as anyone on the water can see it.
const GRASS_FROM := 0.85
const GRASS_TO := 3.8
const GRASS_IN_EACH_CELL := 44  ## Beside the sand. It thins out going inland.
const GRASS_SEEN_FROM := 52.0  ## Metres.
const SIMPLE_GRASS_BEYOND := 26.0
const SHADE_PIXELS := 1024  ## Across the whole map, so each pixel is about 0.3 metres.

var _shade := Image.create_empty(SHADE_PIXELS, SHADE_PIXELS, false, Image.FORMAT_L8)
var _land_look := ShaderMaterial.new()
var _points := PackedVector3Array()  # The corners of the land, one row after another.


func _ready() -> void:
	_build_land()
	_build_trees()
	_build_grass()
	_build_lighthouse()
	_finish_shade()


func _finish_shade() -> void:
	_shade.generate_mipmaps()
	_land_look.set_shader_parameter("shade", ImageTexture.create_from_image(_shade))


func _build_land() -> void:
	_shade.fill(Color.WHITE)
	# Neighbouring cells share corners, so the land is smooth and small.
	var side := 2 * HALF_SIZE / CELL + 1
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-HALF_SIZE, HALF_SIZE + 1, CELL):
		for z in range(-HALF_SIZE, HALF_SIZE + 1, CELL):
			var point := _ground_point(x, z)
			_points.append(point)
			tool.set_uv2(_on_map(point))
			tool.set_tangent(Plane(1, 0, 0, 1))
			tool.add_vertex(point)
	for x in side - 1:
		for z in side - 1:
			var corner := x * side + z
			for index: int in [corner, corner + side, corner + side + 1, corner, corner + side + 1, corner + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = tool.commit()
	_land_look.shader = GROUND
	_land_look.set_shader_parameter("detail", GROUND_DETAIL)
	_land_look.set_shader_parameter("bumps", GROUND_BUMPS)
	for part: String in GROUND_COLORS:
		_land_look.set_shader_parameter(part, GROUND_COLORS[part])
	land.material_override = _land_look
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)


func _ground_point(x: float, z: float) -> Vector3:
	return Vector3(x, Ground.height_at(x, z), z)


## Where a point is on the map, from 0 to 1.
func _on_map(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z) / (2.0 * HALF_SIZE) + Vector2(0.5, 0.5)


## Bakes soft shade onto the ground around the foot of something. Unlike a shadow, it costs nothing to draw.
func _shade_ground(at: Vector3, radius: float, darkest: float) -> void:
	var middle := _on_map(at) * SHADE_PIXELS
	var reach := radius * SHADE_PIXELS / (2.0 * HALF_SIZE)
	for x in range(maxi(int(middle.x - reach), 0), mini(int(middle.x + reach) + 2, SHADE_PIXELS)):
		for y in range(maxi(int(middle.y - reach), 0), mini(int(middle.y + reach) + 2, SHADE_PIXELS)):
			var out := (Vector2(x + 0.5, y + 0.5) - middle).length() / reach
			if out < 1.0:
				var light := _shade.get_pixel(x, y).r * lerpf(darkest, 1.0, smoothstep(0.0, 1.0, out))
				_shade.set_pixel(x, y, Color(light, light, light))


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
	_plant_trees(spots)


func _plant_trees(spots: Array[Transform3D]) -> void:
	for spot in spots:
		_shade_ground(spot.origin, 2.1 * spot.basis.x.length(), 0.3)
	var forest := Forest.new()
	add_child(forest)
	forest.plant(spots)


func _build_grass() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 19
	var side := 2 * HALF_SIZE / CELL + 1
	var kinds: Array[Array] = []
	for picture in Plants.GRASS_KINDS:
		kinds.append([[] as Array[Transform3D], PackedColorArray()])
	for x in side - 1:
		for z in side - 1:
			var corner := x * side + z
			var a := _points[corner]
			var b := _points[corner + side]
			var c := _points[corner + side + 1]
			var d := _points[corner + 1]
			if maxf(maxf(a.y, b.y), maxf(c.y, d.y)) < GRASS_FROM or minf(minf(a.y, b.y), minf(c.y, d.y)) > GRASS_TO:
				continue
			for blade in GRASS_IN_EACH_CELL:
				# Find the height on the triangle that is drawn, so grass never floats or sinks.
				var right := random.randf()
				var down := random.randf()
				var at := a + (b - a) * right + (c - b) * down if right > down else a + (d - a) * down + (c - d) * right
				var inland := inverse_lerp(GRASS_FROM, GRASS_TO, at.y)
				if inland < random.randf() * 0.06 or random.randf() < pow(maxf(inland, 0.0), 0.6):
					continue
				var size := random.randf_range(0.5, 1.05) * lerpf(0.75, 1.1, smoothstep(0.0, 0.12, inland))
				var turned := Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3(size, size * random.randf_range(0.8, 1.25), size))
				var kind: Array = kinds[random.randi() % kinds.size()]
				kind[0].append(Transform3D(turned, at + Vector3.DOWN * 0.05))
				var light := random.randf_range(0.85, 1.1)
				kind[1].append(Color(light * random.randf_range(0.8, 1.05), light, light * 0.9))
	var look := Plants.swaying(0.22, 1.9, GROUND_COLORS.dark_grass, GROUND_COLORS.light_grass)
	look.set_shader_parameter("fade_out", Vector2(GRASS_SEEN_FROM * 0.7, GRASS_SEEN_FROM))
	for picture in kinds.size():
		Copies.add(self, Plants.grass(picture, 3), look, kinds[picture][0], 24.0, Plants.grass(picture, 1), SIMPLE_GRASS_BEYOND,
			kinds[picture][1], GRASS_SEEN_FROM + 17.0)


func _build_lighthouse() -> void:
	# On the far shore, as something to paddle toward.
	var z := -90.0
	while Ground.height_at(0, z) < 1.2:
		z -= 1.0
	var base := Vector3(0, Ground.height_at(0, z) - 0.5, z)
	_shade_ground(base, 5.0, 0.2)
	const AROUND := 20
	const WHITE := Color("fbf6ea")
	const RED := Color("d9583b")
	const DARK := Color("5b4a42")
	var shapes := Shapes.new()
	var upright := Basis(Vector3.UP, Vector3.LEFT, Vector3.BACK)  # Turned shapes lie on their side until stood up.
	shapes.place = Transform3D(upright)
	shapes.add_round([Vector2(0, 2.75), Vector2(0.6, 2.65), Vector2(0.75, 2.45), Vector2(3.4, 2.3)], AROUND, WHITE)
	shapes.add_round([Vector2(3.4, 2.34), Vector2(5.6, 2.16)], AROUND, RED)
	shapes.add_round([Vector2(5.6, 2.12), Vector2(10.4, 1.75), Vector2(11.0, 2.15)], AROUND, WHITE)
	shapes.add_round([Vector2(11.0, 0.0), Vector2(11.0, 2.35), Vector2(11.08, 2.45), Vector2(11.3, 2.45), Vector2(11.38, 2.35), Vector2(11.38, 0.0)], AROUND, DARK)
	shapes.add_round([Vector2(13.15, 0.0), Vector2(13.15, 1.75), Vector2(13.3, 1.8), Vector2(13.8, 1.25), Vector2(14.7, 0.2), Vector2(14.8, 0.0)], AROUND, RED)
	shapes.add_round([Vector2(14.65, 0.0), Vector2(14.75, 0.2), Vector2(14.95, 0.26), Vector2(15.15, 0.18), Vector2(15.2, 0.0)], 10, DARK)
	shapes.place = Transform3D.IDENTITY
	for i in 10:
		var out := Vector3.BACK.rotated(Vector3.UP, TAU * i / 10.0)
		var next := Vector3.BACK.rotated(Vector3.UP, TAU * (i + 1) / 10.0)
		shapes.add_bar(out * 2.3 + Vector3.UP * 11.3, out * 2.3 + Vector3.UP * 12.15, 0.09, DARK)
		shapes.add_bar(out * 2.3 + Vector3.UP * 12.15, next * 2.3 + Vector3.UP * 12.15, 0.09, DARK)
	# The lake is on this side, so the door and windows face it.
	shapes.add_box(Vector3(1.1, 2.0, 0.5), Vector3(0, 1.5, 2.3), DARK, 0.1)
	for window: Array in [[6.8, 2.0], [9.0, 1.83]]:
		shapes.add_box(Vector3(0.55, 0.8, 0.3), Vector3(0, window[0], window[1]), DARK, 0.06)
	_add_solid(shapes.finish(Looks.tinted(Looks.plain(Color.WHITE))), base)

	shapes.place = Transform3D(upright)
	shapes.add_round([Vector2(11.38, 1.3), Vector2(13.15, 1.3)], AROUND, LAMP)
	var glow := Looks.plain(LAMP)
	glow.emission_enabled = true
	glow.emission = LAMP
	glow.emission_energy_multiplier = 1.5
	_add_solid(shapes.finish(glow), base)


func _add_solid(mesh: Mesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	add_child(node)
