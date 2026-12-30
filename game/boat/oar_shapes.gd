extends RefCounted
## Builds the oars and the sweep paddle: a round turned shaft with painted blades.
## The oar has a spoon blade, the classic "Macon" rowing shape. The sweep paddle has slanted
## touring blades, like a kayak paddle.

const Shapes := preload("res://world/shape_builder.gd")
const Looks := preload("res://world/surface_looks.gd")
const WOOD := Color("a9713f")
const LEATHER := Color("5e3b26")
const PAINT := Color("d9583b")
const TIP_PAINT := Color("f4ead2")
const ROUNDNESS := 16  ## Sides around the shaft and handle.

## Each blade's outline from neck to tip: how far along, its upper edge, its lower edge. In metres.
const SPOON: Array[Vector3] = [
	Vector3(0.0, 0.021, 0.021), Vector3(0.06, 0.026, 0.026), Vector3(0.14, 0.044, 0.044), Vector3(0.24, 0.066, 0.066),
	Vector3(0.36, 0.083, 0.083), Vector3(0.46, 0.091, 0.091), Vector3(0.54, 0.092, 0.092), Vector3(0.59, 0.086, 0.086),
	Vector3(0.615, 0.072, 0.072), Vector3(0.628, 0.045, 0.045), Vector3(0.632, 0.0, 0.0)]
const TOURING: Array[Vector3] = [
	Vector3(0.0, 0.02, 0.02), Vector3(0.05, 0.034, 0.026), Vector3(0.12, 0.066, 0.045), Vector3(0.21, 0.09, 0.068),
	Vector3(0.31, 0.097, 0.083), Vector3(0.4, 0.092, 0.084), Vector3(0.46, 0.078, 0.07), Vector3(0.495, 0.058, 0.044),
	Vector3(0.515, 0.034, 0.012), Vector3(0.522, 0.012, -0.012)]
const BLADE_THICKNESS := 0.018
const SPOON_BEND := 0.045  ## How far the tip curls, like a shallow spoon.
const TIP_LENGTH := 0.11  ## The part painted in the second color.

static var _oar: ArrayMesh
static var _sweep: ArrayMesh
static var _glow: ArrayMesh


## Lies along X with the blade at the far end. X = 0 is where it rests on the boat.
static func oar(blade_middle: float) -> ArrayMesh:
	if _oar == null:
		var shapes := Shapes.new()
		var neck := blade_middle - 0.32
		_add_grip(shapes, -0.46)
		shapes.add_round([Vector2(-0.29, 0.022), Vector2(-0.2, 0.028), Vector2(0.7, 0.028), Vector2(neck, 0.021)], ROUNDNESS, WOOD)
		_add_wrap(shapes, 0.0, 0.2)
		_oar = shapes.finish(Looks.tinted(Looks.wood(Color.WHITE, Vector2(1.5, 3.0))))
		_add_blade(shapes, SPOON, Transform3D(Basis(), Vector3(neck, 0, 0)), SPOON_BEND)
		shapes.finish(Looks.tinted(Looks.plain(Color.WHITE)), _oar)
	return _oar


## Lies along X with a blade at each end, standing on edge.
static func sweep(reach: float) -> ArrayMesh:
	if _sweep == null:
		var shapes := Shapes.new()
		var neck := reach - 0.26
		shapes.add_round([Vector2(-neck, 0.02), Vector2(-0.7, 0.026), Vector2(0.7, 0.026), Vector2(neck, 0.02)], ROUNDNESS, WOOD)
		for side: float in [-1.0, 1.0]:
			_add_wrap(shapes, side * 0.38, 0.16)
		_sweep = shapes.finish(Looks.tinted(Looks.wood(Color.WHITE, Vector2(1.5, 3.0))))
		for side: float in [-1.0, 1.0]:
			var toward := Vector3(side, 0, 0)
			# Turned so the longer edge is on top at both ends.
			_add_blade(shapes, TOURING, Transform3D(Basis(toward, Vector3.DOWN.cross(toward), Vector3.DOWN), toward * neck), 0.02)
		shapes.finish(Looks.tinted(Looks.plain(Color.WHITE)), _sweep)
	return _sweep


## A thin sleeve over the shaft and handle, for light to run along.
static func pulse_sleeve(blade_middle: float) -> ArrayMesh:
	if _glow == null:
		var shapes := Shapes.new()
		shapes.add_round([Vector2(-0.465, 0.0), Vector2(-0.46, 0.022), Vector2(-0.435, 0.029), Vector2(-0.34, 0.028), Vector2(-0.29, 0.026),
			Vector2(-0.2, 0.031), Vector2(-0.12, 0.031), Vector2(-0.1, 0.036), Vector2(0.1, 0.036), Vector2(0.12, 0.031), Vector2(0.7, 0.031),
			Vector2(blade_middle - 0.32, 0.024)], ROUNDNESS, Color.WHITE)
		_glow = shapes.finish(null)
	return _glow


## A handle that swells gently to fill the palm, with a rounded end.
static func _add_grip(shapes: Shapes, end: float) -> void:
	shapes.add_round([Vector2(end, 0.0), Vector2(end + 0.003, 0.012), Vector2(end + 0.012, 0.021), Vector2(end + 0.026, 0.025),
		Vector2(end + 0.07, 0.026), Vector2(end + 0.12, 0.024), Vector2(-0.29, 0.022)], ROUNDNESS, WOOD.lightened(0.14))


static func _add_wrap(shapes: Shapes, middle: float, length: float) -> void:
	var half := length * 0.5
	shapes.add_round([Vector2(middle - half, 0.027), Vector2(middle - half + 0.006, 0.033), Vector2(middle + half - 0.006, 0.033),
		Vector2(middle + half, 0.027)], ROUNDNESS, LEATHER)


## Skins an outline: a thin blade with a rib down the middle that fades out toward the tip.
static func _add_blade(shapes: Shapes, outline: Array[Vector3], at: Transform3D, bend: float) -> void:
	const AROUND := 20
	var length := outline[-1].x
	var stripe := length - TIP_LENGTH
	# Two rows at the stripe keep its edge crisp.
	var steps: Array[float] = [stripe - 0.001, stripe + 0.001]
	for point in outline:
		steps.append(point.x)
	steps.sort()
	var rows: Array[PackedVector3Array] = []
	for along in steps:
		var edges := _edges(outline, along)
		var middle := (edges.x - edges.y) * 0.5
		var half := (edges.x + edges.y) * 0.5
		var rib := 0.02 * (1.0 - smoothstep(0.0, length * 0.75, along))
		var row := PackedVector3Array()
		for i in AROUND + 1:
			var angle := TAU * (i % AROUND) / AROUND
			var out := cos(angle)
			var thick := sin(angle) * minf(BLADE_THICKNESS * 0.5, half) + signf(sin(angle)) * rib * exp(-pow(out * half / 0.016, 2.0))
			var curl := bend * pow(along / length, 2.0) + bend * 0.25 * out * out * smoothstep(0.1, 0.5, along / length)
			row.append(Vector3(along, thick + curl, middle * -1.0 + out * half))
		rows.append(row)
	shapes.place = at
	shapes.add_sheet(rows, func(point: Vector3) -> Color: return TIP_PAINT if point.x > stripe else PAINT)
	shapes.place = Transform3D.IDENTITY


static func _edges(outline: Array[Vector3], along: float) -> Vector2:
	for i in range(1, outline.size()):
		if along <= outline[i].x:
			var from := outline[i - 1]
			return Vector2(from.y, from.z).lerp(Vector2(outline[i].y, outline[i].z), inverse_lerp(from.x, outline[i].x, along))
	return Vector2(outline[-1].y, outline[-1].z)
