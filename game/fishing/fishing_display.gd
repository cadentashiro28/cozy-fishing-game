extends Control
## What to do right now, how tight the line is, and which face button would help.

const Rigging := preload("res://fishing/bait_rigging.gd")

const LIGHT := Color("fbf6ea")
const DARK := Color(0.08, 0.2, 0.25)
const GREEN := Color("7fd06b")
const YELLOW := Color("ffd23d")
const RED := Color("ff2a1f")
const FACES := [Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0), Vector2(0, -1)]  ## Bottom, right, left, top.
const FACE_KEYS := ["K", "L", "J", "I"]
const FROM_CORNER := Vector2(-150, -350)  ## Above the thumbsticks.

const PAD_TIPS := {
	away = "Bottom button: take out the rod",
	ready = "Cast: hold the right trigger, pull the left stick back,\nflick the right stick forward, then let the trigger go.\nBumpers: aim left or right. D-pad: creep and steer",
	waiting = "Roll the right stick slowly to swim the lure.\nFlick the left stick sideways to twitch it.\nLeft trigger: sink. Right trigger: hold depth.\nWhen the float goes under,\npull the left stick back!",
	fighting = "Lean the left stick away from the fish.\nPull back, then reel.\nRoll the right stick: reel.\nRight trigger: tighten. Left trigger: give line.\nBumpers: dig in an oar",
	caught = "",
	soaring = "Roll the right stick: flip the fish.\nLeft face button: catch it as the rings meet",
	rigging = "Move the left stick to the green dot.\nHold the right trigger and trace the path.\nLet go of the trigger at the end.\nBumpers: change lure",
}
const KEY_TIPS := {
	away = "K: take out the rod",
	ready = "Cast: hold Space and S, tap O to throw,\nthen let Space go.\nQ E: aim left or right. Arrows: creep and steer",
	waiting = "Hold O to swim the lure. A D: twitch it.\nShift: sink. Space: hold depth.\nWhen the float goes under, press S!",
	fighting = "A D: lean away from the fish.\nS: pull back, then reel.\nO: reel. Space: tighten. Shift: give line.\nQ E: dig in an oar",
	caught = "",
	soaring = "Hold O: flip the fish.\nJ: catch it as the rings meet",
	rigging = "Move to the green dot with W A S D.\nHold Space and trace the path.\nLet go of Space at the end.\nQ E: change lure",
}

var _tips := Label.new()
var _message := Label.new()
var _tally := Label.new()
var _message_size := 30


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for label: Label in [_tips, _message, _tally]:
		label.add_theme_color_override("font_outline_color", DARK)
		label.add_theme_constant_override("outline_size", 7)
		label.add_theme_font_size_override("font_size", 18)
		add_child(label)
	_message.add_theme_font_size_override("font_size", _message_size)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _fishing() -> Node3D:
	return get_parent().boat.get_node("Fishing")


func _controls() -> Node:
	return get_parent().boat.get_node("ControllerInput")


func _process(_delta: float) -> void:
	var fishing := _fishing()
	var is_paddling: bool = fishing.state == fishing.State.AWAY
	get_parent().show_help(is_paddling)
	var phase: String = ["away", "ready", "ready", "waiting", "fighting", "caught", "rigging", "soaring"][fishing.state]
	_tips.text = (PAD_TIPS if _controls().pad() >= 0 else KEY_TIPS)[phase]
	_tips.reset_size()
	_tips.position = Vector2(28, size.y - _tips.size.y - 24)
	_message.text = fishing.message
	_message.modulate.a = clampf(fishing.message_left * 2.0, 0.0, 1.0) if fishing.state != fishing.State.RIGGING else 0.0
	if fishing.state == fishing.State.CAUGHT:
		_message.text = "%s, %.1f kg\n%s" % [fishing.fish.species.name, fishing.fish.weight, fishing.catch_praise]
		_message.modulate.a = 1.0
	_message.size = Vector2(minf(size.x - 40, 700), 90)
	_message.position = Vector2((size.x - _message.size.x) * 0.5, size.y * (0.05 if fishing.state == fishing.State.CAUGHT else 0.3))
	var tally: Dictionary = fishing.tally
	_tally.text = "Lure: %s\nBait: %s\nCat %d   Wall %d   Released %d" % [fishing.Species.LURES[fishing.lure], _bait_words(fishing), tally.cat, tally.wall, tally.freed]
	if fishing.best_flips > 0:
		_tally.text += "\nBest flight: %d flip%s" % [fishing.best_flips, "" if fishing.best_flips == 1 else "s"]
	_tally.visible = not is_paddling
	_tally.reset_size()
	_tally.position = Vector2(size.x - _tally.size.x - 28, size.y - _tally.size.y - 24)
	if size.x < 800.0:
		_tips.position.y -= _tally.size.y + 6.0  # Half a screen is too narrow for both side by side.
	queue_redraw()


func _draw() -> void:
	var fishing := _fishing()
	var words := _face_words(fishing)
	if fishing.state != fishing.State.AWAY:
		_draw_faces(size + FROM_CORNER, words, fishing)
	if fishing.state == fishing.State.RIGGING:
		_draw_bench(fishing)
	elif fishing.state == fishing.State.SOARING:
		_draw_flight(fishing)
	elif fishing.state == fishing.State.FIGHTING:
		_draw_tension(fishing.fight)
		if fishing.fight.can_fly(fishing.Flight.REACH):
			_draw_load(fishing)
	elif fishing.state == fishing.State.WAITING:
		_write(Vector2(size.x * 0.5, 40), "%d m out, %.1f m deep" % [roundi(fishing.lure_position.distance_to(get_parent().boat.position)), fishing.lure_depth], LIGHT)
		if fishing.bite_left > 0.0:
			_write(Vector2(size.x * 0.5, size.y * 0.3), "Pull back!", YELLOW, 40)


## Tired and close: it can be flown in. The bar fills while the rod is pushed down.
func _draw_load(fishing: Node3D) -> void:
	var at := Vector2(size.x * 0.5, size.y * 0.16)
	var push := "Hold the left stick forward, then yank it back to fly it in!" if _controls().pad() >= 0 else "Hold W, then hit S to fly it in!"
	_write(at, push, LIGHT, 18)
	var needed: float = fishing.Flight.power_needed(fishing.fight.weight)
	var load: float = fishing.flight.load
	if load <= 0.0:
		return
	var bar := Rect2(at + Vector2(-90, 14), Vector2(180, 12))
	draw_rect(bar.grow(3), Color(DARK, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * load, bar.size.y)), GREEN if load >= needed else YELLOW)
	draw_rect(Rect2(bar.position + Vector2(bar.size.x * needed - 1, -4), Vector2(3, 20)), LIGHT)


## A ring closes on the fish as it arrives. Catch it when the rings meet.
func _draw_flight(fishing: Node3D) -> void:
	if not fishing.is_catchable():
		return
	var flight: RefCounted = fishing.flight
	var left: float = flight.seconds - flight.time
	var middle := size * Vector2(0.5, 0.42)
	var color := GREEN if absf(left) <= flight.CATCH_WINDOW else LIGHT
	draw_arc(middle, 46.0, 0.0, TAU, 48, color, 5.0, true)
	draw_arc(middle, 46.0 + maxf(left, 0.0) * 150.0, 0.0, TAU, 64, Color(color, 0.8), 3.0, true)
	if absf(left) <= flight.CATCH_WINDOW:
		_write(middle + Vector2(0, 90), "Catch it!", YELLOW, 32)
	var flips: int = flight.flips()
	_write(Vector2(size.x * 0.5, 56), "%d flip%s" % [flips, "" if flips == 1 else "s"] if flips > 0 else "Roll the reel to flip it!", YELLOW if flips > 0 else LIGHT, 34 if flips > 0 else 22)


func _bait_words(fishing: Node3D) -> String:
	if fishing.bait <= 0.0:
		return "none"
	return "%d%%%s" % [roundi(fishing.bait * 100.0), ", boosted" if fishing.is_boosted() else ""]


## The bait bench: a hook, the path to trace, and the thread laid down so far.
func _draw_bench(fishing: Node3D) -> void:
	var rigging: Rigging = fishing.rigging
	var reach := minf(size.x * 0.22, 165.0)
	var middle := Vector2(size.x * 0.5, 100.0 + reach)
	if size.x < 800.0:
		reach = 125.0  # Half a screen: move over, clear of the face buttons.
		middle = Vector2(reach + 50.0, 100.0 + reach)
	draw_circle(middle, reach + 26.0, Color(DARK, 0.82))
	draw_arc(middle, reach + 26.0, 0.0, TAU, 72, Color(LIGHT, 0.6), 3.0, true)
	_draw_hook(middle, reach)
	_write(Vector2(middle.x, 48), "< %s >" % fishing.Species.LURES[rigging.lure], LIGHT, 26)

	var path := Rigging.path_of(rigging.lure)
	if rigging.can_see_path():
		var line := PackedVector2Array()
		for at in path:
			line.append(middle + at * reach)
		draw_polyline(line, Color(YELLOW, 0.4), 12.0, true)
		if not rigging.is_drawing and not rigging.is_graded:
			# A bead runs along the path to show which way to go.
			var bead := fposmod(Time.get_ticks_msec() / 2600.0, 1.0)
			draw_circle(line[int(bead * (line.size() - 1))], 8.0, YELLOW)
	draw_circle(middle + path[0] * reach, 10.0, GREEN)
	draw_circle(middle + path[-1] * reach, 7.0, Color(LIGHT, 0.7) if rigging.can_see_path() else Color(LIGHT, 0.0))

	for i in rigging.trail.size() - 1:
		var color := LIGHT  # Traced blind, it says nothing until the end.
		if rigging.can_see_path():
			var off := Rigging.distance_to_line(rigging.trail[i + 1], path)
			color = GREEN.lerp(RED, smoothstep(Rigging.FLAWLESS, Rigging.HOPELESS, off))
		draw_line(middle + rigging.trail[i] * reach, middle + rigging.trail[i + 1] * reach, color, 5.0, true)
	draw_circle(middle + rigging.tip * reach, 9.0, DARK)
	draw_circle(middle + rigging.tip * reach, 7.0, LIGHT)

	var under := Vector2(middle.x, middle.y + reach + 58.0)
	if rigging.is_graded:
		var worth := rigging.execution()
		var words := "%d%%. Boosted bait!" % roundi(worth * 100.0) if worth > Rigging.GUIDED_LIMIT else "%d%%" % roundi(worth * 100.0)
		_write(under, words, YELLOW if worth > Rigging.GUIDED_LIMIT else LIGHT, 30)
	elif rigging.guide_on:
		_write(under, "With the guide: 50% at most", LIGHT, 20)
	else:
		_write(under, "From memory: up to 100%", YELLOW, 20)


func _draw_hook(middle: Vector2, reach: float) -> void:
	var points := PackedVector2Array([Vector2(0.25, -1.0), Vector2(0.25, 0.45)])
	for i in 13:
		points.append(Vector2(-0.1, 0.45) + Vector2.from_angle(i / 12.0 * PI) * 0.35)
	points.append(Vector2(-0.45, 0.2))
	points.append(Vector2(-0.3, 0.36))
	for i in points.size():
		points[i] = middle + points[i] * reach
	draw_polyline(points, Color(LIGHT, 0.16), 9.0, true)


## What each face button does now, in the order bottom, right, left, top.
func _face_words(fishing: Node3D) -> Array:
	match fishing.state:
		fishing.State.READY:
			return ["", "Put away", "Bait or change lure", "Scatter bait" if fishing.bait_wait <= 0.0 else ""]
		fishing.State.WAITING:
			return ["", "Pull it in", "", ""]
		fishing.State.FIGHTING:
			return ["Bow", "Knock", "Net", "Lift"]
		fishing.State.RIGGING:
			var is_done: bool = fishing.rigging.is_graded
			return ["Put it on" if is_done else "", "Back", "", "Trace it blind" if fishing.rigging.guide_on else "Show the guide"]
		fishing.State.SOARING:
			return ["", "", "Catch!", ""]
		fishing.State.CAUGHT:
			return ["Save for the cat", "Release", "", "Mount it"]
	return ["", "", "", ""]


func _draw_faces(middle: Vector2, words: Array, fishing: Node3D) -> void:
	var wanted: int = fishing.fight.wanted_button() if fishing.state == fishing.State.FIGHTING else -1
	if fishing.state == fishing.State.SOARING and fishing.is_catchable():
		wanted = 2
	var has_pad: bool = _controls().pad() >= 0
	for i in 4:
		var at: Vector2 = middle + FACES[i] * 27.0
		var is_on: bool = words[i] != "" and (wanted == i or fishing.state != fishing.State.FIGHTING)
		var is_urgent := wanted == i
		draw_circle(at, 17.0 if is_urgent else 13.0, DARK)
		draw_circle(at, 14.0 if is_urgent else 11.0, YELLOW if is_urgent else Color(LIGHT, 1.0 if is_on else 0.3))
		if not has_pad:
			_write(at + Vector2(0, 6), FACE_KEYS[i], DARK, 16, false)
		if words[i] == "" or (fishing.state == fishing.State.FIGHTING and not is_urgent):
			continue
		if i == 0 or i == 3:
			_write(at + Vector2(0, 36 if i == 0 else -22), words[i], YELLOW if is_urgent else LIGHT, 18)
		else:
			var width := _width(words[i], 18)
			_write(at + Vector2((22 + width * 0.5) * FACES[i].x, 6), words[i], YELLOW if is_urgent else LIGHT, 18)
	if wanted >= 0 and fishing.state == fishing.State.FIGHTING:
		var hint: String = {0: "It's leaping!", 1: "It's sulking. Knock steadily, three times", 2: "Close enough!", 3: "Weeds! Hold the rod high"}[wanted]
		_write(Vector2(size.x * 0.5, size.y * 0.24), hint, YELLOW, 26)


func _draw_tension(fight: RefCounted) -> void:
	var width := minf(size.x * 0.6, 420.0)
	var from := Vector2((size.x - width) * 0.5, 34)
	draw_rect(Rect2(from - Vector2(4, 4), Vector2(width + 8, 26)), Color(DARK, 0.7))
	# The bar runs a little past the breaking point, which the notch marks.
	var tension := clampf(fight.tension / 1.25, 0.0, 1.0)
	var color := YELLOW if fight.tension < 0.15 else GREEN.lerp(YELLOW, smoothstep(0.7, 0.95, fight.tension)).lerp(RED, smoothstep(0.95, 1.05, fight.tension))
	draw_rect(Rect2(from, Vector2(width * tension, 18)), color)
	draw_rect(Rect2(from + Vector2(width * 0.8 - 1, -4), Vector2(3, 26)), LIGHT)
	if fight.strain > 0.02:
		draw_rect(Rect2(from + Vector2(0, 22), Vector2(width * minf(fight.strain, 1.0), 5)), RED)
	var words := "Line %d m   Fish tired %d%%" % [roundi(fight.distance), roundi((1.0 - fight.stamina) * 100.0)]
	if fight.tension < 0.12:
		words = "Too slack! Reel or lift"
	elif fight.tension > 1.0:
		words = "Too tight! Ease off"
	_write(Vector2(size.x * 0.5, 84), words, LIGHT)
	# An arrow for which way the fish swims, so leaning against it is readable.
	var side := Vector2(fight.side, 0)
	var at := Vector2(size.x * 0.5 + fight.side * (width * 0.5 + 24), 43)
	draw_colored_polygon(PackedVector2Array([at + side * 12, at + Vector2(-fight.side * 6, -11), at + Vector2(-fight.side * 6, 11)]), LIGHT)


func _width(words: String, font_size: int) -> float:
	return get_theme_default_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


func _write(middle: Vector2, words: String, color: Color, font_size := 20, outlined := true) -> void:
	var at := middle - Vector2(_width(words, font_size) * 0.5, 0)
	if outlined:
		draw_string_outline(get_theme_default_font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 7, DARK)
	draw_string(get_theme_default_font(), at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
