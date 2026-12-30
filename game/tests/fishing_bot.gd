extends RefCounted
## Plays the fishing scene through the virtual controller, for tests and screenshots.

const Fight := preload("res://fishing/fish_fight.gd")

var fishing: Node
var time := 0.0
var flies := false  ## Fly tired fish in instead of netting them.
var catches := true  ## False lets a flying fish go past.
var choice := 0  ## The face button to press once a fish is caught.
var states_seen := {}

var _reel := 0.0
var _flying := 0.0
var _in_state := 0.0
var _last_state := -1


func drive(controls: Node, delta: float) -> void:
	time += delta
	_in_state = _in_state + delta if fishing.state == _last_state else 0.0
	_last_state = fishing.state
	states_seen[fishing.state] = true
	controls.left_stick = Vector2.ZERO
	controls.right_stick = Vector2.ZERO
	controls.left_trigger = 0.0
	controls.right_trigger = 0.0
	controls.look_left = false
	controls.look_right = false
	controls.face_down.fill(false)
	var State: Dictionary = fishing.State
	match fishing.state:
		State.AWAY:
			controls.face_down[0] = fmod(_in_state, 0.6) > 0.3
		State.READY:
			_throw(controls)
		State.WAITING:
			_roll(controls, 0.0 if fishing.bite_left > 0.0 or fishing._nibbles_left > 0 else 0.8, delta)
			if fishing.lure_depth < 0.6:
				controls.left_trigger = 1.0
			controls.left_stick.y = 1.0 if fishing.bite_left > 0.0 and fishing.bite_left < 0.5 else 0.0
		State.FIGHTING:
			_fight(controls, delta)
		State.SOARING:
			_roll(controls, 1.8 if fishing.flight.time < fishing.flight.seconds - 0.3 else 0.0, delta)
			controls.face_down[2] = catches and fishing.flight.time >= fishing.flight.seconds - 0.02
		State.CAUGHT:
			controls.face_down[choice] = _in_state > 1.0


func _throw(controls: Node) -> void:
	var now := _in_state - 0.5
	controls.right_trigger = 1.0 if now > 0.0 and now < 0.64 else 0.0
	controls.left_stick.y = 1.0 if now > 0.0 and now < 0.5 else 0.0
	controls.right_stick.y = -1.0 if now >= 0.5 else 0.0


func _fight(controls: Node, delta: float) -> void:
	var fight: Fight = fishing.fight
	if fight == null:
		return
	_roll(controls, 1.4, delta)
	if flies and fight.can_fly(8.0):
		_flying += delta
		controls.left_stick.y = -1.0 if fposmod(_flying, 1.2) < 0.7 else 1.0
		return
	_flying = 0.0
	controls.left_stick = Vector2(-fight.side * 0.9, 0.8 if fposmod(time, 1.4) < 0.7 else 0.0)
	controls.right_trigger = 1.0 if fight.tension < 0.85 and fight.strain < 0.2 else 0.0
	controls.look_left = fight.bearing > fishing.get_parent().heading
	controls.look_right = not controls.look_left
	if fight.move_time > 0.4:
		controls.face_down[0] = fight.move == Fight.Move.LEAP
		controls.face_down[1] = fight.move == Fight.Move.SULK and fmod(fight.move_time, 0.4) < 0.1
		controls.face_down[3] = fight.move == Fight.Move.WEEDS
	controls.face_down[2] = fight.can_net() and fmod(time, 0.4) < 0.2


func _roll(controls: Node, turns: float, delta: float) -> void:
	if turns > 0.0:
		_reel = wrapf(_reel + turns * TAU * delta, -PI, PI)
		controls.right_stick = Vector2(sin(_reel), -cos(_reel))
