extends SceneTree
## Photographs each kind of tree from a few sides, for drawing distant trees as flat pictures.
## Run again after changing the trees or the plant atlas. It needs a screen, so not with --headless.
## Run: godot --path game --script res://world/plants/bake_tree_impostors.gd
## Then: godot --headless --path game --import

const Plants := preload("res://world/plants/plant_shapes.gd")
const Atlas := preload("res://world/plants/plant_atlas_layout.gd")
const SHARPER := 4  ## Drawn this many times larger, then shrunk, so edges come out clean.

## Writes the same channels as the plant atlas, with the shade between branches included.
const PHOTO := "shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D atlas : filter_linear_mipmap, repeat_enable;
void fragment() {
	vec4 picture = texture(atlas, UV);
	if (picture.a < 0.5) { discard; }
	vec3 stored = clamp(vec3(picture.r * COLOR.r, picture.g, picture.b), 0.0, 1.0);
	// The screen will brighten this again, which leaves the numbers as they were.
	ALBEDO = mix(pow((stored + 0.055) / 1.055, vec3(2.4)), stored / 12.92, lessThan(stored, vec3(0.04045)));
}"


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var cell := Atlas.IMPOSTOR_CELL
	var view := SubViewport.new()
	view.size = cell * SHARPER
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = Atlas.IMPOSTOR_SIZE.y
	camera.position = Vector3(0, Atlas.IMPOSTOR_SIZE.y * 0.5 - Atlas.IMPOSTOR_SUNK, 20)
	view.add_child(camera)
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = PHOTO
	look.set_shader_parameter("atlas", Plants.ATLAS)
	var tree := MeshInstance3D.new()
	tree.material_override = look
	view.add_child(tree)

	var sheet := Image.create_empty(cell.x * Atlas.IMPOSTOR_SIDES, cell.y * Plants.TREES.size(), false, Image.FORMAT_RGBA8)
	for kind in Plants.TREES.size():
		tree.mesh = Plants.tree(kind, 1)
		for side in Atlas.IMPOSTOR_SIDES:
			tree.rotation.y = TAU * side / Atlas.IMPOSTOR_SIDES
			for wait in 3:
				await RenderingServer.frame_post_draw
			var photo := view.get_texture().get_image()
			photo.convert(Image.FORMAT_RGBA8)
			photo.fix_alpha_edges()
			photo.resize(cell.x, cell.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(photo, Rect2i(Vector2i.ZERO, cell), Vector2i(side, kind) * cell)
	sheet.fix_alpha_edges()
	sheet.save_png("res://world/textures/tree_impostors.png")
	quit()
