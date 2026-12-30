extends MeshInstance3D
## Placeholder rowboat, built along smooth curves. Replace with a real model later.

const Shapes := preload("res://world/shape_builder.gd")
const Looks := preload("res://world/surface_looks.gd")

## How wide each half of the boat is at the rim, from bow to stern. The shape curves smoothly between these.
const HALF_WIDTHS := [0.0, 0.45, 0.62, 0.62, 0.5]
const Z_STEPS := [-2.0, -1.3, -0.4, 0.8, 1.6]
const BOW := -2.0
const STERN := 1.6
const PIECES := 20  ## From bow to stern. More is smoother.

const HULL_BOTTOM := -0.1
const FLOOR := 0.16  ## Above the highest wave, so water never shows inside.
const RIM := 0.34
const THICKNESS := 0.035
const PLANKS := 3  ## On each side.
const OARLOCK := Vector3(0.62, 0.375, -0.65)

const WOOD := Color("b5814e")
const FLOOR_WOOD := Color("8a5c36")
const RIM_WOOD := Color("e3c08a")
const SEAT_WOOD := Color("cf9d63")
const METAL := Color("4d5358")

static var _built := {}  # One mesh for each paint color, shared by every boat that wears it.


func _ready() -> void:
	if mesh == null:
		paint(WOOD)


## Colors the outside planks and the rim, so racers can tell boats apart from any side.
## The inside stays bare wood.
func paint(color: Color) -> void:
	if not _built.has(color):
		_built[color] = _build(color)
	mesh = _built[color]


static func _build(color: Color) -> ArrayMesh:
	var shapes := Shapes.new()
	var rim := RIM_WOOD if color == WOOD else color.lightened(0.15)
	for side: float in [-1.0, 1.0]:
		_add_planks(shapes, side, color)
		_add_inside(shapes, side)
		_add_rim(shapes, side, rim)
		_add_oarlock(shapes, side)
	_add_floor(shapes)
	_add_stern(shapes, color, rim)
	_add_bow(shapes, rim)
	for z: float in [-1.0, 0.55]:
		_add_seat(shapes, z)
	return shapes.finish(Looks.tinted(Looks.wood(Color.WHITE)))


static func _z(piece: int) -> float:
	return lerpf(BOW, STERN, float(piece) / PIECES)


static func _half_width(z: float) -> float:
	var i := 0
	while i < Z_STEPS.size() - 2 and z > Z_STEPS[i + 1]:
		i += 1
	var before := maxi(i - 1, 0)
	var after := mini(i + 2, Z_STEPS.size() - 1)
	return maxf(cubic_interpolate_in_time(HALF_WIDTHS[i], HALF_WIDTHS[i + 1], HALF_WIDTHS[before], HALF_WIDTHS[after],
		(z - Z_STEPS[i]) / (Z_STEPS[i + 1] - Z_STEPS[i]), Z_STEPS[i + 1] - Z_STEPS[i],
		Z_STEPS[before] - Z_STEPS[i], Z_STEPS[after] - Z_STEPS[i]), 0.0)


## The rim sweeps up toward the bow, and a little at the stern.
static func _rim_height(z: float) -> float:
	return RIM + 0.14 * pow(smoothstep(-0.7, -2.3, z) / smoothstep(-0.7, -2.3, BOW), 1.3) + 0.03 * smoothstep(0.8, STERN, z)


## How far out the side is at some height. It leans outward and bulges slightly.
static func _side(z: float, y: float) -> float:
	var up := clampf((y - HULL_BOTTOM) / (_rim_height(z) - HULL_BOTTOM), 0.0, 1.0)
	var width := _half_width(z)
	return width * (lerpf(0.65, 1.0, up) + 0.07 * sin(up * PI))


static func _inside(z: float, y: float) -> float:
	return maxf(_side(z, y) - THICKNESS, 0.0)


## Overlapping planks, each lapping over the top of the one below.
static func _add_planks(shapes: Shapes, side: float, color: Color) -> void:
	const LAP := 0.016
	for plank in PLANKS:
		var face: Array[PackedVector3Array] = []
		var lip: Array[PackedVector3Array] = []
		for piece in PIECES + 1:
			var z := _z(piece)
			var low := lerpf(HULL_BOTTOM, _rim_height(z), float(plank) / PLANKS)
			var high := lerpf(HULL_BOTTOM, _rim_height(z), float(plank + 1) / PLANKS)
			var outer := Vector3(side * (_side(z, low) + LAP), low, z)
			face.append(PackedVector3Array([outer, Vector3(side * _side(z, high), high, z)]))
			lip.append(PackedVector3Array([outer, Vector3(side * _side(z, low), low, z)]))
		var tint := Shapes.shaded(color, [0.86, 1.0, 0.94][plank % 3])
		# Darker toward the water, where the wood stays wet.
		shapes.add_sheet(face, func(point: Vector3) -> Color: return Shapes.shaded(tint, lerpf(0.55, 1.0, smoothstep(-0.02, 0.16, point.y))), Vector3(side, 0, 0))
		shapes.add_sheet(lip, Shapes.shaded(tint, 0.45), Vector3.DOWN)


static func _add_inside(shapes: Shapes, side: float) -> void:
	var rows: Array[PackedVector3Array] = []
	for piece in PIECES + 1:
		var z := _z(piece)
		var row := PackedVector3Array()
		for step in 4:
			var y := lerpf(FLOOR, _rim_height(z), step / 3.0)
			row.append(Vector3(side * _inside(z, y), y, z))
		rows.append(row)
	shapes.add_sheet(rows, func(point: Vector3) -> Color: return Shapes.shaded(WOOD, lerpf(0.62, 1.0, smoothstep(FLOOR, RIM, point.y))), Vector3(-side, 0, 0))
	# Ribs, which stop short of the rim.
	for z: float in [-1.35, -0.3, 0.2, 1.1]:
		var foot := Vector3(side * _inside(z, FLOOR), FLOOR, z)
		var top := Vector3(side * _inside(z, RIM), RIM - 0.01, z)
		shapes.add_bar(foot, top, 0.04, Shapes.shaded(SEAT_WOOD, 0.85))


## A chunky rail with soft edges along the top of each side.
static func _add_rim(shapes: Shapes, side: float, color: Color) -> void:
	const INNER := -0.045
	const OUTER := 0.05
	const TALL := 0.04
	const SOFT := 0.011
	var outline: Array[Vector2] = [
		Vector2(INNER, SOFT), Vector2(INNER, TALL - SOFT), Vector2(INNER + SOFT, TALL), Vector2(OUTER - SOFT, TALL),
		Vector2(OUTER, TALL - SOFT), Vector2(OUTER, SOFT), Vector2(OUTER - SOFT, 0), Vector2(INNER + SOFT, 0), Vector2(INNER, SOFT)]
	var rows: Array[PackedVector3Array] = []
	for piece in PIECES + 1:
		var z := _z(piece)
		var row := PackedVector3Array()
		for at in outline:
			row.append(Vector3(side * maxf(_half_width(z) + at.x, 0.0), _rim_height(z) + at.y, z))
		rows.append(row)
	shapes.add_sheet(rows, color)


## Two prongs that the oar swings between.
static func _add_oarlock(shapes: Shapes, side: float) -> void:
	var at := OARLOCK * Vector3(side, 1, 1)
	shapes.add_box(Vector3(0.05, 0.016, 0.17), at + Vector3(0, 0.008, 0), METAL, 0.005)
	for end: float in [-0.056, 0.056]:
		shapes.add_bar(at + Vector3(0, 0, end), at + Vector3(0, 0.095, end * 1.15), 0.02, METAL)


## Boards that run straight from bow to stern, with dark gaps between.
static func _add_floor(shapes: Shapes) -> void:
	const BOARD := 0.2
	const GAP := 0.005
	const RAISED := 0.012
	var under: Array[PackedVector3Array] = []
	var bottom: Array[PackedVector3Array] = []
	for piece in PIECES + 1:
		var z := _z(piece)
		var edge := _inside(z, FLOOR)
		under.append(PackedVector3Array([Vector3(-edge, FLOOR, z), Vector3(edge, FLOOR, z)]))
		var keel := _side(z, HULL_BOTTOM) + 0.016
		bottom.append(PackedVector3Array([Vector3(-keel, HULL_BOTTOM, z), Vector3(keel, HULL_BOTTOM, z)]))
	shapes.add_sheet(under, Shapes.shaded(FLOOR_WOOD, 0.35), Vector3.UP)
	shapes.add_sheet(bottom, Shapes.shaded(WOOD, 0.45), Vector3.DOWN)
	var tints := [0.9, 1.04, 0.95, 1.08, 0.88]
	for board in 5:
		var left := (board - 2.5) * BOARD + GAP
		var right := (board - 1.5) * BOARD - GAP
		var rows: Array[PackedVector3Array] = []
		for piece in PIECES + 1:
			var z := _z(piece)
			var edge := _inside(z, FLOOR + RAISED)
			var row := PackedVector3Array()
			for step in 3:
				row.append(Vector3(clampf(lerpf(left, right, step / 2.0), -edge, edge), FLOOR + RAISED, z))
			rows.append(row)
		shapes.add_sheet(rows, func(point: Vector3) -> Color:
			var from_side := _inside(point.z, FLOOR) - absf(point.x)
			return Shapes.shaded(FLOOR_WOOD, tints[board] * lerpf(0.6, 1.0, smoothstep(0.0, 0.3, from_side))), Vector3.UP)


static func _add_stern(shapes: Shapes, color: Color, rim: Color) -> void:
	var top := _rim_height(STERN)
	for is_inside: bool in [false, true]:
		var z := STERN - (THICKNESS if is_inside else 0.0)
		var low := FLOOR if is_inside else HULL_BOTTOM
		var rows: Array[PackedVector3Array] = []
		for step in 5:
			var row := PackedVector3Array()
			for up in 4:
				var y := lerpf(low, top, up / 3.0)
				row.append(Vector3((step / 2.0 - 1.0) * (_side(z, y) + (0.0 if is_inside else 0.004)), y, z))
			rows.append(row)
		var wood := WOOD if is_inside else color
		shapes.add_sheet(rows, func(point: Vector3) -> Color: return Shapes.shaded(wood, lerpf(0.55, 1.0, smoothstep(low + 0.05, low + 0.25, point.y))),
			Vector3.FORWARD if is_inside else Vector3.BACK)
	shapes.add_box(Vector3(2.0 * _half_width(STERN) + 0.13, 0.05, 0.095), Vector3(0, top + 0.022, STERN - 0.012), rim, 0.013)


## The post at the front, and the little deck behind it.
static func _add_bow(shapes: Shapes, rim: Color) -> void:
	var top := _rim_height(BOW)
	shapes.add_box(Vector3(0.08, top - HULL_BOTTOM + 0.09, 0.09), Vector3(0, (top + HULL_BOTTOM) * 0.5 + 0.03, BOW - 0.01), rim, 0.018)
	var rows: Array[PackedVector3Array] = []
	for step in 4:
		var z := lerpf(BOW, BOW + 0.3, step / 3.0)
		rows.append(PackedVector3Array([Vector3(-_half_width(z), _rim_height(z) + 0.02, z), Vector3(_half_width(z), _rim_height(z) + 0.02, z)]))
	shapes.add_sheet(rows, SEAT_WOOD, Vector3.UP)
	var back := BOW + 0.3
	shapes.add_bar(Vector3(-_half_width(back), _rim_height(back) + 0.008, back), Vector3(_half_width(back), _rim_height(back) + 0.008, back), 0.032, SEAT_WOOD)


## A thick board cut to fit snugly between the sides.
static func _add_seat(shapes: Shapes, middle: float) -> void:
	const TOP := 0.26
	const THICK := 0.042
	const SOFT := 0.011
	const DEEP := 0.14  # From the middle to an edge.
	var outline: Array[Vector2] = [
		Vector2(-DEEP, TOP - SOFT), Vector2(-DEEP + SOFT, TOP), Vector2(DEEP - SOFT, TOP), Vector2(DEEP, TOP - SOFT),
		Vector2(DEEP, TOP - THICK + SOFT), Vector2(DEEP - SOFT, TOP - THICK), Vector2(-DEEP + SOFT, TOP - THICK), Vector2(-DEEP, TOP - THICK + SOFT), Vector2(-DEEP, TOP - SOFT)]
	var rows: Array[PackedVector3Array] = []
	for step in 5:
		var row := PackedVector3Array()
		for at in outline:
			var z := middle + at.x
			row.append(Vector3((step / 2.0 - 1.0) * (_inside(z, TOP) + 0.01), at.y, z))
		rows.append(row)
	shapes.add_sheet(rows, SEAT_WOOD)
