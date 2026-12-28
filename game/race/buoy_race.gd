extends Node
## Runs the race: laps, times, and what happens when the boat hits something.

const Course := preload("res://race/race_course.gd")
const Recording := preload("res://race/lap_recording.gd")

## The hull as circles: metres in front of the boat's middle, radius.
const HULL: Array[Vector2] = [Vector2(1.6, 0.35), Vector2(0.6, 0.6), Vector2(-0.5, 0.62), Vector2(-1.2, 0.55)]
const HULL_REACH := 2.0

@export var boat: Node3D
## Speed left after a crash. 0.3 means losing 70%.
@export var speed_kept_after_crash := 0.3
## After a crash, seconds before another one can take speed again.
@export var crash_grace_seconds := 1.0
## Slowing while rubbing along a rope or rock.
@export var scrape_drag := 1.0
## Slowing while pushing through reeds.
@export var reed_drag := 0.7
## How far behind the start line the boat waits, in metres.
@export var run_up := 16.0
## Where the best lap is kept between sessions.
@export var save_folder := "user://"

var course := Course.new()
var lap_time := 0.0
var last_lap := 0.0
var best_lap := 0.0
var laps_done := 0
var crashes := 0
var has_started := false
## Metres since the start line. Negative before the first crossing.
var progress := 0.0
## The best lap so far, which the ghost replays. Null until there is one.
var best_run: Recording

var _last_distance := 0.0
var _grace_left := 0.0
var _this_run := Recording.new()


func _ready() -> void:
	var saved := Recording.new()
	if saved.load_from(_save_path()):
		best_run = saved
		best_lap = saved.lap_seconds
	begin()


func begin() -> void:
	boat.set_start(course.point_at(-run_up), course.heading_at(-run_up))
	restart()


func restart() -> void:
	lap_time = 0.0
	last_lap = 0.0
	laps_done = 0
	crashes = 0
	has_started = false
	progress = -run_up
	_grace_left = 0.0
	_this_run = Recording.new()
	_last_distance = course.distance_along(boat.position)


## Runs after the boat has moved, because this node is below it in the scene.
func _physics_process(delta: float) -> void:
	if boat.get_node("ControllerInput").reset_pressed:
		restart()
		return
	var crashes_before := crashes
	var best_before := best_run
	step(delta)
	if crashes > crashes_before:
		boat.get_node("Sounds").crash()
	if best_run != best_before and not best_run.save_to(_save_path()):
		push_warning("The best lap could not be saved.")


func _save_path() -> String:
	return save_folder.path_join(Recording.file_name())


## Pure race rules, so tests can run them without a scene.
func step(delta: float) -> void:
	_grace_left -= delta
	_collide(delta)
	if course.is_in_reeds(boat.position):
		boat.velocity *= exp(-reed_drag * delta)
	_count_laps(delta)


func _count_laps(delta: float) -> void:
	if has_started:
		lap_time += delta
	var distance := course.distance_along(boat.position)
	# Going backward subtracts, so crossing the line back and forth never counts as a lap.
	progress += wrapf(distance - _last_distance, -course.length * 0.5, course.length * 0.5)
	_last_distance = distance
	if not has_started and progress >= 0.0:
		has_started = true
	elif has_started and progress >= course.length * (laps_done + 1):
		laps_done += 1
		last_lap = lap_time
		if best_run == null or last_lap < best_lap:
			best_lap = last_lap
			_this_run.lap_seconds = last_lap
			best_run = _this_run
		_this_run = Recording.new()
		lap_time = 0.0
	if has_started:
		_this_run.record(lap_time, boat)


func _collide(delta: float) -> void:
	var touching := false
	var hardest := 0.0
	for i in course.solid_a.size():
		var a := course.solid_a[i]
		var b := course.solid_b[i]
		var radius := course.solid_radius[i]
		var reach := a.distance_to(b) * 0.5 + radius + HULL_REACH
		var middle := (a + b) * 0.5
		if absf(middle.x - boat.position.x) > reach or absf(middle.z - boat.position.z) > reach:
			continue
		for circle in HULL:
			var arm := Vector3(-sin(boat.heading), 0, -cos(boat.heading)) * circle.x
			var spot := Vector3(boat.position.x, 0, boat.position.z) + arm
			var away := spot - Geometry3D.get_closest_point_to_segment(spot, a, b)
			var gap := away.length()
			var overlap := radius + circle.y - gap
			if overlap <= 0.0 or gap < 0.001:
				continue
			touching = true
			var out := away / gap
			boat.position += out * overlap
			var impact: float = -boat.velocity.dot(out)
			if impact > 0.0:
				hardest = maxf(hardest, impact)
				boat.velocity += out * impact * 1.2
				boat.turn_speed += arm.cross(out).y * impact * 0.15  # Swings the bow away, so the boat never gets stuck.
	if not touching:
		return
	if hardest > 0.2 and _grace_left <= 0.0:
		boat.velocity *= speed_kept_after_crash
		crashes += 1
		_grace_left = crash_grace_seconds
	else:
		boat.velocity *= exp(-scrape_drag * delta)
