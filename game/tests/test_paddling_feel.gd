extends SceneTree
## Run: godot --headless --path game --script res://tests/test_paddling_feel.gd

const Boat := preload("res://boat/boat_movement.gd")
const Overlay := preload("res://ui/thumbstick_overlay.gd")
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
	var sweep := paddle({sweep = true, right_offset = PI})
	check("the sweep paddle cruises like the oars", absf(sweep.speed - cruise) < 0.3, sweep.speed)
	check("the sweep paddle goes roughly straight", absf(sweep.heading) < 0.35, sweep.heading)
	var sweep_boosted := paddle({sweep = true, right_offset = PI, press = 0.0, release = PI}).speed as float
	check("the sweep paddle averages about 5.3 m/s at best", absf(sweep_boosted - 5.3) < 0.15, sweep_boosted)
	var together := paddle({sweep = true, press = 0.0, release = PI}).speed as float
	check("the sweep paddle needs alternating strokes", together < sweep_boosted * 0.7 and together > 1.0, together)

	for turns in [1.2, 1.5, 2.0]:
		var rushed := paddle({turns = turns, press = 0.0, release = PI}).speed as float
		check("boosting at %.1f turns per second is not faster" % turns, rushed < boosted + 0.05, rushed)
	for quick_return in [1.2, 2.0, 4.0]:
		var flicked := paddle({return_turns = quick_return, press = 0.0, release = PI}).speed as float
		check("flicking the return at %.1f turns per second is not faster" % quick_return, flicked < boosted + 0.05, flicked)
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

	var boat := Boat.new()
	for i in 600:
		boat.velocity = Vector3(0, 0, -2.0 if i < 480 else -4.0)
		boat.step(1.0 / 60.0, Vector2.ZERO, Vector2.ZERO, 0.0, 0.0)
		boat.position = Vector3.ZERO
	check("average speed covers the last 4 seconds", absf(boat.average_speed() - 3.0) < 0.05, boat.average_speed())
	boat.return_to_start()
	check("a reset clears the average", boat.average_speed() == 0.0, boat.average_speed())
	boat.free()

	var arc := Overlay.BoostArc.new()
	arc.step(0.1, stick(0.0, 1.0), false)
	check("no red arc without a trigger", arc.strength == 0.0, arc.strength)
	for i in 11:
		arc.step(0.05, stick(0.3 + i * 0.2, 1.0), true)
	check("the red arc starts where the trigger was squeezed", is_equal_approx(arc.start, stick(0.3, 1.0).angle()), arc.start)
	check("the red arc follows the stick", is_equal_approx(arc.swept, 2.0), arc.swept)
	arc.step(0.1, stick(2.3, 1.0), false)
	arc.step(0.1, stick(2.8, 1.0), false)
	check("the red arc stops at the release and fades", is_equal_approx(arc.swept, 2.0) and arc.strength < 1.0, arc.strength)
	arc.step(0.05, stick(-1.0, 1.0), true)
	check("a new squeeze starts a new arc", arc.swept == 0.0 and is_equal_approx(arc.start, stick(-1.0, 1.0).angle()), arc.swept)

	check("perfect timing is red and useless timing is yellow", Overlay.timing_color(1.0).is_equal_approx(Overlay.RED) and Overlay.timing_color(0.0).is_equal_approx(Overlay.YELLOW), 0.0)
	check("a 60% boost is orange", Overlay.timing_color(0.6).is_equal_approx(Overlay.ORANGE), 0.6)
	var late := timing_after(0.5, PI)
	check("a late squeeze is graded apart from a clean release", late.x > 0.3 and late.x < 0.8 and late.y > 0.9, late.x)
	var early_out := timing_after(0.0, 2.6)
	check("an early release is graded apart from a clean squeeze", early_out.x > 0.9 and early_out.y > 0.2 and early_out.y < 0.8, early_out.y)

	var strict := timing_after(0.3, PI - 0.4, true)
	var relaxed := timing_after(0.3, PI - 0.4)
	check("the same error is graded harder on keyboard", strict.x < relaxed.x - 0.05 and strict.y < relaxed.y - 0.05, strict.x)

	check_release_cue()

	for rate in [30, 120]:
		var speed := paddle({hz = rate}).speed as float
		check("feels the same at %d steps per second" % rate, absf(speed - cruise) < 0.2, speed)

	for degrees in range(0, 360, 30):
		var result := paddle({heading = deg_to_rad(degrees), seconds = 90.0, shore = true, press = 0.0, release = PI})
		check("boat stays afloat heading %d" % degrees, result.highest_ground < 0.1, result.highest_ground)

	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


## Letting go when the cue is at its height must be a perfect release.
func check_release_cue() -> void:
	for keyboard: bool in [false, true]:
		var words := "on keyboard" if keyboard else "on controller"
		var stroke := Boat.PaddleStroke.new(1.0, preload("res://boat/paddling_tuning.tres"))
		stroke.is_keyboard = keyboard
		var angle := -1.5
		var highest := 0.0
		var fell := false
		while angle < PI - 0.05:
			stroke.step(1.0 / 60.0, stick(angle, 1.0), 1.0 if angle >= 0.0 else 0.0)
			fell = fell or stroke.release_cue() < highest
			highest = maxf(highest, stroke.release_cue())
			angle += 0.9 * TAU / 60.0
		check("the release cue builds without a dip " + words, highest > 0.93 and not fell, highest)
		stroke.step(1.0 / 60.0, stick(angle, 1.0), 0.0)
		check("letting go at its height is perfect " + words, stroke.is_perfect_boost, stroke.release_timing)
		check("and it stops " + words, stroke.release_cue() == 0.0, stroke.release_cue())
	var plain := Boat.PaddleStroke.new(1.0, preload("res://boat/paddling_tuning.tres"))
	var most := 0.0
	for i in 60:
		plain.step(1.0 / 60.0, stick(i * 0.1, 1.0), 0.0)
		most = maxf(most, plain.release_cue())
	check("there is no cue without a boost", most == 0.0, most)


func paddle(options: Dictionary) -> Dictionary:
	var boat := Boat.new()
	boat.alternating = options.get("sweep", false)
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
		var pace: float = turns if angle > 0.0 else options.get("return_turns", turns)
		angle = wrapf(angle + pace * TAU * delta, -PI, PI)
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


## Squeezes and releases once at these angles. Returns the timing grades for both.
func timing_after(press: float, release: float, keyboard := false) -> Vector2:
	var stroke := Boat.PaddleStroke.new(1.0, preload("res://boat/paddling_tuning.tres"))
	stroke.is_keyboard = keyboard
	var angle := -1.5
	while angle < 4.0:
		stroke.step(1.0 / 60.0, stick(angle, 1.0), 1.0 if angle >= press and angle < release else 0.0)
		angle += 0.9 * TAU / 60.0
	return Vector2(stroke.squeeze_timing, stroke.release_timing)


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
