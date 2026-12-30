extends SceneTree
## Draws the sky, the bumpy surfaces, and the splash pictures, so none of them come from outside.
## Only needed after changing the numbers below.
## Run: godot --headless --path game --script res://world/bake_sky_and_textures.gd
## Then: godot --headless --path game --import

const SKY_SIZE := Vector2i(2048, 1024)
const TEXTURE_SIZE := 512

## Where the sun is. Must match the Sun light in paddling_lake.tscn.
const SUN := Vector3(0.4777, 0.6691, 0.5693)
const SUN_RADIUS_DEGREES := 1.3
const SPLASH_CELL := 128  ## Pixels across one splash shape.
const CURL_SIZE := 32  ## Points along each side of the curl noise cube.
const SUN_BRIGHTNESS := 14.0  ## Above 1 is what makes it glow. The Sun light does the real lighting.

const ZENITH := Color(0.42, 0.65, 0.86)
const HIGH := Color(0.57, 0.77, 0.90)
const HORIZON := Color(0.80, 0.89, 0.92)
const BELOW := Color(0.50, 0.68, 0.70)
const CLOUD_LIT := Color(1.0, 0.985, 0.95)
const CLOUD_SHADE := Color(0.80, 0.85, 0.91)

var _puffs := FastNoiseLite.new()


func _initialize() -> void:
	_bake_sky()
	# Grain runs along the picture's width on wood, and along its height on bark.
	_bake_bumps("wood_grain", _noise(0.03, 4), Vector2i(48, 512), 5.0)
	_bake_bumps("bark", _noise(0.035, 4), Vector2i(512, 80), 9.0)
	_bake_bumps("stone", _noise(0.012, 5), Vector2i(512, 512), 14.0)
	_bake_bumps("ground", _noise(0.03, 4), Vector2i(512, 512), 7.0)
	_bake_bumps("ripples", _noise(0.014, 3), Vector2i(512, 512), 12.0)
	_bake_splash_shapes()
	_bake_curl_noise()
	quit()


func _noise(frequency: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = octaves
	return noise


## A size that is not square gets stretched to fill the picture, which turns blobs into grain.
func _bake_bumps(label: String, noise: FastNoiseLite, size: Vector2i, bumpiness: float) -> void:
	var picture := noise.get_seamless_image(size.x, size.y)
	picture.resize(TEXTURE_SIZE, TEXTURE_SIZE, Image.INTERPOLATE_CUBIC)
	picture.bump_map_to_normal_map(bumpiness)
	picture.save_png("res://world/textures/%s_normal.png" % label)


func _bake_sky() -> void:
	_puffs.seed = 21
	_puffs.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_puffs.frequency = 0.55
	_puffs.fractal_octaves = 5
	_puffs.fractal_gain = 0.45
	var picture := Image.create_empty(SKY_SIZE.x, SKY_SIZE.y, false, Image.FORMAT_RGBH)
	var sun := SUN.normalized()
	for y in SKY_SIZE.y:
		var down := PI * (y + 0.5) / SKY_SIZE.y
		for x in SKY_SIZE.x:
			# The same way round that Godot reads a panorama.
			var around := TAU * (x + 0.5) / SKY_SIZE.x
			var toward := Vector3(sin(around) * sin(down), cos(down), -cos(around) * sin(down))
			picture.set_pixel(x, y, _sky_color(toward, sun))
	picture.save_exr("res://world/sky/sunny_sky.exr")


func _sky_color(toward: Vector3, sun: Vector3) -> Color:
	if toward.y <= 0.0:
		return HORIZON.lerp(BELOW, smoothstep(0.0, 0.25, -toward.y)).srgb_to_linear()
	var color := HORIZON.lerp(HIGH, smoothstep(0.0, 0.3, toward.y)).lerp(ZENITH, smoothstep(0.2, 1.0, toward.y)).srgb_to_linear()
	var from_sun := rad_to_deg(toward.angle_to(sun))
	color += Color(1.0, 0.88, 0.68) * (0.35 * exp(-from_sun / 9.0))
	var disc := 1.0 - smoothstep(SUN_RADIUS_DEGREES * 0.8, SUN_RADIUS_DEGREES * 1.2, from_sun)
	color += Color(1.0, 0.93, 0.80) * (SUN_BRIGHTNESS * disc)
	# Clouds lie on a flat sheet overhead, so they crowd together toward the horizon.
	var at := toward / (toward.y + 0.18)
	var thickness := _thickness(at)
	if thickness > 0.0:
		var shaded := smoothstep(-0.15, 0.25, thickness - _thickness(at + sun * 0.22))
		var cloud := CLOUD_SHADE.lerp(CLOUD_LIT, 0.35 + 0.65 * shaded).srgb_to_linear()
		var cover := smoothstep(0.0, 0.16, thickness) * 0.92
		cover *= smoothstep(0.02, 0.14, toward.y) * smoothstep(4.0, 16.0, from_sun)
		color = color.lerp(cloud, cover)
	color.a = 1.0
	return color


func _thickness(at: Vector3) -> float:
	return _puffs.get_noise_2d(at.x, at.z) - 0.12


## One picture holding every splash shape, four across. Drops are on top, and puffs of mist below.
func _bake_splash_shapes() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 4
	var picture := Image.create_empty(SPLASH_CELL * 4, SPLASH_CELL * 2, false, Image.FORMAT_RGBA8)
	for column in 4:
		var drops: Array[Vector3] = [Vector3(0, 0, 0.5)]  # Each is x, y, radius, where the cell is -1 to 1.
		for extra in column:
			drops.append(Vector3(random.randf_range(-0.45, 0.45), random.randf_range(-0.55, 0.55), random.randf_range(0.14, 0.26)))
		_draw_blobs(picture, Vector2i(column, 0), drops, 0.12, 1.0)
		var puffs: Array[Vector3] = []
		for lobe in 9:
			var out := Vector2.from_angle(random.randf() * TAU) * random.randf_range(0.0, 0.42)
			puffs.append(Vector3(out.x, out.y, random.randf_range(0.25, 0.42)))
		_draw_blobs(picture, Vector2i(column, 1), puffs, 0.9, 0.8)
	picture.save_png("res://world/textures/splash_shapes.png")


## Softness is how much of each blob's radius fades out. Shapes are lit from the upper left.
func _draw_blobs(picture: Image, cell: Vector2i, blobs: Array[Vector3], softness: float, strength: float) -> void:
	for x in SPLASH_CELL:
		for y in SPLASH_CELL:
			var at := Vector2(x + 0.5, y + 0.5) / SPLASH_CELL * 2.0 - Vector2.ONE
			var clear := 1.0
			for blob in blobs:
				var out := at.distance_to(Vector2(blob.x, blob.y)) / blob.z
				clear *= 1.0 - (1.0 - smoothstep(1.0 - softness, 1.0, out)) * strength
			var light := clampf(0.65 - 0.5 * (at.x * 0.4 + at.y), 0.0, 1.0)
			var color := Color(0.70, 0.88, 0.94).lerp(Color.WHITE, light)
			color.a = 1.0 - clear
			picture.set_pixelv(cell * SPLASH_CELL + Vector2i(x, y), color)


## Curl noise swirls without ever bunching up, like air does. Working it out live needs six noise
## lookups for every bit of mist, so it is stored as a cube: 32 slices, eight across.
func _bake_curl_noise() -> void:
	var fields: Array[Array] = []
	for axis in 3:
		var noise := _noise(0.07, 2)
		noise.seed = 30 + axis
		fields.append(noise.get_seamless_image_3d(CURL_SIZE, CURL_SIZE, CURL_SIZE))
	var flow := PackedVector3Array()
	var fastest := 0.0
	for z in CURL_SIZE:
		for y in CURL_SIZE:
			for x in CURL_SIZE:
				var at := Vector3i(x, y, z)
				var swirl := Vector3(
					_slope(fields[2], at, Vector3i(0, 1, 0)) - _slope(fields[1], at, Vector3i(0, 0, 1)),
					_slope(fields[0], at, Vector3i(0, 0, 1)) - _slope(fields[2], at, Vector3i(1, 0, 0)),
					_slope(fields[1], at, Vector3i(1, 0, 0)) - _slope(fields[0], at, Vector3i(0, 1, 0)))
				flow.append(swirl)
				fastest = maxf(fastest, swirl.abs()[swirl.abs().max_axis_index()])
	var picture := Image.create_empty(CURL_SIZE * 8, CURL_SIZE * 4, false, Image.FORMAT_RGB8)
	for i in flow.size():
		var slice := i / (CURL_SIZE * CURL_SIZE)
		var stored := flow[i] / fastest * 0.5 + Vector3.ONE * 0.5
		picture.set_pixel(slice % 8 * CURL_SIZE + i % CURL_SIZE, slice / 8 * CURL_SIZE + i / CURL_SIZE % CURL_SIZE, Color(stored.x, stored.y, stored.z))
	picture.save_png("res://world/textures/curl_noise.png")


func _slope(field: Array, at: Vector3i, step: Vector3i) -> float:
	return _sample(field, at + step) - _sample(field, at - step)


func _sample(field: Array, at: Vector3i) -> float:
	return (field[posmod(at.z, CURL_SIZE)] as Image).get_pixel(posmod(at.x, CURL_SIZE), posmod(at.y, CURL_SIZE)).r
