extends SceneTree
## Run: godot --headless --path game --script res://tests/test_fish_flight.gd

const Flight := preload("res://fishing/fish_flight.gd")
const Bot := preload("res://tests/fishing_bot.gd")
const DELTA := 1.0 / 60.0
const FASTER := 12
const CHECKS := 18  ## An error stops a function early, so make sure nothing was skipped.

var failures := 0
var checked := 0


func _initialize() -> void:
	seed(5)
	check_yank()
	check_catch()
	await check_scene()
	check("no check was skipped", checked == CHECKS - 1, checked)
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func check_yank() -> void:
	var full := yank(0.7, 0.05)
	check("a full, quick yank has full power", full > 0.95, full)
	check("a short load is weaker", yank(0.25, 0.05) < 0.5, yank(0.25, 0.05))
	check("a slow yank is weaker", yank(0.7, 0.35) < full - 0.2, yank(0.7, 0.35))
	check("easing back up is no yank", yank(0.7, 0.8) == 0.0, yank(0.7, 0.8))
	check("a small fish needs little", Flight.power_needed(0.5) < yank(0.25, 0.05), Flight.power_needed(0.5))
	check("the biggest fish can still fly", Flight.power_needed(99.0) < full, Flight.power_needed(99.0))


func yank(hold: float, travel: float) -> float:
	var flight := Flight.new()
	for i in 120:
		var time := i * DELTA
		var y := -1.0 if time < hold else (0.0 if time < hold + travel else 1.0)
		if flight.load_rod(DELTA, Vector2(0, y)):
			return flight.power
	return 0.0


func check_catch() -> void:
	check("catching on time is perfect", fly(0.0).result == Flight.CAUGHT and fly(0.0).perfect, 0)
	check("a little late still catches", fly(0.15).result == Flight.CAUGHT and not fly(0.15).perfect, 0)
	check("grabbing too early misses", fly(-0.5).result == Flight.MISSED, 0)
	check("not grabbing misses", fly(9.0).result == Flight.MISSED, 0)
	check("rolling the reel flips it", fly(0.0).flips >= 2, fly(0.0).flips)


func fly(grab_error: float) -> Dictionary:
	var flight := Flight.new()
	flight.power = 1.0
	flight.launch()
	var grab_at := flight.seconds + grab_error
	var result := Flight.FLYING
	while result == Flight.FLYING:
		result = flight.step(DELTA, 1.5 * DELTA, absf(flight.time + DELTA - grab_at) < DELTA * 0.5)
	return {result = result, perfect = flight.is_perfect, flips = flight.flips()}


func check_scene() -> void:
	load("res://world/one_or_two_players.gd").two_players = false
	Engine.time_scale = FASTER
	Engine.physics_ticks_per_second = 60 * FASTER
	Engine.max_physics_steps_per_frame = FASTER * 4
	change_scene_to_file("res://fishing/fishing_lake.tscn")
	await scene_changed
	for i in 5:
		await physics_frame
	var fishing := current_scene.get_node("Boat/Fishing")
	var bot := Bot.new()
	bot.fishing = fishing
	bot.flies = true
	bot.catches = false
	current_scene.get_node("Boat/ControllerInput").autopilot = bot.drive

	await until(bot, func() -> bool: return fishing.state == fishing.State.SOARING and not fishing._is_flop)
	var fish: RefCounted = fishing.fish
	var highest := 0.0
	while fishing.state == fishing.State.SOARING:
		highest = maxf(highest, fishing.lure_position.y)
		await physics_frame
	check("the fish flies high", highest > 2.5, highest)
	check("a missed fish is still hooked", fishing.state == fishing.State.FIGHTING and fishing.fish == fish and fish.shape.visible, fishing.state)
	check("it lands in water, within reach", fishing.School.is_water(fish.position) and fishing.fight.distance < 9.0, fishing.fight.distance)
	bot.catches = true
	await until(bot, func() -> bool: return fishing.state == fishing.State.CAUGHT)
	check("the next try can catch it", fishing.state == fishing.State.CAUGHT and fishing.fish == fish, bot.time)
	check("flips are counted", fishing.best_flips >= 1 and fishing.catch_praise.contains("flip"), fishing.best_flips)
	await until(bot, func() -> bool: return fishing.tally.cat == 1)
	check("a flown fish can be kept like any other", fishing.tally.cat == 1, fishing.tally.cat)


func until(bot: Bot, done: Callable) -> void:
	var limit := bot.time + 300.0
	while not done.call() and bot.time < limit:
		await physics_frame


func check(what: String, passed: bool, value: float) -> void:
	checked += 1
	print("%s  %s (%.3f)" % ["ok  " if passed else "FAIL", what, value])
	if not passed:
		failures += 1
