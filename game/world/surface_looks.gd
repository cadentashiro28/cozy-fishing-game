extends RefCounted
## What things are made of. Every solid placeholder shape gets its material here.

const WOOD := preload("res://world/textures/wood_grain_normal.png")
const BARK := preload("res://world/textures/bark_normal.png")
const STONE := preload("res://world/textures/stone_normal.png")


static func plain(color: Color) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.albedo_color = color
	look.roughness = 1.0
	return look


## Shows the colors painted onto a shape's corners, such as those from shape_builder.gd.
static func tinted(look: StandardMaterial3D) -> StandardMaterial3D:
	look.vertex_color_use_as_albedo = true
	look.vertex_color_is_srgb = true
	return look


## Grain runs along U. The size says how often the picture repeats.
static func wood(color: Color, size := Vector2.ONE) -> StandardMaterial3D:
	var look := _bumpy(color, WOOD, 0.5)
	look.uv1_scale = Vector3(size.x, size.y, 1.0)
	look.roughness = 0.7
	return look


## Ridges run along V, which is lengthwise on a cylinder.
static func bark(color: Color, size := Vector2.ONE) -> StandardMaterial3D:
	var look := _bumpy(color, BARK, 1.2)
	look.uv1_scale = Vector3(size.x, size.y, 1.0)
	return look


## Wraps around any shape, even one with no texture coordinates.
static func stone(color: Color) -> StandardMaterial3D:
	var look := _bumpy(color, STONE, 1.0)
	look.uv1_triplanar = true
	look.uv1_scale = Vector3.ONE * 0.6
	look.roughness = 0.9
	return look


static func _bumpy(color: Color, bumps: Texture2D, strength: float) -> StandardMaterial3D:
	var look := plain(color)
	look.normal_enabled = true
	look.normal_texture = bumps
	look.normal_scale = strength
	return look
