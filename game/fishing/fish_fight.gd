extends RefCounted
## The rules of fighting one fish, with no pictures or sounds, so tests can play them.
##
## Left stick: lean the rod against the fish, or pull back to lift it, then reel as you lower it.
## Right stick: roll to reel. Right trigger: tighten the drag. Left trigger: give line.
## Bumpers: dig in an oar, which tires the fish and turns the boat.
## Face buttons answer what the fish does. Bottom: bow to a leap. Right: knock on a sulking fish's line.
## Top: hold the rod high over weeds. Left: net it.

const Species := preload("res://fish/fish_species.gd")
const Move := Species.Move

enum End { NONE, LANDED, SNAPPED, SLIPPED }
enum { BOTTOM, RIGHT, LEFT, TOP }  ## Face buttons, in the engine's order.

const DRAG := 0.6
const TIGHTER := 0.55
const LOOSER := 0.48
const METRES_PER_TURN := 0.8
const FASTEST_REEL := 2.2  ## Turns per second. Spinning faster gains nothing.
const TIRING := 0.033
const SULK_REST := 0.002
const LINE_LENGTH := 55.0
const NET_REACH := 3.5
const NET_STAMINA := 0.35
const PULL := {Move.SWIM: 0.5, Move.RUN: 1.15, Move.LEAP: 0.35, Move.SULK: 0.75, Move.WEEDS: 0.9}
const SIDE_SPEED := {Move.SWIM: 0.9, Move.RUN: 2.2, Move.LEAP: 0.8, Move.SULK: 0.0, Move.WEEDS: 1.4}
const LEAP_WINDOW := Vector2(0.25, 1.3)
const LIFT_SECONDS := 0.7
const KNOCKS := 3
const KNOCK_GAP := Vector2(0.15, 0.8)

## What the player does this step.
class Hands:
	var rod := Vector2.ZERO
	var reel := 0.0  ## Turns per second.
	var tighten := 0.0
	var give := 0.0
	var pressed: Array[bool] = [false, false, false, false]
	var lift := false
	var left_oar := false
	var right_oar := false

var species: Dictionary
var weight := 1.0
var distance := 10.0
var bearing := 0.0  ## Direction from the boat, measured like the boat's heading.
var side := 1.0  ## Which way the fish swims, as the player sees it: 1 is right.
var stamina := 1.0
var tension := 0.3  ## 1 is as much as the line can take.
var strain := 0.0  ## Damage to the line. Snaps at 1, and heals when eased.
var hook := 1.0  ## How firmly it is hooked. Slips out at 0.
var move := Move.SWIM
var move_time := 0.0
var answered := false  ## The current trick has been dealt with.
var knocks := 0
var line_slipping := 0.0  ## Metres per second running out.
var ending := End.NONE
var news := ""  ## Something worth telling the player, only on the step it happens.

var _move_left := 2.0
var _since_knock := 99.0
var _lifted := 0.0
var _pump := 0.0
var _random := RandomNumberGenerator.new()


func _init(which: Dictionary, kilos: float, from: float, toward: float, hook_firmness := 1.0, random_seed := 0) -> void:
	species = which
	weight = kilos
	distance = from
	bearing = toward
	hook = hook_firmness
	if random_seed != 0:
		_random.seed = random_seed
	side = 1.0 if _random.randf() < 0.5 else -1.0


func strength() -> float:
	return species.strength * lerpf(0.85, 1.15, Species.bigness(species, weight))


func can_net() -> bool:
	return distance < NET_REACH and stamina < NET_STAMINA


func can_fly(reach: float) -> bool:
	return distance < reach and stamina < NET_STAMINA


## Dropped back in after a try at flying it. It gets a little breath back, but stays tired enough to try again.
func splash_down(from: float, toward: float) -> void:
	distance = from
	bearing = toward
	stamina = minf(stamina + 0.1, NET_STAMINA - 0.05)
	tension = 0.3
	_start(Move.SWIM, 2.0)


## The face button that would help right now, or -1.
func wanted_button() -> int:
	if move == Move.LEAP and not answered:
		return BOTTOM
	if move == Move.SULK:
		return RIGHT
	if move == Move.WEEDS and not answered:
		return TOP
	return LEFT if can_net() else -1


func step(delta: float, hands: Hands, heading: float) -> void:
	news = ""
	if ending != End.NONE:
		return
	move_time += delta
	_move_left -= delta
	_answer(delta, hands)
	if _move_left <= 0.0:
		_finish_move()

	var against := clampf(-hands.rod.x * side, -1.0, 1.0)
	var lift := clampf(hands.rod.y, 0.0, 1.0)
	var oars := (0.5 if hands.left_oar else 0.0) + (0.5 if hands.right_oar else 0.0)
	var reel := minf(hands.reel, FASTEST_REEL)
	var pull: float = strength() * (0.35 + 0.65 * stamina) * PULL[move] * (1.0 - 0.25 * against)
	if move == Move.LEAP and answered:
		pull *= 0.4
	var drag := maxf(DRAG + TIGHTER * hands.tighten - LOOSER * hands.give, 0.1)
	var load := pull + 0.12 * lift + 0.07 * reel
	if distance >= LINE_LENGTH:
		drag = 99.0  # The spool is empty, so nothing can slip.
	tension = lerpf(tension, minf(load, drag), 1.0 - exp(-8.0 * delta))
	line_slipping = maxf(load - drag, 0.0) * 6.0

	var room := clampf((drag - pull) / drag, 0.0, 1.0)
	if move == Move.SULK:
		room = 0.0
	var gained := reel * METRES_PER_TURN * room
	# Pumping: lift the rod to haul the fish closer, then reel in that line on the way down.
	if lift > 0.6:
		_pump = minf(_pump + delta / 0.6, 1.0)
	elif _pump > 0.0 and reel > 0.3:
		gained *= 2.2
		_pump = maxf(_pump - delta / 0.7, 0.0)
	distance = clampf(distance + (line_slipping - gained) * delta, 1.5, LINE_LENGTH)

	stamina -= tension * TIRING * (1.0 + 0.8 * maxf(against, 0.0) + 0.6 * oars) / species.toughness * delta
	if move == Move.SULK:
		stamina += SULK_REST * delta
	stamina = clampf(stamina, 0.0, 1.0)

	var speed: float = SIDE_SPEED[move] * (0.4 + 0.6 * stamina) * (1.0 - 1.1 * maxf(against, 0.0))
	bearing = wrapf(bearing - side * speed / maxf(distance, 4.0) * delta, -PI, PI)

	var rubbing := absf(wrapf(bearing - heading, -PI, PI)) > 1.9
	strain = maxf(strain + (maxf(tension - 1.0, 0.0) * 9.0 + (0.15 if rubbing else -0.2)) * delta, 0.0)
	if tension < 0.1:
		hook -= 0.3 * delta
	elif tension > 0.2:
		hook = maxf(hook, minf(hook + 0.02 * delta, 1.0))  # A steady line lets it settle again.
	if strain >= 1.0:
		ending = End.SNAPPED
	elif hook <= 0.0:
		ending = End.SLIPPED


## For when the fish would swim onto land.
func turn_around(delta: float) -> void:
	distance = maxf(distance - 3.0 * delta, 1.5)
	if move_time > 0.5:
		side = -side
		move_time = 0.0


func _answer(delta: float, hands: Hands) -> void:
	_since_knock += delta
	match move:
		Move.LEAP:
			if hands.pressed[BOTTOM] and not answered and move_time >= LEAP_WINDOW.x and move_time <= LEAP_WINDOW.y:
				answered = true
				stamina = maxf(stamina - 0.07, 0.0)
				news = "Nicely bowed!"
		Move.SULK:
			if hands.pressed[RIGHT]:
				# A steady knock wakes it. Mashing or dawdling starts the count again.
				knocks = knocks + 1 if _since_knock >= KNOCK_GAP.x and _since_knock <= KNOCK_GAP.y else 1
				_since_knock = 0.0
				if knocks >= KNOCKS:
					stamina = maxf(stamina - 0.05, 0.0)
					news = "It's moving again!"
					_start(Move.SWIM, _random.randf_range(2.0, 3.0))
		Move.WEEDS:
			_lifted = _lifted + delta if hands.lift else 0.0
			if _lifted >= LIFT_SECONDS and not answered:
				answered = true
				stamina = maxf(stamina - 0.04, 0.0)
				news = "Clear of the weeds!"
	if hands.pressed[LEFT] and distance < NET_REACH:
		if can_net():
			ending = End.LANDED
		else:
			news = "Too lively to net!"
			_start(Move.RUN, 2.0)


func _finish_move() -> void:
	if move == Move.LEAP and not answered:
		hook -= 0.2
		news = "It shook the hook loose a little"
	elif move == Move.WEEDS and not answered:
		strain += 0.35
		stamina = minf(stamina + 0.08, 1.0)
		news = "The line scraped through weeds"
	if move != Move.SWIM:
		_start(Move.SWIM, _random.randf_range(1.5, 3.0))
		return
	if stamina < 0.12:
		_start(Move.SWIM, 2.0)  # Worn out.
		return
	var total := 0
	for chance: int in species.moves.values():
		total += chance
	var pick := _random.randi_range(1, total)
	for trick: int in species.moves:
		pick -= species.moves[trick]
		if pick <= 0:
			_start(trick, {Move.RUN: _random.randf_range(1.6, 2.8), Move.LEAP: 1.4, Move.SULK: 7.0, Move.WEEDS: 2.6}[trick])
			return


func _start(which: int, seconds: float) -> void:
	move = which as Move
	move_time = 0.0
	_move_left = seconds
	answered = false
	knocks = 0
	_lifted = 0.0
	if which == Move.RUN or _random.randf() < 0.4:
		side = -side
