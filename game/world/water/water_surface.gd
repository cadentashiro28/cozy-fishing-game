extends Node3D
## Lays the water out in tiles, and keeps the visible waves in step with the ones the boat floats on.
## Tiles behind the camera are skipped, and there are none where the land is always above the water.

const Waves := preload("res://world/water/water_waves.gd")
const Ground := preload("res://world/lake_ground_shape.gd")
const TILE := 48.0
const TILES_ACROSS := 7
const CELLS := 20  ## Facets along each side of a tile.
const DRY := 0.3  ## Ground higher than this never gets wet.

@export var look: ShaderMaterial


func _ready() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * TILE
	mesh.subdivide_width = CELLS - 1
	mesh.subdivide_depth = CELLS - 1
	for column in TILES_ACROSS:
		for row in TILES_ACROSS:
			var middle := Vector3(column - TILES_ACROSS / 2, 0, row - TILES_ACROSS / 2) * TILE
			if _is_dry(middle):
				continue
			var tile := MeshInstance3D.new()
			tile.mesh = mesh
			tile.material_override = look
			tile.position = middle
			tile.extra_cull_margin = 2.0  # Waves reach past the flat tile.
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(tile)


func _process(_delta: float) -> void:
	look.set_shader_parameter("wave_time", Waves.time())


func _is_dry(middle: Vector3) -> bool:
	for x in range(-24, 25, 4):
		for z in range(-24, 25, 4):
			if Ground.height_at(middle.x + x, middle.z + z) < DRY:
				return false
	return true
