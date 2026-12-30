extends SceneTree
## Run: godot --headless --path game --script res://tests/test_buoy_race.gd

const Boat := preload("res://boat/boat_movement.gd")
const Race := preload("res://race/buoy_race.gd")
const Course := preload("res://race/race_course.gd")
const Ground := preload("res://world/lake_ground_shape.gd")
const DELTA := 1.0 / 60.0

var failures := 0
var boat: Boat
var race: Race
var angles := [0.0, 0.0]


func _initialize() -> void:
	for track in Course.TRACKS + ([Course.LEARN_TO_ROW] as Array[GDScript]):
		check_track(Course.new(track))
	check("the first loop still uses its old best lap file", Race.Recording.file_name(Course.new(Course.TRACKS[0]).layout()) == "buoy_race_best_lap_9597a505.dat", 0.0)
	Course.chosen = 1
	set_up()
	var squeeze_seconds := drive(400.0, 1)
	check("a careful paddler gets round Tight squeeze", race.laps_done == 1, squeeze_seconds)
	tear_down()
	Course.chosen = 0
	Course.lesson = Course.LEARN_TO_ROW
	set_up()
	var lesson_seconds := drive(200.0, 1)
	check("a careful paddler finishes the lesson", race.is_finished() and race.crashes == 0, lesson_seconds)
	drive(5.0, 2)
	check("and stays finished", race.laps_done == 1 and race.is_finished(), race.laps_done)
	tear_down()
	check_prompts()
	Course.lesson = null
	check_racing()


func check_track(course: Course) -> void:
	print("%s: %.0f m" % [course.track.NAME, course.length])

	var shallowest := -99.0
	for buoys: PackedVector3Array in [course.left_buoys, course.right_buoys]:
		for at in buoys:
			shallowest = maxf(shallowest, Ground.height_at(at.x, at.z))
	check("the whole track is in deep water", shallowest < -0.5, shallowest)

	# Ropes run straight between buoys, so far apart buoys cut into the lane on a sharp corner.
	var cut := 0.0
	for buoys: PackedVector3Array in [course.left_buoys, course.right_buoys]:
		for i in buoys.size():
			var middle := (buoys[i] + buoys[(i + 1) % buoys.size()]) * 0.5
			var along := course.length * (i + 0.5) / buoys.size()
			cut = maxf(cut, course.half_width_at(along) - middle.distance_to(course.point_at(along)))
	check("ropes barely cut into the lane", cut < 1.0, cut)

	var tightest := 999.0
	for i in int(course.length):
		var turn := course.direction_at(i - 2.0).angle_to(course.direction_at(i + 2.0))
		tightest = minf(tightest, 4.0 / maxf(turn, 0.0001) / course.half_width_at(i))
	check("the ropes never cross inside a corner", tightest > 1.05, tightest)

	var closest := 999.0
	for i in course.left_buoys.size():
		for j in course.right_buoys.size():
			closest = minf(closest, course.left_buoys[i].distance_to(course.right_buoys[j]))
	var narrowest := 999.0
	for i in int(course.length):
		narrowest = minf(narrowest, course.half_width_at(i))
	check("the ropes never pinch together", closest > narrowest * 1.8, closest)

	# The last row of an online race waits 22 metres back, and its boats reach 2 metres farther.
	var room := 999.0
	for i in course.solid_a.size():
		if course.solid_radius[i] <= Course.ROPE_RADIUS:
			continue
		for back in range(0, 25 if course.track.LOOPS else 18):  # Lessons are never raced online.
			for share: float in [-0.6, 0.0, 0.6]:
				var spot := course.point_at(-back, share * course.half_width_at(0.0))
				room = minf(room, spot.distance_to(Geometry3D.get_closest_point_to_segment(spot, course.solid_a[i], course.solid_b[i])) - course.solid_radius[i])
	check("nothing solid is where boats line up", room > 0.7, room)


## Each turning prompt must come where the track really bends that way.
func check_prompts() -> void:
	var course := Course.new(Course.LEARN_TO_ROW)
	for step: Array in course.track.STEPS:
		if step[1] in ["left", "right"]:
			var bend := course.direction_at(step[0] + 16.0).signed_angle_to(course.direction_at(step[0]), Vector3.UP)
			check("at %d m, rowing on the %s suits the bend" % [step[0], step[1]], bend * (1.0 if step[1] == "left" else -1.0) > 0.15, bend)
	var display := preload("res://race/lesson_display.gd").new()
	set_up()
	display.race = race
	display.boat = boat
	race.progress = 40.0
	check("the lesson follows the boat", display._step_now()[0] == "left", 40.0)
	boat.left.is_paddling = true
	for i in 60 * 8:
		display._notice_stuck(DELTA)
	check("a stuck paddler is told to back up", display._step_now() == course.track.STUCK, 8.0)
	race.laps_done = 1
	check("finishing says well done", display._step_now() == course.track.DONE, 1.0)
	tear_down()
	display.free()


func check_racing() -> void:
	var course := Course.new()

	# A careful paddler gets round without touching anything.
	set_up()
	var seconds := drive(400.0, 1)
	check("a full lap can be finished", race.laps_done == 1, seconds)
	check("careful paddling avoids every crash", race.crashes == 0, race.crashes)
	check_recording()
	check("lap time is recorded", race.best_lap > 30.0 and is_equal_approx(race.best_lap, race.last_lap), race.best_lap)
	tear_down()

	# Rowing straight ahead forever hits the ropes but never escapes.
	var widest := 0.0
	for start in 8:
		set_up()
		boat.position = course.point_at(course.length * start / 8.0)
		boat.heading = course.heading_at(course.length * start / 8.0) + start
		race.restart()
		for i in 60 * 40:
			row(1.0, 1.0)
			race.step(DELTA)
			var flat := Vector3(boat.position.x, 0, boat.position.z)
			widest = maxf(widest, flat.distance_to(course.point_at(course.distance_along(flat))))
		tear_down()
	check("ropes keep the boat on the track", widest < course.track.HALF_WIDTH, widest)

	# Head-on into a rock.
	set_up()
	var rock := course.track.ROCKS[0] as Array
	boat.position = course.point_at(rock[0] * course.length - 6.0, rock[1])
	var to_rock := course.point_at(rock[0] * course.length, rock[1]) - boat.position
	boat.heading = atan2(-to_rock.x, -to_rock.z)
	boat.velocity = to_rock.normalized() * 4.0
	race.restart()
	for i in 180:
		row(0.0, 0.0)
		race.step(DELTA)
	check("a crash costs most of your speed", race.crashes == 1 and boat.velocity.length() < 1.2, boat.velocity.length())
	tear_down()

	# Rocking back and forth over the line must not count laps.
	set_up()
	for pass_number in 6:
		boat.position = course.point_at(3.0 if pass_number % 2 == 0 else -3.0)
		race.step(DELTA)
	check("crossing the line backward earns no laps", race.laps_done == 0, race.laps_done)
	tear_down()

	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func check_recording() -> void:
	var run: RefCounted = race.best_run
	check("the best lap is recorded from start to finish", absf(run.count() * run.SECONDS_BETWEEN - race.best_lap) < 0.2, run.count())
	var course := race.course
	var start: Vector3 = run.at(0.0).position
	var finish: Vector3 = run.at(run.lap_seconds).position
	check("the ghost starts and ends at the line", start.distance_to(course.point_at(0.0)) < 7.0 and finish.distance_to(course.point_at(0.0)) < 7.0, finish.distance_to(course.point_at(0.0)))
	var biggest_step := 0.0
	for i in int(run.lap_seconds * 60.0):
		biggest_step = maxf(biggest_step, run.at(i / 60.0).position.distance_to(run.at((i + 1) / 60.0).position))
	check("the ghost moves smoothly", biggest_step < 0.15, biggest_step)

	# A slower lap must not replace it, and a faster one must.
	race.lap_time = race.best_lap + 5.0
	race.progress = course.length * (race.laps_done + 1)
	race.step(DELTA)
	check("a slower lap keeps the old ghost", race.best_run == run and race.last_lap > race.best_lap, race.last_lap)
	race.lap_time = race.best_lap - 5.0
	race.progress = course.length * (race.laps_done + 1)
	race.step(DELTA)
	check("a faster lap replaces the ghost", race.best_run != run and race.best_lap == race.last_lap, race.best_lap)

	var folder := OS.get_cache_dir().path_join("buoy_race_test_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("lap.dat")
	var copy: RefCounted = run.get_script().new()
	check("a missing file loads nothing", not copy.load_from(path), 0.0)
	check("a lap survives saving and loading", run.save_to(path) and copy.load_from(path) and copy.moments == run.moments and copy.lap_seconds == run.lap_seconds, copy.count())
	var broken := FileAccess.open(path, FileAccess.WRITE)
	broken.store_var({format = 1, lap_seconds = 5.0, moments = PackedFloat32Array([1.0, 2.0])})
	broken.close()
	check("a damaged file is ignored", not run.get_script().new().load_from(path), 0.0)
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(folder)


func set_up() -> void:
	boat = Boat.new()
	race = Race.new()
	race.boat = boat
	race.begin()
	angles = [0.0, 0.0]


func tear_down() -> void:
	race.free()
	boat.free()


## Rolls each stick by an amount from 0 to 1, like a player would.
func row(left: float, right: float) -> void:
	var sticks := [Vector2.ZERO, Vector2.ZERO]
	for i in 2:
		var amount: float = [left, right][i]
		if amount > 0.0:
			angles[i] = wrapf(angles[i] + 0.9 * TAU * DELTA, -PI, PI)
			sticks[i] = Vector2(sin(angles[i]) * (-1.0 if i == 0 else 1.0), -cos(angles[i])) * lerpf(0.5, 1.0, amount)
	boat.step(DELTA, sticks[0], sticks[1], 0.0, 0.0)


## Aims for a point ahead, on the open side of the next obstacle. Returns the seconds taken.
func drive(limit: float, laps: int) -> float:
	var time := 0.0
	while time < limit and race.laps_done < laps:
		var here := race.course.distance_along(boat.position)
		var target := race.course.point_at(here + 6.0, open_side(here + 6.0))
		var to_target := target - boat.position
		var error := wrapf(atan2(-to_target.x, -to_target.z) - boat.heading - boat.turn_speed * 0.6, -PI, PI)
		row(0.0 if error > 0.08 else 1.0, 0.0 if error < -0.08 else 1.0)
		race.step(DELTA)
		time += DELTA
	return time


func open_side(distance: float) -> float:
	for list: Array in [race.course.track.ROCKS, race.course.track.LOGS, race.course.track.REEDS]:
		for thing: Array in list:
			var apart := wrapf(distance - thing[0] * race.course.length, -race.course.length * 0.5, race.course.length * 0.5)
			if absf(apart) < 7.0:
				return 3.4 if thing[1] <= 0.0 else -3.4
	return 0.0


func check(what: String, passed: bool, value: float) -> void:
	print("%s  %s (%.3f)" % ["ok  " if passed else "FAIL", what, value])
	if not passed:
		failures += 1
