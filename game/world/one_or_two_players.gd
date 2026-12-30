extends Node3D
## Sets the lake or the race up for one player, or for two sharing the screen. F3 switches, starting over.
## Esc goes back to the menu. The scenes hold only player 1's things. Player 2 gets copies.

const PlayerDevices := preload("res://player/player_devices.gd")
const SplitScreen := preload("res://player/split_screen.gd")
const Bumping := preload("res://boat/boat_bumping.gd")
const Connection := preload("res://online/race_connection.gd")

const SPACE_BETWEEN_BOATS := 5.0
const SMALLEST_THUD := 0.6  ## Metres per second. Gentler touches are silent.

## Remembered while the scene reloads. Can be turned on when starting the game: -- two-players
static var two_players := "two-players" in OS.get_cmdline_user_args()

var _boats: Array[Node3D] = []


## Runs before anything in the scene is ready, so the copies set themselves up like the originals.
func _enter_tree() -> void:
	if two_players and _boats.is_empty():
		_add_second_player()


func _add_second_player() -> void:
	var boat: Node3D = $Boat
	var other_boat: Node3D = boat.duplicate()
	other_boat.name = "Boat2"
	boat.add_sibling(other_boat)
	other_boat.position.x += SPACE_BETWEEN_BOATS
	_boats = [boat, other_boat]
	var devices := PlayerDevices.new()
	for player in 2:
		var controls := _boats[player].get_node("ControllerInput")
		controls.devices = devices
		controls.player = player

	var help: Node = $Interface
	var other_help := help.duplicate()
	other_help.boat = other_boat
	var displays: Array[Array] = [[help], [other_help]]
	add_child(other_help)

	var races: Array[Node] = []
	if has_node("Race"):
		races = _add_second_race(other_boat)
		for player in 2:
			var race_display := races[player].get_node("RaceDisplay")
			race_display.race = races[player]
			displays[player].append(race_display)

	var screen := SplitScreen.new()
	screen.name = "SplitScreen"
	add_child(screen)
	for player in 2:
		var shown: Array[Node] = []
		shown.assign(displays[player])
		screen.show_player(player, _boats[player], shown)
	if not races.is_empty():
		_hide_ghosts.call_deferred(screen, races)


func _add_second_race(other_boat: Node3D) -> Array[Node]:
	var race: Node = $Race
	var other_race := race.duplicate()
	other_race.name = "Race2"
	other_race.boat = other_boat
	other_race.get_node("RaceDisplay").boat = other_boat
	other_race.get_node("CourseShapes").free()  # One set of buoys is enough.
	race.other = other_race
	other_race.other = race
	race.start_right = -SPACE_BETWEEN_BOATS * 0.5
	other_race.start_right = SPACE_BETWEEN_BOATS * 0.5
	race.add_sibling(other_race)
	return [race, other_race]


## Each player sees only the ghost that started with them. Waits until the ghosts have built themselves.
func _hide_ghosts(screen: SplitScreen, races: Array[Node]) -> void:
	for player in 2:
		screen.show_only_to(player, races[player].get_node("Ghost"))


func _physics_process(_delta: float) -> void:
	if _boats.size() < 2:
		return
	if Bumping.separate(_boats[0], _boats[1]) > SMALLEST_THUD:
		for boat in _boats:
			boat.get_node("Sounds").crash()


func _input(event: InputEvent) -> void:
	if _is_leaving(event):
		get_tree().change_scene_to_file.call_deferred("res://ui/main_menu.tscn")
		set_process_input(false)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3 and Connection.current == null:
		two_players = not two_players
		get_tree().reload_current_scene.call_deferred()


## Esc, or Back and Start together on a controller.
func _is_leaving(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE
	return event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_BACK, JOY_BUTTON_START] \
		and Input.is_joy_button_pressed(event.device, JOY_BUTTON_BACK) and Input.is_joy_button_pressed(event.device, JOY_BUTTON_START)
