extends Node3D
## One visible paddle. It copies its stick exactly, so the player can see their timing.

const Splash := preload("res://effects/splash.gd")
const Oars := preload("res://boat/oar_shapes.gd")
const PULSE := preload("res://boat/oar_pulse.gdshader")
const PULSE_START := Color("ffd21f")
const PULSE_END := Color.WHITE
const HANDS_AT := -0.36  ## Metres along the oar.
const FAINT := 0.16  ## How bright the pulse is on its way. It should only show to someone looking for it.
const BRIGHT := 0.85  ## And as it reaches the hands.
const PULSE_FADE_SECONDS := 0.04
const BLADE_AT := 1.55  ## Metres out from the side of the boat.

@export_enum("Left:-1", "Right:1") var side := -1

var _splash := Splash.new()
var _lift := 1.0
var _swing := 0.0
var _turn := 0.0
var _oar := MeshInstance3D.new()
var _pulse := MeshInstance3D.new()
var _pulse_look := ShaderMaterial.new()
var _pulse_strength := 0.0


func _ready() -> void:
	_oar.mesh = Oars.oar(BLADE_AT)
	add_child(_oar)
	_turn_blade()

	_pulse_look.shader = PULSE
	_pulse.mesh = Oars.pulse_sleeve(BLADE_AT)
	_pulse.material_override = _pulse_look
	_pulse.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pulse.visible = false
	_oar.add_child(_pulse)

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
	_run_pulse(stroke.release_cue(), delta)
	if stroke.entered_water:
		_splash.restart()


## Rowers stand the blade up to pull, then lay it flat so it slips through the air on the way back.
## It is already upright as it goes in. 0 is flat and 1 is upright.
static func uprightness(phase: float) -> float:
	return smoothstep(-0.55, -0.05, sin(phase))


## The hollow side of the spoon faces the back of the boat, where it pushes the water.
func _turn_blade() -> void:
	_oar.basis = Basis(Vector3.RIGHT, _turn * PI * 0.5) * Basis(Vector3.UP, PI if side < 0 else 0.0)


## A light that leaves the splash as a boosted pull begins and reaches the hands at the moment to let go.
## The eye can follow it in from the blade, which is out of view by then.
func _run_pulse(cue: float, delta: float) -> void:
	if cue > 0.0:
		_pulse_strength = lerpf(FAINT, BRIGHT, smoothstep(0.72, 1.0, cue))
		_pulse_look.set_shader_parameter("color", PULSE_START.lerp(PULSE_END, smoothstep(0.45, 1.0, cue)))
		_pulse_look.set_shader_parameter("place", lerpf(BLADE_AT - 0.3, HANDS_AT, cue))
	else:
		_pulse_strength *= exp(-delta / PULSE_FADE_SECONDS)
	_pulse.visible = _pulse_strength > 0.02
	_pulse_look.set_shader_parameter("strength", _pulse_strength)
