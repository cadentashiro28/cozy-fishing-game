extends Control
## Shows both sticks live. Squeezing a trigger starts a red arc where the stick is, and the stick
## draws it along the ring until the trigger is released. Each end is colored by its
## timing: red is spot on, orange is a partial boost, yellow is little or none.
## The fixed notches mark where to squeeze (top) and release (bottom).
## F2 hides or shows the overlay.

const RADIUS := 46.0
const DOT := 11.0
const LIGHT := Color("fbf6ea")
const DARK := Color(0.08, 0.2, 0.25)
const RED := Color("ff2a1f")
const ORANGE := Color("ff961f")
const YELLOW := Color("ffec4d")
const ORANGE_TIMING := 0.6  ## The share of a full boost that shows as pure orange.
const NOTCH := 9.0
const LEFT_CENTER := Vector2(-204, -204)  ## From the bottom right corner, clear of the race display.
const RIGHT_CENTER := Vector2(-84, -204)

var _toggle_was_down := false
var _left_arc := BoostArc.new()
var _right_arc := BoostArc.new()


## The part of the ring a stick has covered since its trigger was squeezed.
class BoostArc:
	const FADE_SECONDS := 0.5
	const SMALLEST_PUSH := 0.45  ## Closer to the center than this, a stick has no clear direction.

	var start := 0.0
	var swept := 0.0  ## Radians. Clockwise is positive.
	var squeeze_timing := 0.0
	var release_timing := 0.0
	var is_held := false
	var strength := 0.0  ## 1 while held, then fades to 0 after the release.

	var _has_start := false
	var _angle := 0.0

	func step(delta: float, stick: Vector2, down: bool, squeeze := 1.0, release := 1.0) -> void:
		var released := is_held and not down
		if down and not is_held:
			_has_start = false
			swept = 0.0
			strength = 0.0
		is_held = down
		squeeze_timing = squeeze if down else squeeze_timing
		release_timing = release if released else release_timing
		if not down and not released:
			strength = maxf(strength - delta / FADE_SECONDS, 0.0)
			return
		if stick.length() < SMALLEST_PUSH:
			return
		if not _has_start:
			_has_start = true
			start = stick.angle()
			_angle = start
			strength = 1.0
		swept = clampf(swept + wrapf(stick.angle() - _angle, -PI, PI), -TAU, TAU)
		_angle = stick.angle()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	var toggle := Input.is_physical_key_pressed(KEY_F2)
	if toggle and not _toggle_was_down:
		visible = not visible
	_toggle_was_down = toggle
	queue_redraw()


func _physics_process(delta: float) -> void:
	var boat: Node3D = get_parent().boat
	var controls: Node = boat.get_node("ControllerInput")
	_left_arc.step(delta, controls.left_stick, boat.left.trigger_down, boat.left.squeeze_timing, boat.left.release_timing)
	_right_arc.step(delta, controls.right_stick, boat.right.trigger_down, boat.right.squeeze_timing, boat.right.release_timing)


func _draw() -> void:
	var boat: Node3D = get_parent().boat
	var controls: Node = boat.get_node("ControllerInput")
	_draw_stick(size + LEFT_CENTER, controls.left_stick, _left_arc, boat.left.release_cue())
	_draw_stick(size + RIGHT_CENTER, controls.right_stick, _right_arc, boat.right.release_cue())


func _draw_stick(center: Vector2, stick: Vector2, arc: BoostArc, cue: float) -> void:
	draw_circle(center, RADIUS, Color(DARK, 0.35))
	draw_arc(center, RADIUS, 0.0, TAU, 64, Color(LIGHT, 0.45), 3.0, true)
	if not get_parent().boat.get_node("ControllerInput").hands_busy:
		_draw_notch(center, -PI * 0.5)
		_draw_notch(center, PI * 0.5, cue * cue)
	if arc.strength > 0.0:
		_draw_boost(center, arc)
	var dot := center + stick.limit_length(1.0) * (RADIUS - DOT)
	draw_circle(dot, DOT + 2.0, DARK)
	draw_circle(dot, DOT, LIGHT)


## While held, the arc shows the squeeze timing. The release then blends in from the other end.
func _draw_boost(center: Vector2, arc: BoostArc) -> void:
	var first := Color(timing_color(arc.squeeze_timing), arc.strength)
	var last := first if arc.is_held else Color(timing_color(arc.release_timing), arc.strength)
	if absf(arc.swept) > 0.01:
		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for i in 49:
			var along := i / 48.0
			points.append(center + Vector2.from_angle(arc.start + arc.swept * along) * RADIUS)
			colors.append(first.lerp(last, along))
		draw_polyline_colors(points, colors, 8.0, true)


## A small triangle outside the ring, pointing in at it. It grows and reddens as its moment comes.
func _draw_notch(center: Vector2, angle: float, soon := 0.0) -> void:
	var out := Vector2.from_angle(angle)
	var across := out.orthogonal() * NOTCH * (0.6 + 0.6 * soon)
	var tip := center + out * (RADIUS + 5.0)
	var base := tip + out * NOTCH * (1.0 + 0.8 * soon)
	var corners := PackedVector2Array([tip, base + across, base - across])
	draw_colored_polygon(corners, LIGHT.lerp(RED, soon))
	corners.append(tip)
	draw_polyline(corners, DARK, 1.5, true)


static func timing_color(timing: float) -> Color:
	if timing < ORANGE_TIMING:
		return YELLOW.lerp(ORANGE, timing / ORANGE_TIMING)
	return ORANGE.lerp(RED, (timing - ORANGE_TIMING) / (1.0 - ORANGE_TIMING))
