extends RefCounted
## Two boats nudge each other apart when they touch. Nobody loses the speed a real crash costs.

## The hull as circles: metres in front of the boat's middle, radius.
const HULL: Array[Vector2] = [Vector2(1.6, 0.35), Vector2(0.6, 0.6), Vector2(-0.5, 0.62), Vector2(-1.2, 0.55)]
const HULL_REACH := 2.0


## Returns how fast they came together, or 0 if they did not touch.
static func separate(a: Node3D, b: Node3D) -> float:
	if Vector2(a.position.x - b.position.x, a.position.z - b.position.z).length() > HULL_REACH * 2.0:
		return 0.0
	var hardest := 0.0
	for circle_a in HULL:
		for circle_b in HULL:
			var arm_a := _arm(a, circle_a)
			var arm_b := _arm(b, circle_b)
			var apart := a.position + arm_a - b.position - arm_b
			apart.y = 0.0
			var gap := apart.length()
			var overlap := circle_a.y + circle_b.y - gap
			if overlap <= 0.0 or gap < 0.001:
				continue
			var out := apart / gap
			a.position += out * overlap * 0.5
			b.position -= out * overlap * 0.5
			var impact: float = (b.velocity - a.velocity).dot(out)
			if impact > 0.0:
				hardest = maxf(hardest, impact)
				a.velocity += out * impact * 0.6
				b.velocity -= out * impact * 0.6
				a.turn_speed += arm_a.cross(out).y * impact * 0.08
				b.turn_speed -= arm_b.cross(out).y * impact * 0.08
	return hardest


static func _arm(boat: Node3D, circle: Vector2) -> Vector3:
	return Vector3(-sin(boat.heading), 0, -cos(boat.heading)) * circle.x
