extends RefCounted
## Wave heights for floating things. Must match water_surface.gdshader.


static func time() -> float:
	return Time.get_ticks_msec() / 1000.0


static func height_at(x: float, z: float, t: float) -> float:
	return (0.05 * sin(x * 0.35 + t * 0.9)
		+ 0.04 * sin(z * 0.5 - t * 1.1 + x * 0.15)
		+ 0.02 * sin((x + z) * 0.9 + t * 1.7))
