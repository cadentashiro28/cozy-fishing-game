extends RefCounted
## Decides who plays with what when two people share the screen.
##
## The first controller goes to player 1 and the second to player 2. The keyboard goes to whoever has
## no controller, or to player 2 if both have one. If a controller drops out, nobody else's changes.

const NONE := -1

var _pads: Array[int] = [NONE, NONE]
var _keyboard_player := 0


## Players are 0 and 1 here.
func update(connected: Array[int]) -> void:
	for player in 2:
		if _pads[player] not in connected:
			_pads[player] = NONE
	for player in 2:
		for pad in connected:
			if _pads[player] == NONE and pad not in _pads:
				_pads[player] = pad
	if _pads[0] != NONE:
		_keyboard_player = 1
	elif _pads[1] != NONE:
		_keyboard_player = 0


func pad(player: int) -> int:
	return _pads[player]


func has_keyboard(player: int) -> bool:
	return _keyboard_player == player
