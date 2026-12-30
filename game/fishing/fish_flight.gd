extends RefCounted
## Flying a tired fish out of the water, as a showier choice than the net.
##
## Push the left stick forward to dip the rod and load it, then yank it back to launch.
## In the air, rolling the right stick flips the fish. Press the net button as it arrives to catch it.
## A weak yank only flops it closer. A missed catch sails over the boat, still hooked.

enum { FLYING, CAUGHT, MISSED }

const REACH := 9.0  ## Metres. The fish has to be this close, and tired.
const LOAD_SECONDS := 0.6
const SLOWEST_YANK := 0.45  ## Seconds from forward to back. Slower than this is not a yank.
const QUICKEST_YANK := 0.1
const CATCH_WINDOW := 0.2  ## Seconds either side of its arrival.
const PERFECT_CATCH := 0.06
const HEAVY := 15.0  ## Kilos that take nearly everything the rod has.

var load := 0.0  ## How far the rod is bent down, from 0 to 1.
var power := 0.0  ## Of the latest yank, from 0 to 1.
var time := 0.0
var seconds := 1.5  ## Until the fish reaches the boat.
var turns := 0.0  ## How far the fish has spun.
var is_perfect := false
var has_grabbed := false  ## One try per flight.

var _since_down := 99.0


static func power_needed(kilos: float) -> float:
	return lerpf(0.3, 0.8, clampf(kilos / HEAVY, 0.0, 1.0))


## Before the launch. Returns true on the step the fish is yanked.
func load_rod(delta: float, stick: Vector2) -> bool:
	if stick.y < -0.6:
		load = minf(load + delta / LOAD_SECONDS, 1.0)
		_since_down = 0.0
		return false
	_since_down += delta
	if _since_down > SLOWEST_YANK:
		load = 0.0
		return false
	if stick.y > 0.6 and load > 0.15:
		power = load * lerpf(1.0, 0.6, smoothstep(QUICKEST_YANK, SLOWEST_YANK, _since_down))
		load = 0.0
		_since_down = 99.0
		return true
	return false


func launch() -> void:
	time = 0.0
	turns = 0.0
	is_perfect = false
	has_grabbed = false
	seconds = 1.2 + 0.6 * power  # A stronger yank hangs longer, with room for more flips.


func height() -> float:
	return 1.6 + 2.4 * power


## Whole flips, forgiving the last little bit.
func flips() -> int:
	return floori(turns + 0.15)


## In the air. Takes how far the reel stick rolled this step, in turns.
func step(delta: float, rolled: float, grabbed: bool) -> int:
	time += delta
	if not has_grabbed:
		turns += rolled
		if grabbed:
			has_grabbed = true
			var error := absf(time - seconds)
			if error <= CATCH_WINDOW:
				is_perfect = error <= PERFECT_CATCH
				return CAUGHT
	return MISSED if time >= seconds + CATCH_WINDOW else FLYING


func praise() -> String:
	var parts := PackedStringArray()
	if flips() > 0:
		parts.append("%d flip%s" % [flips(), "" if flips() == 1 else "s"])
	parts.append("Perfect catch!" if is_perfect else "Nice catch!")
	return "  ".join(parts)
