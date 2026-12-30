extends GPUParticles3D
## Every splash in the game: drops that fall, and mist that hangs for a moment. Runs on the graphics card.
## Call restart() for one burst. Shape it over time by editing splash_over_life.tres.

const Waves := preload("res://world/water/water_waves.gd")
const OVER_LIFE := preload("res://effects/splash_over_life.tres")
const MOTION := preload("res://effects/splash_motion.gdshader")
const LOOK := preload("res://effects/splash_look.gdshader")
const SHAPES := preload("res://world/textures/splash_shapes.png")
const CURL_NOISE := preload("res://world/textures/curl_noise.png")

var _motion := ShaderMaterial.new()
var _look := ShaderMaterial.new()


func _init() -> void:
	emitting = false
	one_shot = true
	explosiveness = 0.9
	amount = 36
	lifetime = 0.9
	fixed_fps = 0  # Moves every frame, so quick drops never stutter.
	visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 6, 6))
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_motion.shader = MOTION
	_motion.set_shader_parameter("over_life", OVER_LIFE)
	_motion.set_shader_parameter("curl_noise", CURL_NOISE)
	process_material = _motion
	_look.shader = LOOK
	_look.render_priority = 1  # Drawn after the water, which would otherwise cover it.
	_look.set_shader_parameter("shapes", SHAPES)
	_look.set_shader_parameter("over_life", OVER_LIFE)
	var picture := QuadMesh.new()
	picture.material = _look
	draw_pass_1 = picture


func aim(direction: Vector3, spread_degrees: float) -> void:
	_motion.set_shader_parameter("direction", direction)
	_motion.set_shader_parameter("spread", deg_to_rad(spread_degrees))


## Metres per second.
func set_speed(slowest: float, fastest: float) -> void:
	_motion.set_shader_parameter("speed", Vector2(slowest, fastest))


## Compared with a paddle's splash, which is 1.
func set_size(smallest: float, largest: float) -> void:
	_motion.set_shader_parameter("size", Vector2(smallest, largest))


## 0 is all drops, 1 is all mist.
func set_mist(share: float) -> void:
	_motion.set_shader_parameter("mist_share", share)


## Draws one unseen burst, so the graphics card gets its slow first time over with while the lake loads.
## Only needed once, by any splash that is in view.
func warm_up() -> void:
	set_process(false)
	_look.set_shader_parameter("water_height", 1000.0)  # Everything below water is invisible.
	restart()
	await finished
	set_process(true)


func _process(_delta: float) -> void:
	if emitting:
		var at := global_position
		_look.set_shader_parameter("water_height", Waves.height_at(at.x, at.z, Waves.time()))
