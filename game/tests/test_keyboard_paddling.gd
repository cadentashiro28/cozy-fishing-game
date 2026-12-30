extends SceneTree
## Run: godot --headless --path game --script res://tests/test_keyboard_paddling.gd

const Boat := preload("res://boat/boat_movement.gd")
const Controls := preload("res://player/controller_input.gd")
const DELTA := 1.0 / 60.0
const BEAT := 1.0 / 0.9  ## One full stroke and return, in seconds.

var failures := 0


func _initialize() -> void:
	var good := paddle({})
	check("a steady A + D rhythm reaches cruising speed", good.speed > 2.3 and good.speed < 3.8, good.speed)
	check("pressing together goes straight", absf(good.heading) < 0.02, good.heading)
	check("W does nothing", absf(paddle({keys = [KEY_W]}).speed) < 0.001, paddle({keys = [KEY_W]}).speed)
	check("holding A + D only holds the blades forward", paddle({hold = 99.0, period = 100.0}).speed < 0.2, paddle({hold = 99.0, period = 100.0}).speed)

	check("A is the left paddle and turns right", paddle({keys = [KEY_A], seconds = 5.0}).heading < -0.3, paddle({keys = [KEY_A], seconds = 5.0}).heading)
	check("D is the right paddle and turns left", paddle({keys = [KEY_D], seconds = 5.0}).heading > 0.3, paddle({keys = [KEY_D], seconds = 5.0}).heading)
	check("holding S strokes backward", paddle({also_hold = KEY_S}).speed < -1.5, paddle({also_hold = KEY_S}).speed)

	# Both halves of the rhythm matter: when you press, and when you let go.
	var short_hold := paddle({hold = 0.25}).speed as float
	check("letting go before the blade is forward is slower", short_hold < good.speed * 0.9, short_hold)
	var long_hold := paddle({hold = 0.8}).speed as float
	check("letting go late is slower", long_hold < good.speed * 0.9, long_hold)
	var late := paddle({period = BEAT + 0.4}).speed as float
	check("a pause between strokes is slower but still works", late < good.speed * 0.9 and late > 0.9, late)
	for period in [0.1, 0.2, 0.3, 0.4, 0.6, 0.8]:
		var mashed := paddle({period = period, hold = period * 0.5}).speed as float
		check("mashing every %.1f s is slower" % period, mashed < good.speed * 0.9, mashed)
	var uneven := paddle({right_hold = 0.35, seconds = 10.0}).heading as float
	check("uneven sides pull the boat off course", absf(uneven) > 0.15, uneven)

	var rest := paddle({seconds = 3.0, period = 100.0, hold = 0.55}).speed as float
	check("one stroke pulls after letting go", rest > 0.2, rest)
	var together := paddle({boost_at = 0.0}).speed as float
	check("pressing Space with A + D gives no boost", absf(together - good.speed) < 0.1, together)
	var boosted := paddle({boost_at = BEAT * 0.5}).speed as float
	check("Space timed to letting go is clearly faster", boosted > good.speed * 1.3, boosted)
	var brisk := paddle({period = 1.0, hold = 0.5, boost_at = 0.5}).speed as float
	check("a slightly quick beat still earns part of the boost", brisk > good.speed * 1.25 and brisk < boosted * 1.06, brisk)
	# The blade waits at each end, but Space must still match the key, not just the waiting blade.
	var slow_beat := {period = 1.4, hold = 0.7, boost_at = 0.7}
	var on_time := paddle(slow_beat)
	check("Space matched to letting go is perfect", on_time.perfect > 0, on_time.perfect)
	slow_beat.boost_at = 0.6
	check("Space while the blade waits in front is not perfect", paddle(slow_beat).perfect == 0, paddle(slow_beat).perfect)
	slow_beat.boost_at = 0.7
	slow_beat.boost_for = BEAT * 0.5 + 0.1
	check("letting go of Space after the pull has ended is not perfect", paddle(slow_beat).perfect == 0, paddle(slow_beat).perfect)
	var missed := paddle({boost_at = 0.85}).speed as float
	check("mistimed Space never slows you", missed >= good.speed - 0.01, missed)

	var sweep := paddle({sweep = true, right_delay = BEAT * 0.5}).speed as float
	check("the sweep paddle works with alternating keys", absf(sweep - good.speed) < 0.3, sweep)
	var sweep_boosted := paddle({sweep = true, right_delay = BEAT * 0.5, tap_every = BEAT * 0.5}).speed as float
	check("tapping Space at each swap averages about 5.3 m/s", absf(sweep_boosted - 5.3) < 0.15, sweep_boosted)
	var off_beat := paddle({sweep = true, right_delay = BEAT * 0.5, tap_every = BEAT * 0.5, tap_delay = BEAT * 0.25}).speed as float
	check("tapping between swaps barely helps and never slows you", off_beat >= sweep - 0.01 and off_beat < sweep + 0.5, off_beat)

	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


## Presses real keys, so the whole path from keyboard to boat is tested.
func paddle(options: Dictionary) -> Dictionary:
	var boat := Boat.new()
	var controls := Controls.new()
	boat.alternating = options.get("sweep", false)
	controls.alternating = boat.alternating
	var keys: Array = options.get("keys", [KEY_A, KEY_D])
	var period: float = options.get("period", BEAT)
	var hold: float = options.get("hold", BEAT * 0.5)
	var seconds: float = options.get("seconds", 30.0)
	var steps := int(seconds / DELTA)
	var window := int(round(period * 4.0 / DELTA)) if period < 10.0 else 60
	var recent := 0.0
	var perfect := 0
	if options.has("also_hold"):
		press(options.also_hold, true)
	for i in steps:
		var time := fposmod(i * DELTA, period)
		for key: Key in keys:
			var key_hold: float = options.get("right_hold", hold) if key == KEY_D else hold
			var key_time := fposmod(i * DELTA - options.get("right_delay", 0.0), period) if key == KEY_D else time
			press(key, key_time < key_hold)
		if options.has("boost_at"):
			press(KEY_SPACE, fposmod(time - options.boost_at, period) < options.get("boost_for", BEAT * 0.5))
		if options.has("tap_every"):
			press(KEY_SPACE, fposmod(i * DELTA - options.get("tap_delay", 0.0), options.tap_every) < 0.12)
		controls.read(DELTA)
		controls.describe_to(boat.left, boat.right)
		boat.step(DELTA, controls.left_stick, controls.right_stick, controls.left_trigger, controls.right_trigger)
		if boat.left.is_perfect_boost:
			perfect += 1
		boat.position = Vector3.ZERO  # Open water, so the shore cannot affect speed.
		if i >= steps - window:
			recent += boat.forward_speed() / window
	for key: Key in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SPACE]:
		press(key, false)
	var result := {speed = recent, heading = boat.heading, perfect = perfect}
	controls.free()
	boat.free()
	return result


func press(key: Key, down: bool) -> void:
	if Input.is_physical_key_pressed(key) == down:
		return
	var event := InputEventKey.new()
	event.physical_keycode = key
	event.keycode = key
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func check(what: String, passed: bool, value: float) -> void:
	print("%s  %s (%.3f)" % ["ok  " if passed else "FAIL", what, value])
	if not passed:
		failures += 1
