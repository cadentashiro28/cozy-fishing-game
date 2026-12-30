extends RefCounted
## Builds smooth solid shapes: turned on a lathe, stretched along a curve, or boxes with soft edges.
##
## Big faces decide how light falls across a corner, so flat parts look flat and only the edges
## look soft. SurfaceTool.generate_normals() counts a sliver as much as a whole wall.
##
## Paint is either a Color, or a function that takes a point and returns a Color.
## Use materials from surface_looks.gd's tinted(), which show these colors.

const SAME_SPOT := 0.0005  ## Metres. Corners this close share their light.

var place := Transform3D.IDENTITY  ## Moves and turns whatever is added next.
var grain_across := false  ## Bark's ridges run along V instead of U.

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _uvs := PackedVector2Array()
var _indices := PackedInt32Array()


static func shaded(color: Color, light: float) -> Color:
	return Color(color.r * light, color.g * light, color.b * light)


## A skin over rows of points. Every row needs the same number. Wood grain runs from row to row.
## Facing is the side an open sheet is seen from. Leave it out for a tube, which faces outward.
func add_sheet(rows: Array[PackedVector3Array], paint: Variant, facing := Vector3.ZERO) -> void:
	var across := rows[0].size()
	var widest := 0.0
	for row in rows:
		var width := 0.0
		for i in across - 1:
			width += row[i].distance_to(row[i + 1])
		widest = maxf(widest, width)

	# Work out which way is out, so callers never have to think about corner order.
	var outward := 0.0
	for r in rows.size() - 1:
		var middle := Vector3.ZERO
		for i in across - 1:
			middle += rows[r][i] / (across - 1)
		for i in across - 1:
			var tilt := _tilt(rows[r][i], rows[r + 1][i], rows[r + 1][i + 1], rows[r][i + 1])
			outward += tilt.dot(facing if facing != Vector3.ZERO else rows[r][i] - middle)
	var flip := outward < 0.0

	var light := {}
	for r in rows.size() - 1:
		for i in across - 1:
			var corners := [rows[r][i], rows[r + 1][i], rows[r + 1][i + 1], rows[r][i + 1]]
			var tilt := _tilt(corners[0], corners[1], corners[2], corners[3]) * (-1.0 if flip else 1.0)
			var counted := {}
			for corner: Vector3 in corners:
				var key := corner.snappedf(SAME_SPOT)
				if not counted.has(key):
					counted[key] = true
					light[key] = light.get(key, Vector3.ZERO) + tilt

	var first := _points.size()
	var along := 0.0
	for r in rows.size():
		if r > 0:
			along += rows[r][across / 2].distance_to(rows[r - 1][across / 2])
		for i in across:
			var point := rows[r][i]
			var over := widest * i / (across - 1)
			_add_point(point, light[point.snappedf(SAME_SPOT)], paint, Vector2(over, along) if grain_across else Vector2(along, over))
	for r in rows.size() - 1:
		for i in across - 1:
			var a := first + r * across + i
			var b := a + across
			_add_triangle(a, b, b + 1, flip)
			_add_triangle(a, b + 1, a + 1, flip)


## Turned on a lathe around the X axis. Each ring is how far along, then its radius.
func add_round(rings: Array[Vector2], sides: int, paint: Variant, facing := Vector3.ZERO) -> void:
	var rows: Array[PackedVector3Array] = []
	for ring in rings:
		var row := PackedVector3Array()
		for i in sides + 1:
			var angle := TAU * (i % sides) / sides
			row.append(Vector3(ring.x, cos(angle) * ring.y, sin(angle) * ring.y))
		rows.append(row)
	add_sheet(rows, paint, facing)


## A box with its edges cut off at an angle, so they catch the light.
func add_box(size: Vector3, at: Vector3, paint: Variant, bevel := 0.01) -> void:
	var half := size * 0.5
	bevel = minf(bevel, minf(half.x, minf(half.y, half.z)) * 0.9)
	var long := size.max_axis_index()
	var first := _points.size()
	# Three points at each corner, one for each face that meets there.
	for corner in 8:
		var out := _corner_direction(corner)
		for face in 3:
			var point := out * (half - Vector3.ONE * bevel)
			point[face] = out[face] * half[face]
			var normal := Vector3.ZERO
			normal[face] = out[face]
			var u := long if face != long else (long + 1) % 3
			_add_point(at + point, normal, paint, Vector2(point[u], point[3 - face - u]))
	for face in 3:
		var one := (face + 1) % 3
		var two := (face + 2) % 3
		for sign in 2:
			var start := sign << face
			_add_flat([start, start | 1 << one, start | 1 << one | 1 << two, start | 1 << two].map(
				func(corner: int) -> int: return first + corner * 3 + face), at)
			# The slanted strip between faces one and two, running along this axis.
			for other in 2:
				var low := sign << one | other << two
				var high := low | 1 << face
				_add_flat([first + low * 3 + one, first + high * 3 + one, first + high * 3 + two, first + low * 3 + two], at)
	for corner in 8:
		_add_flat([first + corner * 3, first + corner * 3 + 1, first + corner * 3 + 2], at)


## A straight bar with soft edges between two points.
func add_bar(from: Vector3, to: Vector3, thick: float, paint: Variant) -> void:
	var before := place
	var along := (to - from).normalized()
	var over := along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.BACK).normalized()
	place = before * Transform3D(Basis(along, over, along.cross(over)), (from + to) * 0.5)
	add_box(Vector3(from.distance_to(to), thick, thick), Vector3.ZERO, paint, thick * 0.25)
	place = before


## Finishes what was added so far with one material, and starts over for the next one.
func finish(look: Material, onto: ArrayMesh = null) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _points
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_INDEX] = _indices
	var tool := SurfaceTool.new()
	tool.create_from_arrays(arrays)
	tool.generate_tangents()
	tool.set_material(look)
	var mesh := tool.commit(onto)
	_points = PackedVector3Array()
	_normals = PackedVector3Array()
	_colors = PackedColorArray()
	_uvs = PackedVector2Array()
	_indices = PackedInt32Array()
	return mesh


func _add_point(point: Vector3, normal: Vector3, paint: Variant, uv: Vector2) -> void:
	_points.append(place * point)
	_normals.append((place.basis * normal).normalized() if normal != Vector3.ZERO else Vector3.UP)
	_colors.append(paint.call(point) if paint is Callable else paint)
	_uvs.append(uv)


## Skips triangles squashed to nothing, such as at the tip of a cone.
func _add_triangle(a: int, b: int, c: int, flip: bool) -> void:
	if _points[a].is_equal_approx(_points[b]) or _points[b].is_equal_approx(_points[c]) or _points[c].is_equal_approx(_points[a]):
		return
	_indices.append_array([a, c, b] if flip else [a, b, c])


## A flat face of a box, turned to face away from the box's middle.
func _add_flat(corners: Array, middle: Vector3) -> void:
	var a := _points[corners[0]]
	var normal := (_points[corners[2]] - a).cross(_points[corners[1]] - a)
	var flip := normal.dot(a - place * middle) < 0.0
	for i in range(1, corners.size() - 1):
		_add_triangle(corners[0], corners[i], corners[i + 1], flip)


## Which way a four-cornered face points. Its length is twice the face's area.
func _tilt(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Vector3:
	return (d - b).cross(c - a)


func _corner_direction(corner: int) -> Vector3:
	return Vector3(1 if corner & 1 else -1, 1 if corner & 2 else -1, 1 if corner & 4 else -1)
