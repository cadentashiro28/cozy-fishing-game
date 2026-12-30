extends Node3D
## The sweep style's single paddle with a blade on each end. Shown instead of the two oars.

const Splash := preload("res://effects/splash.gd")
const Oars := preload("res://boat/oar_shapes.gd")
const REACH := 1.75
const SWING := 0.6
const DIP := 0.45

var _splashes: Array[Splash] = []
var _yaw := 0.0
var _roll := 0.0


func _ready() -> void:
	var paddle := MeshInstance3D.new()
	paddle.mesh = Oars.sweep(REACH)
	add_child(paddle)
	for side: float in [-1.0, 1.0]:
		_splashes.append(_add_splash(side * REACH))


func _physics_process(delta: float) -> void:
	var boat := get_parent()
	visible = boat.alternating
	boat.get_node("LeftPaddle").visible = not visible
	boat.get_node("RightPaddle").visible = not visible
	if not visible:
		return
	var yaw := 0.0
	var roll := 0.0
	var working := 0
	for stroke: RefCounted in [boat.left, boat.right]:
		if stroke.is_paddling:
			working += 1
			yaw += stroke.side * cos(stroke.phase) * SWING
			roll -= stroke.side * sin(stroke.phase) * DIP
	var ease := 1.0 - exp(-18.0 * delta)
	_yaw = lerpf(_yaw, yaw / maxi(working, 1), ease)
	_roll = lerpf(_roll, roll / maxi(working, 1), ease)
	rotation = Vector3(0, _yaw, _roll)
	if boat.left.entered_water:
		_splashes[0].restart()
	if boat.right.entered_water:
		_splashes[1].restart()


func _add_splash(x: float) -> Splash:
	# The same splash as the oars, so both styles feel like one game.
	var splash := Splash.new()
	splash.position = Vector3(x, 0, 0)
	add_child(splash)
	return splash
