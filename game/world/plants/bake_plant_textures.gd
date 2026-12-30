extends SceneTree
## Draws the plant atlas and the ground detail. Only needed after changing something here.
## Run: godot --headless --path game --script res://world/plants/bake_plant_textures.gd
## Then: godot --headless --path game --import
## Then redraw the distant trees with bake_tree_impostors.gd.
##
## Colors are not stored. Each channel holds a different picture, and the shaders add the color:
##   plant_atlas:    red = brightness, green = dark color to light color, blue = leaf (1) or bark (0), alpha = cutout
##   ground_detail:  red = grass blades, green = sand grains, blue = big soft patches

const Atlas := preload("res://world/plants/plant_atlas_layout.gd")
const DETAIL := 512

var _random := RandomNumberGenerator.new()
var _canvas: Image


func _initialize() -> void:
	_random.seed = 8
	_canvas = Image.create_empty(Atlas.SIZE, Atlas.SIZE, false, Image.FORMAT_RGBA8)
	_draw_bough(Atlas.FULL_BOUGH, 25, 1.0)
	_draw_bough(Atlas.THIN_BOUGH, 18, 0.82)
	for region: Rect2i in Atlas.GRASS:
		_draw_tuft(region)
	_draw_needles(Atlas.NEEDLES)
	_draw_bark(Atlas.BARK)
	_canvas.fix_alpha_edges()
	_canvas.save_png("res://world/textures/plant_atlas.png")

	_canvas = Image.create_empty(DETAIL, DETAIL, false, Image.FORMAT_RGB8)
	_draw_ground()
	_canvas.save_png("res://world/textures/ground_detail.png")
	quit()


## A branch growing from the left edge to the right, with side twigs covered in needles.
func _draw_bough(region: Rect2i, twigs: int, fullness: float) -> void:
	var size := Vector2(region.size)
	var root := Vector2(20, size.y * 0.5)
	var tip := Vector2(size.x - 44, size.y * 0.5)
	# Dark needles first and light ones on top, which gives the branch depth.
	for layer in 3:
		var light: float = [0.42, 0.68, 0.95][layer]
		for i in twigs:
			var along := (i + 0.3 + 0.4 * _random.randf()) / twigs
			var start := root.lerp(tip, along)
			var reach := size.y * 0.47 * fullness * pow(1.0 - along, 0.65) * smoothstep(-0.12, 0.22, along) + 16.0
			for side: float in [-1.0, 1.0]:
				var toward := Vector2.from_angle(side * _random.randf_range(0.8, 1.05))
				var length := reach * _random.randf_range(0.8, 1.0) * (1.0 - 0.13 * layer)
				var end := start + toward * length
				end.y = clampf(end.y, 12, size.y - 12)
				_draw_twig(region, start, end, light, 13.0 - layer * 2.0)
		_draw_twig(region, tip - Vector2(70, 0), tip + Vector2(8, 0), light, 13.0)
	_draw_line(region, root, root.lerp(tip, 0.8), 5.0, 1.5, 0.5, 0.5, 0.5, 0.0)


func _draw_twig(region: Rect2i, start: Vector2, end: Vector2, light: float, needle: float) -> void:
	var toward := (end - start).normalized()
	var length := start.distance_to(end)
	var count := maxi(int(length / 6.5), 3)
	for i in count + 1:
		var along := float(i) / count
		var at := start.lerp(end, along)
		var size := needle * lerpf(1.15, 0.75, along)
		var hue := clampf(along * 0.8 + _random.randf_range(-0.15, 0.2), 0.0, 1.0)
		for side: float in [-1.0, 1.0]:
			var out := toward.rotated(side * _random.randf_range(0.45, 0.75))
			_draw_line(region, at, at + out * size * 1.7, 3.6, 1.6, light * 0.8, light * _random.randf_range(0.92, 1.05), hue, 1.0)
	_draw_line(region, end, end + toward * needle, 3.6, 1.4, light, light, 0.9, 1.0)


## Blades of grass fanning out from the middle of the bottom edge.
func _draw_tuft(region: Rect2i) -> void:
	var size := Vector2(region.size)
	for i in 26:
		var depth := float(i) / 25.0
		var start := Vector2(size.x * _random.randf_range(0.2, 0.8), size.y - 1)
		var lean := (start.x / size.x - 0.5) * 1.6 + _random.randf_range(-0.35, 0.35)
		var tall := size.y * _random.randf_range(0.5, 0.93) * (1.0 - 0.35 * absf(lean))
		var width := _random.randf_range(6.0, 9.0)
		var before := start
		for step in range(1, 8):
			var along := step / 7.0
			var at := start + Vector2(lean * tall * 0.62 * along * along, -tall * along)
			at.x = clampf(at.x, 8, size.x - 8)
			var light := lerpf(0.35, 1.0, along) * lerpf(0.65, 1.0, depth)
			_draw_line(region, before, at, width * (1.0 - pow(along - 1.0 / 7.0, 1.5)), width * (1.0 - pow(along, 1.5)) + 1.0, light, light, along * 0.7 + depth * 0.3, 1.0)
			before = at


## A solid patch of needles, for the dark middle of a tree that nobody should see through.
func _draw_needles(region: Rect2i) -> void:
	_canvas.fill_rect(region, Color(0.3, 0.2, 1.0, 1.0))
	for i in 1500:
		var at := Vector2(_random.randf_range(8, region.size.x - 8), _random.randf_range(8, region.size.y - 8))
		var light := _random.randf_range(0.3, 0.62)
		_draw_line(region, at, at + Vector2.from_angle(_random.randf_range(0.2, 2.9)) * 15.0, 4.0, 1.5, light, light, _random.randf() * 0.6, 1.0)


## A strip as wide as the atlas, so it repeats along a trunk for ever. Ridges run along it.
func _draw_bark(region: Rect2i) -> void:
	var ridges := FastNoiseLite.new()
	ridges.seed = 12
	ridges.frequency = 0.055
	ridges.fractal_octaves = 3
	var picture := ridges.get_seamless_image(72, region.size.y)
	picture.resize(region.size.x, region.size.y, Image.INTERPOLATE_CUBIC)
	for x in region.size.x:
		for y in region.size.y:
			var height := picture.get_pixel(x, y).r
			var crack := smoothstep(0.2, 0.55, height)
			_canvas.set_pixel(region.position.x + x, region.position.y + y, Color(lerpf(0.5, 1.0, crack), height, 0.0, 1.0))


func _draw_ground() -> void:
	var grains := FastNoiseLite.new()
	grains.seed = 3
	grains.frequency = 0.16
	var patches := FastNoiseLite.new()
	patches.seed = 9
	patches.frequency = 0.012
	patches.fractal_octaves = 4
	var sand := grains.get_seamless_image(DETAIL, DETAIL)
	var soft := patches.get_seamless_image(DETAIL, DETAIL)
	for x in DETAIL:
		for y in DETAIL:
			var speck := 0.25 if _random.randf() < 0.012 else 0.0
			_canvas.set_pixel(x, y, Color(0.4, clampf(0.35 + sand.get_pixel(x, y).r * 0.6 - speck, 0.0, 1.0), soft.get_pixel(x, y).r))
	# Short blades of grass lying every which way, wrapped around the edges so the picture repeats.
	for i in 5200:
		var at := Vector2(_random.randf(), _random.randf()) * DETAIL
		var light := lerpf(0.35, 1.0, i / 5200.0) * _random.randf_range(0.8, 1.0)
		var along := Vector2.from_angle(_random.randf_range(-2.3, -0.8)) * _random.randf_range(9.0, 20.0)
		for step in int(along.length()):
			var spot := at + along * step / along.length()
			var wide := 1 if step > along.length() * 0.6 else 2
			for extra in wide:
				var x := posmod(int(spot.x) + extra, DETAIL)
				var y := posmod(int(spot.y), DETAIL)
				var color := _canvas.get_pixel(x, y)
				color.r = light * lerpf(0.7, 1.0, step / along.length())
				_canvas.set_pixel(x, y, color)


## A tapered stroke with soft edges. It stays inside its region, so neighbours never bleed into it.
func _draw_line(region: Rect2i, from: Vector2, to: Vector2, from_width: float, to_width: float,
		from_light: float, to_light: float, hue: float, leaf: float) -> void:
	var reach := maxf(from_width, to_width) * 0.5 + 1.0
	var low := from.min(to) - Vector2.ONE * reach
	var high := from.max(to) + Vector2.ONE * reach
	var length_squared := maxf(from.distance_squared_to(to), 0.001)
	for x in range(maxi(int(low.x), 12), mini(int(high.x) + 1, region.size.x - 12)):
		for y in range(maxi(int(low.y), 2), mini(int(high.y) + 1, region.size.y)):
			var at := Vector2(x + 0.5, y + 0.5)
			var along := clampf((at - from).dot(to - from) / length_squared, 0.0, 1.0)
			var cover := clampf(lerpf(from_width, to_width, along) * 0.5 + 0.5 - at.distance_to(from.lerp(to, along)), 0.0, 1.0)
			if cover <= 0.0:
				continue
			var spot := region.position + Vector2i(x, y)
			var under := _canvas.get_pixelv(spot)
			var color := Color(clampf(lerpf(from_light, to_light, along), 0.0, 1.0), hue, leaf, 1.0)
			_canvas.set_pixelv(spot, under.blend(Color(color.r, color.g, color.b, cover)))
