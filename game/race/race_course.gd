extends RefCounted
## Where the race course goes: its path, ropes, and obstacles. Edit the lists here to change the track.

const HALF_WIDTH := 6.5
const BUOY_SPACING := 6.0
const ROPE_RADIUS := 0.15

## The middle of the track as x, z. It loops, and the start line is at the first point.
const PATH: Array[Vector2] = [
	Vector2(8, 46), Vector2(14, 28), Vector2(34, 19), Vector2(60, 16), Vector2(72, -14), Vector2(60, -44),
	Vector2(30, -51), Vector2(8, -45), Vector2(-6, -52), Vector2(-18, -68), Vector2(-37, -78), Vector2(-60, -62), Vector2(-60, -34),
	Vector2(-50, -10), Vector2(-58, 18), Vector2(-46, 46), Vector2(-28, 65), Vector2(-9, 75), Vector2(6, 66),
]

## Each obstacle is: how far around the track (0 to 1), metres right of the middle, size.
## Rock and reed sizes are a radius. Log sizes are a length, followed by the angle across the track.
const ROCKS := [
	[0.09, -2.5, 1.1], [0.14, 3.0, 1.3], [0.31, 0.0, 1.2], [0.42, -3.4, 1.4], [0.455, 3.4, 1.4],
	[0.57, 2.2, 1.2], [0.68, 0.5, 1.0], [0.74, -3.0, 1.3], [0.775, 3.0, 1.3], [0.94, -2.8, 1.1],
]
const LOGS := [[0.20, -2.5, 4.5, 70.0], [0.37, 3.0, 4.5, 20.0], [0.62, -3.0, 4.0, 80.0], [0.88, 2.8, 4.5, 60.0]]
const REEDS := [[0.255, 3.8, 2.2], [0.51, -3.8, 2.4], [0.82, 3.6, 2.4]]
const LOG_RADIUS := 0.35

var curve := Curve3D.new()
var length := 0.0
var left_buoys := PackedVector3Array()
var right_buoys := PackedVector3Array()

## Solid things, each a line from a to b with a radius. A rock's line has no length.
var solid_a := PackedVector3Array()
var solid_b := PackedVector3Array()
var solid_radius := PackedFloat32Array()


func _init() -> void:
	for i in PATH.size() + 1:
		var before := PATH[posmod(i - 1, PATH.size())]
		var here := PATH[i % PATH.size()]
		var after := PATH[(i + 1) % PATH.size()]
		var lean := (after - before) / 6.0
		curve.add_point(_flat(here), _flat(-lean), _flat(lean))
	length = curve.get_baked_length()

	var count := roundi(length / BUOY_SPACING)
	for i in count:
		left_buoys.append(point_at(length * i / count, -HALF_WIDTH))
		right_buoys.append(point_at(length * i / count, HALF_WIDTH))
	for buoys: PackedVector3Array in [left_buoys, right_buoys]:
		for i in count:
			_add_solid(buoys[i], buoys[(i + 1) % count], ROPE_RADIUS)
	for rock: Array in ROCKS:
		var at := point_at(rock[0] * length, rock[1])
		_add_solid(at, at, rock[2])
	for log: Array in LOGS:
		var ends := log_ends(log)
		_add_solid(ends[0], ends[1], LOG_RADIUS)


func point_at(distance: float, right := 0.0) -> Vector3:
	return curve.sample_baked(fposmod(distance, length)) + direction_at(distance).cross(Vector3.UP) * right


func direction_at(distance: float) -> Vector3:
	return (curve.sample_baked(fposmod(distance + 0.5, length)) - curve.sample_baked(fposmod(distance - 0.5, length))).normalized()


func distance_along(point: Vector3) -> float:
	return curve.get_closest_offset(Vector3(point.x, 0, point.z))


## Heading that makes the boat face along the track.
func heading_at(distance: float) -> float:
	var ahead := direction_at(distance)
	return atan2(-ahead.x, -ahead.z)


func log_ends(log: Array) -> PackedVector3Array:
	var distance: float = log[0] * length
	var middle := point_at(distance, log[1])
	var half: Vector3 = direction_at(distance).rotated(Vector3.UP, deg_to_rad(log[3])) * log[2] * 0.5
	return PackedVector3Array([middle - half, middle + half])


func is_in_reeds(point: Vector3) -> bool:
	for patch: Array in REEDS:
		var away := point - point_at(patch[0] * length, patch[1])
		if Vector2(away.x, away.z).length() < patch[2]:
			return true
	return false


func _add_solid(a: Vector3, b: Vector3, radius: float) -> void:
	solid_a.append(a)
	solid_b.append(b)
	solid_radius.append(radius)


func _flat(point: Vector2) -> Vector3:
	return Vector3(point.x, 0, point.y)
