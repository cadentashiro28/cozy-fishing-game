extends Node3D
## Fish wandering near the boats, seen as dark shapes under the surface. Both players share them.

const Species := preload("res://fish/fish_species.gd")
const Ground := preload("res://world/lake_ground_shape.gd")

const HOW_MANY := 16
const NEAREST := 9.0
const FARTHEST := 27.0
const FORGET_BEYOND := 42.0
const RISE_SECONDS := Vector2(1.5, 4.0)  ## Time between fish breaking the surface, which shows where they are.
const SHALLOWEST := 0.5  ## Metres of water a fish needs.

class Fish:
	var species: Dictionary
	var weight := 1.0
	var position := Vector3.ZERO  ## On the surface, above the fish.
	var heading := 0.0
	var busy := false  ## Following a lure, hooked, or in the net. Whoever has it moves it.
	var wary := 0.0  ## Seconds until it trusts a lure again.
	var shape: MeshInstance3D

var all: Array[Fish] = []

var _bait: Array[Dictionary] = []
var _next_rise := 1.0
var _splash: CPUParticles3D


func _physics_process(delta: float) -> void:
	var boats := get_tree().get_nodes_in_group("fishing_boats")
	if boats.is_empty():
		return
	while all.size() < HOW_MANY:
		all.append(_new_fish())
		_move_near(all[-1], boats.pick_random())
	for bait in _bait:
		bait.left -= delta
	_bait = _bait.filter(func(bait: Dictionary) -> bool: return bait.left > 0.0)
	_rise(delta, boats)
	for fish in all:
		fish.wary -= delta
		if not fish.busy:
			_wander(fish, delta, boats)
		fish.shape.position = Vector3(fish.position.x, 0.13, fish.position.z)
		fish.shape.rotation.y = fish.heading + sin(Time.get_ticks_msec() * 0.006 + fish.weight * 9.0) * 0.12


## A handful of bait draws in every fish nearby for a while.
func scatter_bait(at: Vector3) -> void:
	_bait.append({at = at, left = 25.0})


## The nearest fish that is free to take a lure, or null.
func nearest_free(at: Vector3, within: float) -> Fish:
	var best: Fish = null
	for fish in all:
		var away := fish.position.distance_to(at)
		if not fish.busy and fish.wary <= 0.0 and away < within:
			best = fish
			within = away
	return best


## The heaviest fish that is free to take a lure, or null. Boosted bait tempts the big ones first.
func biggest_free(at: Vector3, within: float) -> Fish:
	var best: Fish = null
	for fish in all:
		if not fish.busy and fish.wary <= 0.0 and fish.position.distance_to(at) < within and (best == null or fish.weight > best.weight):
			best = fish
	return best


## Swims toward a place. Returns the distance left.
func swim_to(fish: Fish, at: Vector3, speed: float, delta: float) -> float:
	var away := at - fish.position
	away.y = 0.0
	if away.length() > 0.05:
		fish.heading = lerp_angle(fish.heading, atan2(-away.x, -away.z), 1.0 - exp(-5.0 * delta))
	fish.position = fish.position.move_toward(at, speed * delta)
	return fish.position.distance_to(at)


## Sends a fish off after it is released, or escapes.
func set_free(fish: Fish) -> void:
	fish.busy = false
	fish.wary = 12.0
	fish.shape.visible = true


## Takes a kept fish out of the lake. Another one turns up in its place.
func take_out(fish: Fish) -> void:
	fish.shape.queue_free()
	all.erase(fish)


static func is_water(at: Vector3) -> bool:
	return Ground.height_at(at.x, at.z) < -SHALLOWEST


func _wander(fish: Fish, delta: float, boats: Array) -> void:
	var closest := INF
	for boat: Node3D in boats:
		closest = minf(closest, boat.global_position.distance_to(fish.position))
	if closest > FORGET_BEYOND:
		_move_near(fish, boats.pick_random())
		return
	fish.heading += randf_range(-1.0, 1.0) * 1.5 * delta
	for bait in _bait:
		var away: Vector3 = bait.at - fish.position
		if away.length() < 18.0 and away.length() > 2.0:
			fish.heading = lerp_angle(fish.heading, atan2(-away.x, -away.z), 1.0 - exp(-1.5 * delta))
	var step := Vector3(-sin(fish.heading), 0, -cos(fish.heading)) * 0.7 * delta
	if is_water(fish.position + step * 60.0):
		fish.position += step
	else:
		fish.heading += 2.0 * delta


## Now and then a fish breaks the surface with a small splash.
func _rise(delta: float, boats: Array) -> void:
	if _splash == null:
		_splash = boats[0].get_node("LeftPaddle").make_splash()
		_splash.initial_velocity_max = 2.4
		_splash.scale_amount_max = 2.5
		add_child(_splash)
	_next_rise -= delta
	if _next_rise > 0.0:
		return
	_next_rise = randf_range(RISE_SECONDS.x, RISE_SECONDS.y)
	var fish: Fish = all.pick_random()
	if not fish.busy:
		_splash.position = Vector3(fish.position.x, 0.05, fish.position.z)
		_splash.reset_physics_interpolation()
		_splash.restart()


func _move_near(fish: Fish, boat: Node3D) -> void:
	for attempt in 30:
		var at := boat.global_position + Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * randf_range(NEAREST, FARTHEST)
		at.y = 0.0
		if is_water(at):
			fish.position = at
			break
	fish.shape.position = Vector3(fish.position.x, 0.13, fish.position.z)
	fish.shape.reset_physics_interpolation()


func _new_fish() -> Fish:
	var fish := Fish.new()
	fish.species = Species.ALL.pick_random()
	# Squared, so the really big ones are uncommon.
	fish.weight = lerpf(fish.species.weight.x, fish.species.weight.y, randf() * randf())
	fish.heading = randf() * TAU
	fish.shape = MeshInstance3D.new()
	fish.shape.mesh = _shadow_mesh(length_of(fish))
	var look := StandardMaterial3D.new()
	look.albedo_color = Color(fish.species.color.darkened(0.65), 0.5)
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.render_priority = 1  # Drawn over the water, which would hide it.
	fish.shape.material_override = look
	add_child(fish.shape)
	return fish


static func length_of(fish: Fish) -> float:
	return 1.1 + 0.5 * sqrt(fish.weight)


## A flat fish outline, facing -Z.
static func _shadow_mesh(length: float) -> ArrayMesh:
	var outline := PackedVector2Array([Vector2(0, -0.5), Vector2(0.11, -0.28), Vector2(0.13, -0.05), Vector2(0.04, 0.28),
		Vector2(0.15, 0.5), Vector2(0, 0.42), Vector2(-0.15, 0.5), Vector2(-0.04, 0.28), Vector2(-0.13, -0.05), Vector2(-0.11, -0.28)])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner in Geometry2D.triangulate_polygon(outline):
		tool.add_vertex(Vector3(outline[corner].x, 0, outline[corner].y) * length)
	return tool.commit()
