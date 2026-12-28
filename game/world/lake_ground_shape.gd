extends RefCounted
## The one source of truth for where land and water are. Water level is y = 0.

const LAKE_RADIUS := 115.0
## Each island is x, z, radius.
const ISLANDS: Array[Vector3] = [Vector3(-28, 18, 13), Vector3(38, -14, 17), Vector3(-34, -52, 10)]


static func height_at(x: float, z: float) -> float:
	var distance := sqrt(x * x + z * z)
	var angle := atan2(z, x)
	var shore := LAKE_RADIUS + 10.0 * sin(angle * 3.0 + 0.7) + 5.0 * sin(angle * 7.0)
	var height := clampf((distance - shore) * 0.14, -4.0, 7.0)
	for island in ISLANDS:
		var from_center := Vector2(x - island.x, z - island.y).length()
		height = maxf(height, clampf((island.z - from_center) * 0.24, -4.0, 2.6))
	return height


static func toward_deep_water(x: float, z: float) -> Vector3:
	var slope_x := height_at(x + 0.5, z) - height_at(x - 0.5, z)
	var slope_z := height_at(x, z + 0.5) - height_at(x, z - 0.5)
	var downhill := Vector3(-slope_x, 0, -slope_z)
	return downhill.normalized() if downhill.length() > 0.001 else Vector3.ZERO
