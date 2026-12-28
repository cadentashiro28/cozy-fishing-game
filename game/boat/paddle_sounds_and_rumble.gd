extends Node3D
## Stroke feedback. Uses real files from audio/sfx when they exist, and generated stand-ins until then.

const RATE := 22050

var _stroke := AudioStreamPlayer.new()
var _boost := AudioStreamPlayer.new()
var _glide := AudioStreamPlayer.new()
var _crash := AudioStreamPlayer.new()
var _boost_rumble_left := 0.0  ## Stops the next stroke from cutting a boost rumble short.


func _ready() -> void:
	_stroke.stream = _load_or_make("paddle_stroke", _make_splash)
	_boost.stream = _load_or_make("paddle_boost", _make_boost)
	_glide.stream = _load_or_make("hull_glide_loop", _make_glide)
	_crash.stream = _load_or_make("hull_crash", _make_crash)
	_crash.volume_db = -8.0
	_stroke.max_polyphony = 4
	_boost.max_polyphony = 4
	_stroke.volume_db = -14.0
	_glide.volume_db = -60.0
	for player: AudioStreamPlayer in [_stroke, _boost, _glide, _crash]:
		add_child(player)
	_glide.finished.connect(_glide.play)
	_glide.play()


func _physics_process(delta: float) -> void:
	var boat := get_parent()
	var feel: Resource = boat.tuning
	_boost_rumble_left -= delta
	for stroke: RefCounted in [boat.left, boat.right]:
		if stroke.entered_water:
			_stroke.pitch_scale = randf_range(0.9, 1.1)
			_stroke.play()
			if _boost_rumble_left <= 0.0:
				_rumble(feel.stroke_rumble_strength, 0.0, feel.stroke_rumble_seconds)
		if stroke.boost_quality > 0.1:
			_boost.volume_db = lerpf(-24.0, -12.0, stroke.boost_quality)
			_boost.pitch_scale = lerpf(0.9, 1.1, stroke.boost_quality)
			_boost.play()
			_rumble(0.1, feel.boost_rumble_strength * stroke.boost_quality, feel.boost_rumble_seconds)
			_boost_rumble_left = feel.boost_rumble_seconds
	var speed: float = absf(boat.forward_speed())
	_glide.volume_db = lerpf(-50.0, -20.0, clampf(speed / 4.0, 0.0, 1.0))


## A thud for hitting something solid.
func crash() -> void:
	_crash.pitch_scale = randf_range(0.9, 1.1)
	_crash.play()
	_rumble(0.25, 0.4, 0.3)
	_boost_rumble_left = 0.3


func _rumble(weak: float, strong: float, seconds: float) -> void:
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		Input.start_joy_vibration(pads[0], weak, strong, seconds)


func _load_or_make(file: String, make: Callable) -> AudioStream:
	for extension in ["ogg", "wav"]:
		var path := "res://audio/sfx/%s.%s" % [file, extension]
		if ResourceLoader.exists(path):
			return load(path)
	return make.call()


func _make_splash() -> AudioStreamWAV:
	var smooth := [0.0]
	return _render(0.4, func(t: float) -> float:
		smooth[0] = lerpf(smooth[0], randf_range(-1.0, 1.0), 0.25)
		return smooth[0] * minf(t / 0.03, 1.0) * exp(-t * 9.0) * 1.6)


func _make_boost() -> AudioStreamWAV:
	return _render(0.5, func(t: float) -> float:
		return (sin(TAU * 392.0 * t) + 0.5 * sin(TAU * 587.0 * t)) * minf(t / 0.01, 1.0) * exp(-t * 8.0) * 0.5)


func _make_crash() -> AudioStreamWAV:
	return _render(0.35, func(t: float) -> float:
		return (sin(TAU * 85.0 * t) + 0.4 * sin(TAU * 190.0 * t)) * minf(t / 0.004, 1.0) * exp(-t * 14.0) * 0.7)


func _make_glide() -> AudioStreamWAV:
	var smooth := [0.0]
	var sound := _render(3.0, func(t: float) -> float:
		smooth[0] = lerpf(smooth[0], randf_range(-1.0, 1.0), 0.06)
		return smooth[0] * minf(minf(t, 3.0 - t) / 0.3, 1.0) * 2.5)
	sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
	sound.loop_end = int(3.0 * RATE)
	return sound


func _render(seconds: float, sample_at: Callable) -> AudioStreamWAV:
	var count := int(seconds * RATE)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		var value: float = clampf(sample_at.call(float(i) / RATE), -1.0, 1.0)
		bytes.encode_s16(i * 2, int(value * 32000.0))
	var sound := AudioStreamWAV.new()
	sound.format = AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate = RATE
	sound.data = bytes
	return sound
