extends RefCounted
## Turns a track's lists of numbers into its path, ropes, and solid obstacles.
## The tracks themselves are in race/tracks. To add one, copy a file there and add it to TRACKS.
## Lessons, in race/lessons, work the same way but run from a start to a finish.

const TRACKS: Array[GDScript] = [preload("res://race/tracks/first_loop.gd"), preload("res://race/tracks/tight_squeeze.gd")]
const LEARN_TO_ROW := preload("res://race/lessons/learn_to_row.gd")
const ROPE_RADIUS := 0.15
const LOG_RADIUS := 0.35

## Metres of roped water behind the start line and past the finish, on a track that does not loop.
const BEFORE_START := 22.0
const AFTER_FINISH := 14.0

## Which track the next race uses. Can be set when starting the game: -- track=2
static var chosen := _asked_for()
## Played instead of the chosen track, unless it is null. Can be started with: -- lesson
static var lesson: GDScript = LEARN_TO_ROW if "lesson" in OS.get_cmdline_user_args() else null

var track: GDScript
var curve := Curve3D.new()
var length := 0.0  ## Metres in one lap, or from start to finish.
var _width_marks: Array[Vector2] = []  ## Metres along the track, and half its width there.
var left_buoys := PackedVector3Array()
var right_buoys := PackedVector3Array()

## Solid things, each a line from a to b with a radius. A rock's line has no length.
## Closed loops of rope, one buoy to the next.
var ropes: Array[PackedVector3Array] = []

var solid_a := PackedVector3Array()
var solid_b := PackedVector3Array()
var solid_radius := PackedFloat32Array()


func _init(which: GDScript = null) -> void:
	track = which if which != null else lesson if lesson != null else TRACKS[chosen]
	var path: Array[Vector2] = track.PATH
	var last := path.size() - 1
	for i in path.size() + (1 if track.LOOPS else 0):
		var before := path[posmod(i - 1, path.size()) if track.LOOPS else maxi(i - 1, 0)]
		var here := path[i % path.size()]
		var after := path[(i + 1) % path.size() if track.LOOPS else mini(i + 1, last)]
		var lean := (after - before) / 6.0
		curve.add_point(_flat(here), _flat(-lean), _flat(lean))
	length = curve.get_baked_length()
	if not track.LOOPS:
		length -= BEFORE_START + AFTER_FINISH
	for mark: Array in track.WIDTHS:
		_width_marks.append(Vector2(mark[0] * length, mark[1]))

	if track.LOOPS:
		_place_buoys(0.0, length, roundi(length / track.BUOY_SPACING))
		ropes = [left_buoys, right_buoys]
	else:
		var whole := curve.get_baked_length()
		var spaces := roundi(whole / track.BUOY_SPACING)
		_place_buoys(-BEFORE_START, whole * (spaces + 1) / spaces, spaces + 1)
		var back := right_buoys.duplicate()
		back.reverse()
		ropes = [left_buoys + back]  # One rope all the way round, closing both ends.
	for rope in ropes:
		for i in rope.size():
			_add_solid(rope[i], rope[(i + 1) % rope.size()], ROPE_RADIUS)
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


func _place_buoys(from: float, metres: float, count: int) -> void:
	for i in count:
		var at := from + metres * i / count
		left_buoys.append(point_at(at, -half_width_at(at)))
		right_buoys.append(point_at(at, half_width_at(at)))


## Metres along the curve. A loop wraps round, and other tracks stop at their ends.
func _on_curve(distance: float) -> float:
	return fposmod(distance, length) if track.LOOPS else clampf(distance + BEFORE_START, 0.0, curve.get_baked_length())


func point_at(distance: float, right := 0.0) -> Vector3:
	return curve.sample_baked(_on_curve(distance)) + direction_at(distance).cross(Vector3.UP) * right


func direction_at(distance: float) -> Vector3:
	return (curve.sample_baked(_on_curve(distance + 0.5)) - curve.sample_baked(_on_curve(distance - 0.5))).normalized()


func distance_along(point: Vector3) -> float:
	return curve.get_closest_offset(Vector3(point.x, 0, point.z)) - (0.0 if track.LOOPS else BEFORE_START)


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
