extends RefCounted
## One lap written down as it happens, so a ghost can replay it. Can be saved to a file.

const Course := preload("res://race/race_course.gd")

const SECONDS_BETWEEN := 0.05
const FORMAT := 1
## Each moment is: x, z, heading, left paddle angle, right paddle angle.
const NUMBERS_PER_MOMENT := 5
const PADDLE_RESTING := 99.0

var lap_seconds := 0.0
var moments := PackedFloat32Array()


func count() -> int:
	return moments.size() / NUMBERS_PER_MOMENT


## Call every step. It only writes when the next moment is due.
func record(time: float, boat: Node3D) -> void:
	if time < count() * SECONDS_BETWEEN - 0.0001:
		return
	moments.append_array([
		boat.position.x, boat.position.z, boat.heading,
		boat.left.phase if boat.left.is_paddling else PADDLE_RESTING,
		boat.right.phase if boat.right.is_paddling else PADDLE_RESTING])


## Where the boat was at a time, blended between the two nearest moments.
func at(time: float) -> Dictionary:
	var exact := clampf(time / SECONDS_BETWEEN, 0.0, count() - 1)
	var from := int(exact) * NUMBERS_PER_MOMENT
	var to := mini(int(exact) + 1, count() - 1) * NUMBERS_PER_MOMENT
	var blend := exact - int(exact)
	return {
		position = Vector3(lerpf(moments[from], moments[to], blend), 0, lerpf(moments[from + 1], moments[to + 1], blend)),
		heading = lerp_angle(moments[from + 2], moments[to + 2], blend),
		left = _paddle(moments[from + 3], moments[to + 3], blend),
		right = _paddle(moments[from + 4], moments[to + 4], blend),
	}


func _paddle(from: float, to: float, blend: float) -> float:
	if from == PADDLE_RESTING or to == PADDLE_RESTING:
		return from
	return lerp_angle(from, to, blend)


func save_to(path: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return false
	return file.store_var({format = FORMAT, lap_seconds = lap_seconds, moments = moments})


## Returns false, changing nothing, if there is no usable recording there.
func load_from(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() < 8:
		return false
	var saved: Variant = file.get_var()
	if not saved is Dictionary or saved.get("format") != FORMAT or not saved.get("moments") is PackedFloat32Array or not saved.get("lap_seconds") is float:
		return false
	if saved.moments.is_empty() or saved.moments.size() % NUMBERS_PER_MOMENT != 0:
		return false
	lap_seconds = saved.lap_seconds
	moments = saved.moments
	return true


## Every version of the track gets its own file, so changing the track never erases or misuses an old best.
static func file_name() -> String:
	var track := str([Course.PATH, Course.HALF_WIDTH, Course.ROCKS, Course.LOGS, Course.REEDS])
	return "buoy_race_best_lap_%s.dat" % track.md5_text().left(8)
