extends RefCounted
## Turns a track's lists of numbers into its path, ropes, and solid obstacles.
## The tracks themselves are in race/tracks. To add one, copy a file there and add it to TRACKS.

const TRACKS: Array[GDScript] = [preload("res://race/tracks/first_loop.gd"), preload("res://race/tracks/tight_squeeze.gd")]
const ROPE_RADIUS := 0.15
const LOG_RADIUS := 0.35

## Which track the next race uses. Can be set when starting the game: -- track=2
static var chosen := _asked_for()

var track: GDScript
var curve := Curve3D.new()
var length := 0.0
var _width_marks: Array[Vector2] = []  ## Metres along the track, and half its width there.
var left_buoys := PackedVector3Array()
var right_buoys := PackedVector3Array()

## Solid things, each a line from a to b with a radius. A rock's line has no length.
var solid_a := PackedVector3Array()
var solid_b := PackedVector3Array()
var solid_radius := PackedFloat32Array()


func _init(which := chosen) -> void:
	track = TRACKS[which]
	var path: Array[Vector2] = track.PATH
	for i in path.size() + 1:
		var before := path[posmod(i - 1, path.size())]
		var here := path[i % path.size()]
		var after := path[(i + 1) % path.size()]
		var lean := (after - before) / 6.0
		curve.add_point(_flat(here), _flat(-lean), _flat(lean))
	length = curve.get_baked_length()
	for mark: Array in track.WIDTHS:
		_width_marks.append(Vector2(mark[0] * length, mark[1]))

	var count := roundi(length / track.BUOY_SPACING)
	for i in count:
		var half := half_width_at(length * i / count)
		left_buoys.append(point_at(length * i / count, -half))
		right_buoys.append(point_at(length * i / count, half))
	for buoys: PackedVector3Array in [left_buoys, right_buoys]:
		for i in count:
			_add_solid(buoys[i], buoys[(i + 1) % count], ROPE_RADIUS)
	for rock: Array in track.ROCKS:
		var at := point_at(rock[0] * length, rock[1])
		_add_solid(at, at, rock[2])
	for log: Array in track.LOGS:
		var ends := log_ends(log)
		_add_solid(ends[0], ends[1], LOG_RADIUS)


## Blends between the marks on either side. Tracks without marks are one width all round.
func half_width_at(distance: float) -> float:
	var at := fposmod(distance, length)
	for i in _width_marks.size():
		var from := _width_marks[i - 1]
		var to := _width_marks[i]
		if i == 0:
			from.x -= length
		if at <= to.x:
			return lerpf(from.y, to.y, smoothstep(from.x, to.x, at))
	if _width_marks.is_empty():
		return track.HALF_WIDTH
	var last := _width_marks[-1]
	return lerpf(last.y, _width_marks[0].y, smoothstep(last.x, _width_marks[0].x + length, at))


## Everything that affects lap times, so each version of each track can keep its own best.
func layout() -> Array:
	var parts := [track.PATH, track.HALF_WIDTH, track.ROCKS, track.LOGS, track.REEDS]
	if not track.WIDTHS.is_empty():
		parts.append_array([track.WIDTHS, track.BUOY_SPACING])
	return parts


static func _asked_for() -> int:
	for word in OS.get_cmdline_user_args():
		if word.begins_with("track="):
			return clampi(int(word.trim_prefix("track=")) - 1, 0, TRACKS.size() - 1)
	return 0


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
	for patch: Array in track.REEDS:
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
