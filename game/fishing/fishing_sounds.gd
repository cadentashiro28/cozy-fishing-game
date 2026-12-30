extends Node
## Generated stand-ins, until real recordings exist.

const CLICKS_PER_TURN := 6.0
const CLICKS_PER_METRE := 9.0

var _click := AudioStreamPlayer.new()
var _drag := AudioStreamPlayer.new()
var _plop := AudioStreamPlayer.new()
var _whoosh := AudioStreamPlayer.new()
var _turned := 0.0
var _slipped := 0.0


func _ready() -> void:
	var boat_sounds := get_node("../../Sounds")
	_click.stream = boat_sounds.render(0.03, func(t: float) -> float: return sin(TAU * 1500.0 * t) * exp(-t * 160.0) * 0.5)
	_drag.stream = boat_sounds.render(0.03, func(t: float) -> float: return sin(TAU * 2600.0 * t) * exp(-t * 190.0) * 0.6)
	_plop.stream = boat_sounds.render(0.25, func(t: float) -> float: return sin(TAU * (260.0 + 900.0 * t) * t) * minf(t / 0.005, 1.0) * exp(-t * 18.0) * 0.8)
	var smooth := [0.0]
	_whoosh.stream = boat_sounds.render(0.4, func(t: float) -> float:
		smooth[0] = lerpf(smooth[0], randf_range(-1.0, 1.0), 0.4)
		return smooth[0] * sin(t / 0.4 * PI) * 0.8)
	for player: AudioStreamPlayer in [_click, _drag, _plop, _whoosh]:
		player.max_polyphony = 4
		player.volume_db = -16.0
		add_child(player)


func reel(turns: float) -> void:
	_turned += turns * CLICKS_PER_TURN
	if _turned >= 1.0:
		_turned = fmod(_turned, 1.0)
		_click.play()


func drag(metres: float) -> void:
	_slipped += metres * CLICKS_PER_METRE
	if _slipped >= 1.0:
		_slipped = fmod(_slipped, 1.0)
		_drag.play()


func tick() -> void:
	_click.play()


func plop(size: float) -> void:
	_plop.volume_db = lerpf(-26.0, -10.0, size)
	_plop.pitch_scale = lerpf(1.5, 0.9, size)
	_plop.play()


func whoosh() -> void:
	_whoosh.play()
