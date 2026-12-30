extends SceneTree
## Run: godot --headless --path game --script res://tests/test_fishing_rules.gd

const Cast := preload("res://fishing/cast_windup_and_throw.gd")
const Fight := preload("res://fishing/fish_fight.gd")
const Species := preload("res://fish/fish_species.gd")
const DELTA := 1.0 / 60.0
const TRIES := 24

var failures := 0


func _initialize() -> void:
	check_casting()
	check_fighting()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func check_casting() -> void:
	var best := throw({})
	check("a clean cast goes far", best.distance > 26.0, best.distance)
	var short_windup := throw({windup = 0.15}).distance as float
	check("a rushed windup goes less far", short_windup < best.distance * 0.75, short_windup)
	var late := throw({release = 0.32}).distance as float
	check("letting go late falls short", late < best.distance * 0.6, late)
	var early := throw({release = 0.02}).distance as float
	check("letting go early falls short", early < best.distance * 0.8, early)
	var lazy := throw({pinch = false}).distance as float
	check("a lazy cast without the trigger still lands", lazy > 8.0 and lazy < best.distance * 0.6, lazy)
	check("flicking right throws right", throw({aim = 0.4}).angle < -0.3, throw({aim = 0.4}).angle)
	check("no windup, no cast", throw({windup = 0.0}).distance == 0.0, 0.0)


func throw(options: Dictionary) -> Dictionary:
	var cast := Cast.new()
	var windup: float = options.get("windup", 0.5)
	var release: float = options.get("release", Cast.BEST_RELEASE)
	var aim: float = options.get("aim", 0.0)
	for i in 120:
		var time := i * DELTA
		var flicking := time >= windup
		var trigger := 1.0 if options.get("pinch", true) and time < windup + release else 0.0
		if cast.step(DELTA, Vector2(0, 0.0 if flicking else 1.0), Vector2(sin(aim), -cos(aim)) if flicking else Vector2.ZERO, trigger):
			return {distance = cast.distance, angle = cast.angle}
	return {distance = 0.0, angle = 0.0}


func check_fighting() -> void:
	for species: Dictionary in Species.ALL:
		var skilled := fight_many(species, {})
		check("%s: a skilled player nearly always lands it" % species.name, skilled.landed >= 0.95, skilled.landed)
		check("%s: a fight has a comfortable length" % species.name, skilled.seconds > 10.0 and skilled.seconds < 75.0, skilled.seconds)
		var calm := fight_many(species, {only_reel = true})
		print("      %s: skilled %.0f s, only reeling and netting lands %.0f%% in %.0f s" % [species.name, skilled.seconds, calm.landed * 100, calm.seconds])
		check("%s: skill lands it sooner" % species.name, skilled.seconds < calm.seconds * 0.8, calm.seconds)
	check("easy fish forgive plain reeling", fight_many(Species.ALL[0], {only_reel = true}).landed > 0.6, fight_many(Species.ALL[0], {only_reel = true}).landed)
	for index in [1, 2]:
		var tight := fight_many(Species.ALL[index], {always_tight = true})
		check("always tightening the drag snaps a %s off" % Species.ALL[index].name, tight.snapped > 0.7, tight.snapped)
	var idle := fight_many(Species.ALL[0], {idle = true})
	check("doing nothing loses the fish", idle.landed == 0.0, idle.landed)
	var full := fight_many(Species.ALL[1], {}).seconds as float
	# Each part of the controller has to earn its place.
	for skipped: String in ["lean", "pump", "tighten", "oars", "tricks"]:
		var without := fight_many(Species.ALL[1], {skip = skipped})
		check("ignoring the %s makes a pike harder" % skipped, without.seconds > full * 1.03 or without.landed < 0.9, without.seconds)


func fight_many(species: Dictionary, style: Dictionary) -> Dictionary:
	var landed := 0
	var snapped := 0
	var seconds := 0.0
	for i in TRIES:
		var kilos := lerpf(species.weight.x, species.weight.y, float(i) / TRIES)
		var fight := Fight.new(species, kilos, 14.0, 0.0, 1.0, i + 1)
		var time := 0.0
		while fight.ending == Fight.End.NONE and time < 240.0:
			fight.step(DELTA, play(fight, style, time), fight.bearing)
			time += DELTA
		landed += 1 if fight.ending == Fight.End.LANDED else 0
		snapped += 1 if fight.ending == Fight.End.SNAPPED else 0
		seconds += time / TRIES
	return {landed = float(landed) / TRIES, snapped = float(snapped) / TRIES, seconds = seconds}


## A simple player. Skilled ones use everything, unless told to skip a part.
func play(fight: Fight, style: Dictionary, time: float) -> Fight.Hands:
	var hands := Fight.Hands.new()
	if style.get("idle", false):
		return hands
	hands.reel = 1.4
	hands.pressed[Fight.LEFT] = fight.can_net()
	if style.get("always_tight", false):
		hands.tighten = 1.0
	if style.get("only_reel", false) or style.get("always_tight", false):
		return hands
	var skip: String = style.get("skip", "")
	var beat := fposmod(time, 1.4)
	if skip != "lean":
		hands.rod.x = -fight.side * 0.9
	if skip != "pump":
		hands.rod.y = 0.8 if beat < 0.7 else 0.0
	if skip != "tighten":
		hands.tighten = 1.0 if fight.tension < 0.9 and fight.strain < 0.2 else 0.0
	if skip != "oars":
		hands.left_oar = true
	if fight.move == Fight.Move.RUN and fight.strain > 0.4:
		hands.give = 1.0
	if skip != "tricks" and fight.move_time > 0.4:  # About a person's reaction time.
		var knock := fmod(fight.move_time, 0.4) < DELTA
		hands.pressed[Fight.BOTTOM] = fight.move == Fight.Move.LEAP
		hands.pressed[Fight.RIGHT] = fight.move == Fight.Move.SULK and knock
		hands.lift = fight.move == Fight.Move.WEEDS
	return hands


func check(what: String, passed: bool, value: float) -> void:
	print("%s  %s (%.3f)" % ["ok  " if passed else "FAIL", what, value])
	if not passed:
		failures += 1
