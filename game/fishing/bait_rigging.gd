extends RefCounted
## Putting the bait on by tracing a path. Hold the right trigger to work the thread, let go when done.
## Each lure has its own path. It never changes, so it can be learned by heart.
##
## With the guide showing, the best possible work is 50%. Hide it and trace from memory for up to 100%.
## Anything above 50% is boosted bait.

const GUIDED_LIMIT := 0.5
const POINTS := 44
const SMALLEST_STEP := 0.04  ## Smaller wobbles are ignored.
const SHORTEST_TRAIL := 0.8
const FLAWLESS := 0.03  ## Average distance off the path that still counts as perfect. The stick's reach is 1.
const HOPELESS := 0.2

var lure := 0
var guide_on := true
var tip := Vector2.ZERO  ## Where the player's hand is.
var trail := PackedVector2Array()
var is_drawing := false
var is_graded := false
var was_blind := false  ## Whether the latest trail was drawn without the guide.
var accuracy := 0.0  ## How closely the trail followed the path, from 0 to 1.

var _was_pinched := true  ## A trigger still held from before does not start a trail.


func choose(which: int) -> void:
	lure = which
	clear()


func clear() -> void:
	trail.clear()
	is_drawing = false
	is_graded = false
	accuracy = 0.0
	_was_pinched = true


## What the bait is worth, from 0 to 1.
func execution() -> float:
	return accuracy * (1.0 if was_blind else GUIDED_LIMIT)


func can_see_path() -> bool:
	return guide_on or (is_graded and not is_drawing)


## Returns true when a trail has just been finished and graded.
func step(at: Vector2, trigger: float) -> bool:
	tip = at.limit_length(1.0)
	var pinched := trigger > (0.35 if _was_pinched else 0.5)
	var started := pinched and not _was_pinched
	_was_pinched = pinched
	if started:
		trail = PackedVector2Array([tip])
		is_drawing = true
		is_graded = false
		was_blind = not guide_on
	if not is_drawing:
		return false
	if trail[-1].distance_to(tip) >= SMALLEST_STEP:
		trail.append(tip)
	if pinched:
		return false
	is_drawing = false
	if length_of(trail) < SHORTEST_TRAIL:
		trail.clear()
		return false
	accuracy = grade(trail, path_of(lure))
	is_graded = true
	return true


## The paths, inside a circle of radius 1. Down is positive, like a stick.
static func path_of(which: int) -> PackedVector2Array:
	var path := PackedVector2Array()
	for i in 121:
		var along := i / 120.0
		match which:
			0:  # Winding the feather on: a spiral, inward.
				path.append(Vector2.from_angle(-PI * 0.5 + along * TAU * 2.0) * lerpf(0.92, 0.25, along))
			1:  # Tying the spinner: a figure of eight, lying down.
				path.append(Vector2(sin(along * TAU) * 0.88, -sin(along * TAU * 2.0) * 0.6))
			_:  # Threading the grub: a weave from top to bottom.
				path.append(Vector2(-cos(along * PI * 3.0) * 0.6, lerpf(-0.7, 0.7, along)))
	return path


## Matches the two lines up in order, so speed does not matter but shape and direction do.
static func grade(drawn: PackedVector2Array, path: PackedVector2Array) -> float:
	var a := resample(drawn)
	var b := resample(path)
	var row := PackedFloat32Array()
	row.resize(POINTS)
	for i in POINTS:
		var before := row.duplicate()
		for j in POINTS:
			var best := 0.0
			if i > 0 and j > 0:
				best = minf(before[j - 1], minf(before[j], row[j - 1]))
			elif i > 0:
				best = before[j]
			elif j > 0:
				best = row[j - 1]
			row[j] = best + a[i].distance_to(b[j])
	return 1.0 - smoothstep(FLAWLESS, HOPELESS, row[-1] / POINTS)


static func length_of(line: PackedVector2Array) -> float:
	var total := 0.0
	for i in line.size() - 1:
		total += line[i].distance_to(line[i + 1])
	return total


static func resample(line: PackedVector2Array) -> PackedVector2Array:
	var spacing := length_of(line) / (POINTS - 1)
	var even := PackedVector2Array([line[0]])
	var left := spacing
	for i in line.size() - 1:
		var from := line[i]
		while even.size() < POINTS and from.distance_to(line[i + 1]) >= left and left > 0.0:
			from = from.move_toward(line[i + 1], left)
			even.append(from)
			left = spacing
		left -= from.distance_to(line[i + 1])
	while even.size() < POINTS:
		even.append(line[-1])
	return even


## The distance from a point to the nearest part of a line.
static func distance_to_line(at: Vector2, line: PackedVector2Array) -> float:
	var nearest := INF
	for i in line.size() - 1:
		nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[i], line[i + 1])))
	return nearest
