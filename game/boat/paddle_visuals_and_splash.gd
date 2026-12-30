extends Node3D
## One visible paddle. It copies its stick exactly, so the player can see their timing.

const Splash := preload("res://effects/splash.gd")
const Oars := preload("res://boat/oar_shapes.gd")
const BLADE_AT := 1.55  ## Metres out from the side of the boat.

@export_enum("Left:-1", "Right:1") var side := -1

var _splash := Splash.new()
var _lift := 1.0
var _swing := 0.0
var _turn := 0.0
var _oar := MeshInstance3D.new()


func _ready() -> void:
	_oar.mesh = Oars.oar(BLADE_AT)
	add_child(_oar)
	_turn_blade()

	_splash.position = Vector3(side * BLADE_AT, 0, 0)
	add_child(_splash)


func _physics_process(delta: float) -> void:
	var boat := get_parent()
	var stroke: RefCounted = boat.left if side < 0 else boat.right
	var ease := 1.0 - exp(-18.0 * delta)
	var target_swing := cos(stroke.phase) * 0.6 if stroke.is_paddling else 0.0
	var target_lift := -sin(stroke.phase) * 0.22 - 0.12 if stroke.is_paddling else 0.12
	_swing = lerpf(_swing, target_swing, ease)
	_lift = lerpf(_lift, target_lift, ease)
	rotation = Vector3(0, side * _swing, side * _lift)
	_turn = lerpf(_turn, uprightness(stroke.phase) if stroke.is_paddling else 0.0, 1.0 - exp(-24.0 * delta))
	_turn_blade()
	if stroke.entered_water:
		_splash.restart()


## Rowers stand the blade up to pull, then lay it flat so it slips through the air on the way back.
## It is already upright as it goes in. 0 is flat and 1 is upright.
static func uprightness(phase: float) -> float:
	return smoothstep(-0.55, -0.05, sin(phase))


## The hollow side of the spoon faces the back of the boat, where it pushes the water.
func _turn_blade() -> void:
	_oar.basis = Basis(Vector3.RIGHT, _turn * PI * 0.5) * Basis(Vector3.UP, PI if side < 0 else 0.0)
