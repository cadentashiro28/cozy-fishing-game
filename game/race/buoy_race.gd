extends Node
## Runs the race: laps, times, and what happens when the boat hits something.

const Course := preload("res://race/race_course.gd")
const Recording := preload("res://race/lap_recording.gd")
const Bumping := preload("res://boat/boat_bumping.gd")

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

## The other player's race, when two share the screen. They restart together and share the best lap.
var other: Node = null
## Metres right of the middle of the track where the boat waits.
var start_right := 0.0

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
	if not is_lesson() and saved.load_from(_save_path()):
		best_run = saved
		best_lap = saved.lap_seconds
	begin()


func begin() -> void:
	var start := course.point_at(-run_up, start_right)
	var facing := course.heading_at(-run_up)
	if start_right != 0.0:
		# The track bends here, so face each boat at its own half of the start line.
		var to_line := course.point_at(0.0, start_right) - start
		facing = atan2(-to_line.x, -to_line.z)
	boat.set_start(start, facing)
	restart()


func restart() -> void:
	lap_time = 0.0
	last_lap = 0.0
	laps_done = 0
	crashes = 0
	has_started = false
	progress = -run_up
	_grace_left = 0.0
	_share_best_lap()
	_this_run = Recording.new()
	_last_distance = course.distance_along(boat.position)


## Runs after the boat has moved, because this node is below it in the scene.
func _physics_process(delta: float) -> void:
	if _wants_restart(boat) or (other != null and _wants_restart(other.boat)):
		boat.return_to_start()
		restart()
		return
	var crashes_before := crashes
	var best_before := best_run
	step(delta)
	if crashes > crashes_before:
		boat.get_node("Sounds").crash()
	if best_run != best_before and not is_lesson() and not best_run.save_to(_save_path()):
		push_warning("The best lap could not be saved.")


func _wants_restart(which: Node3D) -> bool:
	return which.can_restart and which.get_node("ControllerInput").reset_pressed


## Only between laps, so a ghost never jumps in the middle of one.
func _share_best_lap() -> void:
	if other != null and other.best_run != null and (best_run == null or other.best_lap < best_lap):
		best_run = other.best_run
		best_lap = other.best_lap


func _save_path() -> String:
	return save_folder.path_join(Recording.file_name(course.layout()))


## Pure race rules, so tests can run them without a scene.
func step(delta: float) -> void:
	_grace_left -= delta
	_collide(delta)
	if course.is_in_reeds(boat.position):
		boat.velocity *= exp(-reed_drag * delta)
	_count_laps(delta)


## Only a track that does not loop is ever finished. A lap race ends when the players say so.
func is_finished() -> bool:
	return not course.track.LOOPS and laps_done > 0


func is_lesson() -> bool:
	return "STEPS" in course.track


func _count_laps(delta: float) -> void:
	if is_finished():
		return
	if has_started:
		lap_time += delta
	var distance := course.distance_along(boat.position)
	# Going backward subtracts, so crossing the line back and forth never counts as a lap.
	var moved := distance - _last_distance
	progress += wrapf(moved, -course.length * 0.5, course.length * 0.5) if course.track.LOOPS else moved
	_last_distance = distance
	if not has_started and progress >= 0.0:
		has_started = true
	elif has_started and progress >= course.length * (laps_done + 1):
		laps_done += 1
		last_lap = lap_time
		_share_best_lap()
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
		var reach := a.distance_to(b) * 0.5 + radius + Bumping.HULL_REACH
		var middle := (a + b) * 0.5
		if absf(middle.x - boat.position.x) > reach or absf(middle.z - boat.position.z) > reach:
			continue
		for circle in Bumping.HULL:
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
