extends Node3D
## Runs fishing on one boat: taking the rod out, casting, teasing a bite, fighting, and choosing
## what to do with the catch. The rules of casting and fighting are in their own files.

const Cast := preload("res://fishing/cast_windup_and_throw.gd")
const Fight := preload("res://fishing/fish_fight.gd")
const School := preload("res://fish/fish_school.gd")
const Flight := preload("res://fishing/fish_flight.gd")
const Rigging := preload("res://fishing/bait_rigging.gd")
const Species := preload("res://fish/fish_species.gd")

enum State { AWAY, READY, FLYING, WAITING, FIGHTING, CAUGHT, RIGGING, SOARING }
enum { BOTTOM, RIGHT, LEFT, TOP }

const HANDS := Vector3(0.32, 0.72, -0.15)  ## Where the rod is held, on the boat.
const CATCH_SPOT := Vector3(0, 1.25, -1.7)  ## Where a flying fish arrives, on the boat.
const PICK_UP_DISTANCE := 3.0
const NOTICE_DISTANCE := 7.0
const DEEPEST := 3.0
const BITE_SECONDS := 0.75
const BAIT_WAIT := 20.0
const CRAWL_SPEED := 0.5  ## Metres per second. Full paddling is about 3.
const CRAWL_TURN := 0.3  ## Radians per second.
const KEY_HAND_SPEED := 1.5  ## How fast W A S D move the hand over the bait, in stick widths per second.
# What well made bait does. Each is multiplied by its execution, from 0 to 1.
const EXTRA_APPEAL := 1.0
const EXTRA_NOTICE := 5.0  ## Metres.
const EXTRA_HOOK := 0.2

var state := State.AWAY
var cast := Cast.new()
var fight: Fight = null
var flight := Flight.new()
var catch_praise := ""  ## How the fish on show was landed.
var best_flips := 0
var fish: School.Fish = null
var lure := 0
var rigging := Rigging.new()
var bait := 0.0  ## How well the bait on the hook was made. 0 is a bare lure. Used up by the next fish.
var lure_position := Vector3.ZERO  ## In the lake. Follows the fish once it is hooked.
var lure_depth := 0.0
var interest := 0.0  ## How close the fish is to biting. 1 means it comes for the lure.
var bite_left := 0.0  ## Above 0 while a fish has the lure and can be hooked.
var nibble := 0.0  ## Fades from 1 after each nibble.
var reel_speed := 0.0  ## Turns per second.
var rod := Vector2.ZERO  ## The left stick, smoothed for drawing.
var bait_wait := 0.0
var message := ""
var message_left := 0.0
var tally := {cat = 0, wall = 0, freed = 0}
var last_cast := 0.0

var _hand := Vector2.ZERO
var _hand_on_keys := false
var _bumpers_were := Vector2i.ZERO
var _rolled := 0.0  ## Turns of the reel this step.
var _is_flop := false
var _overhead := false
var _reel_angle := 0.0
var _reel_was_out := false
var _stick_was_back := false
var _twitch_was := false
var _nibbles_left := 0
var _next_nibble := 0.0
var _flight := 0.0
var _flight_seconds := 1.0
var _from := Vector3.ZERO
var _to := Vector3.ZERO

@onready var _boat: Node3D = get_parent()
@onready var _controls: Node = _boat.get_node("ControllerInput")
@onready var _head: Node3D = _boat.get_node("Head")
@onready var _sounds: Node = $Sounds
@onready var _school: School = _boat.get_parent().get_node("FishSchool")


func _ready() -> void:
	_boat.add_to_group("fishing_boats")


## Runs after the boat has read the controls and moved.
func _physics_process(delta: float) -> void:
	message_left -= delta
	bait_wait -= delta
	nibble = maxf(nibble - delta * 4.0, 0.0)
	_read_reel(delta)
	rod = rod.lerp(_controls.left_stick, 1.0 - exp(-12.0 * delta))
	if _controls.reset_pressed and state != State.AWAY:
		_put_away()
	match state:
		State.AWAY:
			if _controls.face_pressed[BOTTOM]:
				_enter(State.READY)
		State.READY:
			_ready_to_cast(delta)
		State.FLYING:
			_fly(delta)
		State.WAITING:
			_wait_for_bite(delta)
		State.FIGHTING:
			_fight_fish(delta)
		State.CAUGHT:
			_choose()
		State.RIGGING:
			_rig_bait(delta)
		State.SOARING:
			_soar(delta)
	_stick_was_back = _controls.left_stick.y > 0.6
	_controls.hands_busy = state != State.AWAY
	_controls.key_reel_turns = {State.WAITING: 0.9, State.FIGHTING: 1.6, State.SOARING: 1.8}.get(state, 0.0)
	_head.bumpers_busy = state in [State.FIGHTING, State.RIGGING, State.SOARING]
	if state != State.FIGHTING:
		_controls.left_oar_dug = false
		_controls.right_oar_dug = false
	_head.watching = lure_position if state in [State.WAITING, State.FIGHTING, State.SOARING] else null


func say(words: String, seconds := 2.2) -> void:
	message = words
	message_left = seconds


func is_line_out() -> bool:
	return state in [State.FLYING, State.WAITING, State.FIGHTING, State.SOARING]


func _enter(next: State) -> void:
	state = next
	cast.reset()
	interest = 0.0
	bite_left = 0.0
	_nibbles_left = 0


func _put_away() -> void:
	_let_fish_go()
	_enter(State.AWAY)


func _let_fish_go() -> void:
	if fish != null:
		_school.set_free(fish)
	fish = null
	fight = null


## Rolling the right stick either way turns the reel.
func _read_reel(delta: float) -> void:
	var stick: Vector2 = _controls.right_stick
	var turned := 0.0
	if stick.length() > 0.5:
		if _reel_was_out:
			turned = absf(wrapf(stick.angle() - _reel_angle, -PI, PI)) / TAU
		_reel_angle = stick.angle()
	_reel_was_out = stick.length() > 0.5
	reel_speed = lerpf(reel_speed, turned / delta, 1.0 - exp(-10.0 * delta))
	_rolled = turned
	if state in [State.WAITING, State.FIGHTING, State.SOARING]:
		_sounds.reel(turned)


func _ready_to_cast(delta: float) -> void:
	_crawl(delta)
	if _controls.face_pressed[RIGHT]:
		_put_away()
		return
	if _controls.face_pressed[LEFT]:
		_sounds.tick()
		rigging.choose(lure)
		_hand = Vector2.ZERO
		_enter(State.RIGGING)
		return
	if _controls.face_pressed[TOP] and bait_wait <= 0.0:
		bait_wait = BAIT_WAIT
		var at := _point_toward(_head.looking_toward(), 12.0)
		_school.scatter_bait(at)
		_sounds.plop(0.7)
		$Splash.burst(at)
		say("Bait scattered. Fish will gather there")
	if cast.step(delta, _controls.left_stick, _controls.right_stick, _controls.right_trigger):
		_from = _boat.to_global(HANDS + Vector3(0, 1.4, -1.6))
		_to = _point_toward(_head.looking_toward() + cast.angle, cast.distance)
		last_cast = Vector2(_to.x - _boat.position.x, _to.z - _boat.position.z).length()
		_flight = 0.0
		_flight_seconds = 0.45 + cast.distance * 0.03
		lure_position = _from
		say("Perfect cast! %d m" % roundi(last_cast) if cast.release_quality > 0.97 and cast.distance > 24.0 else "%d m" % roundi(last_cast))
		_sounds.whoosh()
		_enter(State.FLYING)


## Creeps toward a spot without putting the rod away. Never slows a boat that is already gliding faster.
func _crawl(delta: float) -> void:
	var want: Vector2 = _controls.crawl
	if want.y > 0.0 and _boat.forward_speed() < CRAWL_SPEED:
		_boat.velocity += Vector3(-sin(_boat.heading), 0, -cos(_boat.heading)) * minf(CRAWL_SPEED - _boat.forward_speed(), 0.6 * delta)
	if want.x != 0.0:
		_boat.turn_speed = move_toward(_boat.turn_speed, -want.x * CRAWL_TURN, 1.2 * delta)


func is_boosted() -> bool:
	return bait > Rigging.GUIDED_LIMIT


## Bumpers pick the lure, top hides or shows the guide, bottom puts it on, right leaves it bare.
func _rig_bait(delta: float) -> void:
	var bumpers := Vector2i(int(_controls.look_left), int(_controls.look_right))
	var turn := int(bumpers.y > _bumpers_were.y) - int(bumpers.x > _bumpers_were.x)
	_bumpers_were = bumpers
	if turn != 0 and not rigging.is_drawing:
		lure = posmod(lure + turn, Species.LURES.size())
		bait = 0.0
		rigging.choose(lure)
		_sounds.tick()
	if _controls.face_pressed[TOP] and not rigging.is_drawing:
		rigging.guide_on = not rigging.guide_on
		rigging.clear()
		_sounds.tick()
	# A stick is the hand itself. Keys push the hand around, because they cannot be held halfway.
	if _controls.key_lean != Vector2.ZERO:
		_hand_on_keys = true
		_hand = (_hand + _controls.key_lean.normalized() * KEY_HAND_SPEED * delta).limit_length(1.0)
	elif not _hand_on_keys or _controls.left_stick.length() > 0.2:
		_hand_on_keys = false
		_hand = _controls.left_stick
	var points_before := rigging.trail.size()
	if rigging.step(_hand, _controls.right_trigger):
		_sounds.plop(0.3 + 0.7 * rigging.execution())
		_rumble(0.2, 0.6 * rigging.execution(), 0.2)
	elif rigging.is_drawing and rigging.trail.size() > points_before and rigging.trail.size() % 5 == 0:
		_sounds.tick()
	if _controls.face_pressed[BOTTOM] and rigging.is_graded:
		bait = rigging.execution()
		say("Boosted bait! %d%%" % roundi(bait * 100.0) if is_boosted() else "Baited, %d%%" % roundi(bait * 100.0))
		_enter(State.READY)
	elif _controls.face_pressed[RIGHT] and not rigging.is_drawing:
		_enter(State.READY)


## The farthest water in that direction, up to a distance.
func _point_toward(facing: float, distance: float) -> Vector3:
	var ahead := Vector3(-sin(facing), 0, -cos(facing))
	var middle := Vector3(_boat.position.x, 0, _boat.position.z)
	while distance > 2.0 and not School.is_water(middle + ahead * distance):
		distance -= 0.5
	return middle + ahead * distance


func _fly(delta: float) -> void:
	_flight += delta / _flight_seconds
	lure_position = _from.lerp(_to, minf(_flight, 1.0))
	lure_position.y += sin(minf(_flight, 1.0) * PI) * _from.distance_to(_to) * 0.18
	if _flight >= 1.0:
		lure_position = _to
		lure_depth = 0.0
		_sounds.plop(1.0)
		$Splash.burst(_to)
		_enter(State.WAITING)


func _wait_for_bite(delta: float) -> void:
	if _controls.face_pressed[RIGHT]:
		_let_fish_go()
		_enter(State.READY)
		return
	var home := Vector3(_boat.position.x, 0, _boat.position.z)
	lure_position = lure_position.move_toward(home, reel_speed * 0.6 * delta)
	if lure_position.distance_to(home) < PICK_UP_DISTANCE:
		_let_fish_go()
		_enter(State.READY)
		return
	# Left trigger lets it sink, right trigger holds it still, reeling draws it up.
	lure_depth += (0.9 * _controls.left_trigger - reel_speed * 0.25) * delta
	if _controls.right_trigger < 0.5 and lure == 2:
		lure_depth += 0.12 * delta  # The grub is heavy.
	lure_depth = clampf(lure_depth, 0.0, minf(DEEPEST, -School.Ground.height_at(lure_position.x, lure_position.z)))

	var twitched := absf(_controls.left_stick.x) > 0.7
	var is_twitch := twitched and not _twitch_was
	_twitch_was = twitched
	if is_twitch:
		$Splash.burst(lure_position, 0.4)
		_sounds.plop(0.25)

	if fish == null:
		var reach := NOTICE_DISTANCE + EXTRA_NOTICE * bait
		fish = _school.biggest_free(lure_position, reach) if is_boosted() else _school.nearest_free(lure_position, reach)
		if fish == null:
			return
		fish.busy = true
		interest = 0.0
	if bite_left > 0.0 or _nibbles_left > 0:
		_nibble_and_bite(delta)
		return

	# A lure that swims like food wins a fish over. The right one, at the right depth, does it sooner.
	var appeal := 0.05
	if reel_speed > 0.25 and reel_speed < 1.3:
		appeal = 0.2
	appeal *= 2.0 if fish.species.lure == lure else 0.7
	appeal *= lerpf(1.6, 0.6, clampf(absf(lure_depth - fish.species.depth) / 1.2, 0.0, 1.0))
	appeal *= 1.0 + EXTRA_APPEAL * bait
	interest += appeal * delta + (0.12 if is_twitch else 0.0)
	if reel_speed > 2.0:
		interest -= 0.5 * delta  # Too fast to be food.
	var behind := lure_position + (fish.position - lure_position).normalized() * lerpf(2.5, 0.8, clampf(interest, 0.0, 1.0))
	_school.swim_to(fish, behind, 1.8, delta)
	if fish.position.distance_to(lure_position) > (NOTICE_DISTANCE + EXTRA_NOTICE * bait) * 1.4 or interest < -0.3:
		_let_fish_go()
	elif interest >= 1.0:
		_nibbles_left = randi_range(1, 3)
		_next_nibble = 0.4


func _nibble_and_bite(delta: float) -> void:
	_school.swim_to(fish, lure_position, 3.0, delta)
	var struck: bool = _controls.left_stick.y > 0.6 and not _stick_was_back
	if bite_left > 0.0:
		bite_left -= delta
		if struck:
			_hook_fish(clampf(0.7 + bite_left / BITE_SECONDS * 0.5, 0.0, 1.0) + EXTRA_HOOK * bait)
		elif bite_left <= 0.0:
			bait = 0.0
			_spook("It took the bait and let go. Pull back when the float goes under")
		return
	if struck:
		_spook("Too soon! It was only nibbling")
		return
	_next_nibble -= delta
	if _next_nibble > 0.0:
		return
	_nibbles_left -= 1
	if _nibbles_left > 0:
		nibble = 1.0
		_next_nibble = randf_range(0.5, 1.1)
		_sounds.plop(0.3)
		_rumble(0.15, 0.0, 0.08)
	else:
		bite_left = BITE_SECONDS
		$Splash.burst(lure_position, 0.8)
		_sounds.plop(1.0)
		_rumble(0.3, 0.6, 0.35)


func _spook(words: String) -> void:
	say(words)
	_let_fish_go()
	interest = 0.0
	bite_left = 0.0
	_nibbles_left = 0


func _hook_fish(firmness: float) -> void:
	var away := lure_position - _boat.position
	fight = Fight.new(fish.species, fish.weight, Vector2(away.x, away.z).length(), atan2(-away.x, -away.z), firmness)
	bait = 0.0
	say("Fish on!")
	_rumble(0.5, 0.7, 0.3)
	flight = Flight.new()
	state = State.FIGHTING


func _fight_fish(delta: float) -> void:
	var hands := Fight.Hands.new()
	hands.rod = _controls.left_stick
	hands.reel = reel_speed
	hands.tighten = _controls.right_trigger
	hands.give = _controls.left_trigger
	hands.pressed = _controls.face_pressed
	hands.lift = _controls.face_down[TOP]
	hands.left_oar = _controls.look_left
	hands.right_oar = _controls.look_right
	_controls.left_oar_dug = hands.left_oar
	_controls.right_oar_dug = hands.right_oar
	var move_before := fight.move
	fight.step(delta, hands, _boat.heading)
	_tow(delta, hands)

	var ahead := Vector3(-sin(fight.bearing), 0, -cos(fight.bearing))
	var home := Vector3(_boat.position.x, 0, _boat.position.z)
	if not School.is_water(home + ahead * fight.distance):
		fight.turn_around(delta)
	lure_position = home + ahead * fight.distance
	fish.position = lure_position
	fish.heading = lerp_angle(fish.heading, fight.bearing - fight.side * 1.2, 1.0 - exp(-5.0 * delta))

	_sounds.drag(fight.line_slipping * delta)
	if fight.move == Fight.Move.LEAP and move_before != Fight.Move.LEAP:
		$Splash.burst(lure_position, 1.5)
		_sounds.plop(1.0)
	if fight.tension > 0.85:
		_rumble(clampf(fight.tension - 0.6, 0.0, 0.6), clampf(fight.strain, 0.0, 1.0) * 0.7, 0.08)
	if fight.ending == Fight.End.NONE and fight.can_fly(Flight.REACH) and flight.load_rod(delta, _controls.left_stick):
		_launch_fish()
		return
	if fight.news != "":
		say(fight.news)
	match fight.ending:
		Fight.End.LANDED:
			_show_catch("Netted")
		Fight.End.SNAPPED:
			_lose("The line snapped. Off it goes!")
		Fight.End.SLIPPED:
			_lose("It slipped the hook. Next time!")


## Up it goes, or a short flop toward the boat if the yank was too weak for its weight.
func _launch_fish() -> void:
	_is_flop = flight.power < Flight.power_needed(fight.weight)
	_overhead = false
	flight.launch()
	_from = lure_position
	_flight = 0.0
	if _is_flop:
		_flight_seconds = 0.6
		_to = _point_toward(fight.bearing, maxf(fight.distance * 0.6, 2.5))
		say("Not enough pull! Load the rod longer")
	else:
		_flight_seconds = flight.seconds
		_head.pulse(8.0)
		message_left = 0.0
		_sounds.whoosh()
	fish.shape.visible = false
	$Splash.burst(_from, 2.5)
	_sounds.plop(1.0)
	_rumble(0.4, 0.8, 0.35)
	state = State.SOARING


## Whether the fish is on its way to the player's hands.
func is_catchable() -> bool:
	return state == State.SOARING and not _is_flop and not _overhead and not flight.has_grabbed


func _soar(delta: float) -> void:
	_flight += delta / _flight_seconds
	if _is_flop or _overhead:
		_place_in_air(_to, 0.7 if _is_flop else 1.6)
		if _flight >= 1.0:
			_splash_down()
		return
	var outcome := flight.step(delta, _rolled, _controls.face_pressed[LEFT])
	_place_in_air(_boat.to_global(CATCH_SPOT), flight.height())
	if outcome == Flight.CAUGHT:
		best_flips = maxi(best_flips, flight.flips())
		_rumble(0.4, 1.0 if flight.is_perfect else 0.6, 0.3)
		_head.pulse(6.0 if flight.is_perfect else 3.0)
		_show_catch(flight.praise())
	elif outcome == Flight.MISSED:
		# Over the boat and in on the far side, still on the line.
		_overhead = true
		_from = lure_position
		_flight = 0.0
		_flight_seconds = 0.7
		_to = _point_toward(wrapf(fight.bearing + PI, -PI, PI), 5.0)
		say("Whoops, over it goes!")


func _place_in_air(to: Vector3, height: float) -> void:
	var along := minf(_flight, 1.0)
	lure_position = _from.lerp(to, along) + Vector3.UP * height * 4.0 * along * (1.0 - along)


func _splash_down() -> void:
	lure_position = _to
	fish.position = _to
	fish.shape.visible = true
	fish.shape.position = Vector3(_to.x, 0.13, _to.z)
	fish.shape.reset_physics_interpolation()
	var away := _to - _boat.position
	fight.splash_down(maxf(Vector2(away.x, away.z).length(), 2.0), atan2(-away.x, -away.z))
	$Splash.burst(_to, 2.5)
	_sounds.plop(1.0)
	_rumble(0.3, 0.3, 0.2)
	state = State.FIGHTING


func _show_catch(praise: String) -> void:
	fish.shape.visible = false
	catch_praise = praise
	message_left = 0.0
	_sounds.plop(1.0)
	state = State.CAUGHT


## The fish pulls the boat along. A dug-in oar slows it and turns the boat to that side.
func _tow(delta: float, hands: Fight.Hands) -> void:
	var toward := Vector3(-sin(fight.bearing), 0, -cos(fight.bearing))
	var pull := fight.tension * lerpf(0.25, 1.3, clampf(fight.weight / 12.0, 0.0, 1.0))
	_boat.velocity += toward * pull * delta
	_boat.turn_speed += sin(fight.bearing - _boat.heading) * pull * 0.5 * delta
	_boat.turn_speed += (float(hands.left_oar) - float(hands.right_oar)) * 0.9 * delta
	_boat.velocity *= exp(-0.8 * (float(hands.left_oar) + float(hands.right_oar)) * delta)


func _lose(words: String) -> void:
	_let_fish_go()
	_enter(State.READY)
	say(words, 3.0)


## The three choices from the design: feed the cat, mount it, or release it.
func _choose() -> void:
	if _controls.face_pressed[BOTTOM]:
		tally.cat += 1
		_school.take_out(fish)
		say("Saved for the cat")
	elif _controls.face_pressed[TOP]:
		tally.wall += 1
		_school.take_out(fish)
		say("One for the trophy wall")
	elif _controls.face_pressed[RIGHT]:
		tally.freed += 1
		_school.set_free(fish)
		$Splash.burst(_boat.to_global(Vector3(1.0, 0, -0.5)))
		_sounds.plop(1.0)
		say("Off it swims, to grow some more")
	else:
		return
	fish = null
	fight = null
	_enter(State.READY)


func _rumble(weak: float, strong: float, seconds: float) -> void:
	var pad: int = _controls.pad()
	if pad >= 0:
		Input.start_joy_vibration(pad, weak, strong, seconds)
