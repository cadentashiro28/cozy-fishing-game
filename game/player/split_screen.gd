extends CanvasLayer
## Two side-by-side views of the same lake, with a white bar between them.
## Each view copies the camera on one boat, and holds that player's own displays.

const BAR_WIDTH := 6.0

var _views: Array[SubViewport] = []
var _pictures: Array[TextureRect] = []
var _cameras: Array[Camera3D] = []
var _heads: Array[Camera3D] = []  ## The cameras on the boats, which these copy.
var _bar := ColorRect.new()


func _init() -> void:
	layer = -1
	for player in 2:
		var view := SubViewport.new()
		view.name = "View%d" % (player + 1)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		view.size_2d_override_stretch = true
		var camera := Camera3D.new()
		camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		view.add_child(camera)
		add_child(view)
		var picture := TextureRect.new()
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(picture)
		_views.append(view)
		_cameras.append(camera)
		_pictures.append(picture)
	_bar.color = Color.WHITE
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bar)


func _ready() -> void:
	var window := get_tree().root
	window.disable_3d = true  # Otherwise the whole lake is drawn a third time, unseen.
	for player in 2:
		_views[player].msaa_3d = window.msaa_3d
		_pictures[player].texture = _views[player].get_texture()
	window.size_changed.connect(_fit_window)
	_fit_window()


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


## Shows a boat's view on this player's side, with the displays drawn over it.
func show_player(player: int, boat: Node3D, displays: Array[Node]) -> void:
	_heads.append(boat.get_node("Head/Camera"))
	for display in displays:
		display.get_parent().remove_child(display)
		display.owner = null
		_views[player].add_child(display)


## Keeps something out of the other player's view. Both players start out seeing everything.
func show_only_to(player: int, thing: Node) -> void:
	var layer_number := 2 + player
	if thing is VisualInstance3D:
		thing.layers = 1 << (layer_number - 1)
	for child in thing.get_children():
		show_only_to(player, child)
	_cameras[1 - player].set_cull_mask_value(layer_number, false)


func _process(_delta: float) -> void:
	for player in 2:
		var head := _heads[player]
		var camera := _cameras[player]
		camera.global_transform = head.get_global_transform_interpolated()
		camera.fov = head.fov
		camera.near = head.near
		camera.far = head.far


## Draws at the window's real resolution, so nothing is blurry, while text keeps its usual size.
func _fit_window() -> void:
	var window := get_tree().root
	var whole := window.get_visible_rect().size
	var half := Vector2((whole.x - BAR_WIDTH) * 0.5, whole.y)
	var pixels_per_unit := window.get_final_transform().get_scale()
	for player in 2:
		_views[player].size = Vector2i((half * pixels_per_unit).round()).maxi(2)
		_views[player].size_2d_override = Vector2i(half.round()).maxi(2)
		_pictures[player].position = Vector2(player * (half.x + BAR_WIDTH), 0)
		_pictures[player].size = half
	_bar.position = Vector2(half.x, 0)
	_bar.size = Vector2(BAR_WIDTH, whole.y)
