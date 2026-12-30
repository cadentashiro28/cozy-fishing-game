extends SceneTree
## Things must float exactly on the water that is drawn.
## Run: godot --headless --path game --script res://tests/test_waves.gd

const Waves := preload("res://world/water/water_waves.gd")
const Hull := preload("res://boat/hull_placeholder_shape.gd")
const SHADER := "res://world/water/water_surface.gdshader"

var failures := 0


func _initialize() -> void:
	var shader := FileAccess.get_file_as_string(SHADER)
	var numbers := RegEx.create_from_string("gerstner\\(vec2\\(([-\\d.]+), ([-\\d.]+)\\), ([-\\d.]+), ([-\\d.]+), ([-\\d.]+), source\\)")
	var drawn := numbers.search_all(shader)
	check("the shader draws as many waves as the script has", drawn.size() == Waves.WAVES.size(), drawn.size())
	var tallest := 0.0
	var folding := 0.0
	for i in mini(drawn.size(), Waves.WAVES.size()):
		var wave := Waves.WAVES[i]
		var along: Vector2 = wave[0]
		var ours := [along.x, along.y, wave[1], wave[2], wave[3]]
		for part in 5:
			var theirs := drawn[i].get_string(part + 1).to_float()
			check("wave %d number %d matches the shader" % [i, part], is_equal_approx(theirs, ours[part]), theirs)
		tallest += wave[2]
		folding += along.length() * wave[3]
	check("waves stay under the boat's floor", tallest < Hull.FLOOR, tallest)
	check("crests never fold over", folding < 1.0, folding)

	# Move bits of water the way the shader does, then ask how high the water is where each one ended up.
	var worst := 0.0
	for i in 2000:
		var source := Vector2(randf_range(-150, 150), randf_range(-150, 150))
		var t := randf_range(0, 600)
		var height := 0.0
		for wave in Waves.WAVES:
			height += wave[2] * sin((wave[0] as Vector2).dot(source) + wave[1] * t)
		var ended := source + Waves._push(source, t)
		worst = maxf(worst, absf(Waves.height_at(ended.x, ended.y, t) - height))
	check("floating height is within 5 mm of the drawn water", worst < 0.005, worst)
	quit(1 if failures else 0)


func check(what: String, passed: bool, value: float) -> void:
	print("%s: %s (%.4f)" % ["ok" if passed else "FAILED", what, value])
	if not passed:
		failures += 1
