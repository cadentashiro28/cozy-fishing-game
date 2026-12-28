extends SceneTree
## Run: godot --headless --path game --script res://tests/test_paddling_feel.gd

const Boat := preload("res://boat/boat_movement.gd")
const Ground := preload("res://world/lake_ground_shape.gd")

var failures := 0


func _initialize() -> void:
	var cruise := paddle({}).speed as float
	check("sticks alone reach a comfortable speed", cruise > 2.3 and cruise < 3.8, cruise)
	var straight := paddle({})
	check("even paddling goes straight", absf(straight.heading) < 0.02, straight.heading)
	var alternating := paddle({right_offset = PI})
	check("alternating strokes also go roughly straight", absf(alternating.heading) < 0.35 and alternating.speed > 2.3, alternating.heading)
	check("left stroke turns right", paddle({right = false, seconds = 4.0}).heading < -0.3, paddle({right = false, seconds = 4.0}).heading)
	check("right stroke turns left", paddle({left = false, seconds = 4.0}).heading > 0.3, paddle({left = false, seconds = 4.0}).heading)
	check("rolling backward backs up", paddle({turns = -0.9}).speed < -1.5, paddle({turns = -0.9}).speed)

	var boosted := paddle({press = 0.0, release = PI}).speed as float
	check("timed boost is clearly faster", boosted > cruise * 1.3, boosted)
	var okay := paddle({press = 0.7, release = PI}).speed as float
	check("rough timing helps less than perfect", okay > cruise and okay < boosted, okay)
	for press in [-2.5, -1.5, 1.5, 2.5]:
		var missed := paddle({press = press, release = press + 1.0}).speed as float
		check("mistimed squeeze at %.1f never slows you" % press, missed >= cruise - 0.01, missed)
	var held := paddle({hold = true}).speed as float
	check("holding the triggers is not a boost", absf(held - cruise) < 0.15, held)

	var frantic := paddle({turns = 3.5}).speed as float
	check("frantic spinning is not faster", frantic < cruise, frantic)
	var slow := paddle({turns = 0.4}).speed as float
	check("lazy paddling still works", slow > 0.9, slow)
	var glide := paddle({then_rest = 4.0}).speed as float
	check("boat glides after paddling stops", glide > cruise * 0.35, glide / cruise)
	check("no input means no movement", absf(paddle({left = false, right = false}).speed) < 0.001, 0.0)

	for rate in [30, 120]:
		var speed := paddle({hz = rate}).speed as float
		check("feels the same at %d steps per second" % rate, absf(speed - cruise) < 0.2, speed)

	for degrees in range(0, 360, 30):
		var result := paddle({heading = deg_to_rad(degrees), seconds = 90.0, shore = true, press = 0.0, release = PI})
		check("boat stays afloat heading %d" % degrees, result.highest_ground < 0.1, result.highest_ground)

	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func paddle(options: Dictionary) -> Dictionary:
	var boat := Boat.new()
	var seconds: float = options.get("seconds", 30.0)
	var turns: float = options.get("turns", 0.9)
	var delta := 1.0 / float(options.get("hz", 60))
	var on_shore_test: bool = options.get("shore", false)
	boat.heading = options.get("heading", 0.0)
	var highest := -99.0
	var angle := -0.6
	var recent := 0.0
	var window := int(round(1.0 / absf(turns) / delta))
	var steps := int(seconds / delta)
	for i in steps:
		angle = wrapf(angle + turns * TAU * delta, -PI, PI)
		var right_angle: float = wrapf(angle + options.get("right_offset", 0.0), -PI, PI)
		boat.step(delta,
			stick(angle, -1.0) if options.get("left", true) else Vector2.ZERO,
			stick(right_angle, 1.0) if options.get("right", true) else Vector2.ZERO,
			trigger(angle, options), trigger(right_angle, options))
		if on_shore_test:
			highest = maxf(highest, Ground.height_at(boat.position.x, boat.position.z))
		else:
			boat.position = Vector3.ZERO  # Open water, so the shore cannot affect speed.
		if i >= steps - window:
			recent += boat.forward_speed() / window
	for i in int(options.get("then_rest", 0.0) / delta):
		boat.step(delta, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0)
		boat.position = Vector3.ZERO
		recent = boat.forward_speed()
	var result := {speed = recent, heading = boat.heading, highest_ground = highest}
	boat.free()
	return result


func stick(angle: float, side: float) -> Vector2:
	return Vector2(sin(angle) * side, -cos(angle))


func trigger(angle: float, options: Dictionary) -> float:
	if options.get("hold", false):
		return 1.0
	if not options.has("press"):
		return 0.0
	var since_press := fposmod(angle - float(options.press), TAU)
	return 1.0 if since_press < float(options.release) - float(options.press) else 0.0


func check(what: String, passed: bool, value: float) -> void:
	print("%s  %s (%.3f)" % ["ok  " if passed else "FAIL", what, value])
	if not passed:
		failures += 1
