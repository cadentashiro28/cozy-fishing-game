extends Node
## The program that connects racers. It runs without a window: row server.
##
## Each game moves its own boat, so paddling never waits for the network. The server passes positions
## along the moment they arrive, and owns the clock, the rooms, and the results.

const Messages := preload("res://online/online_messages.gd")
const Course := preload("res://race/race_course.gd")

const MOST_PLAYERS := 60
const COUNTDOWN_MS := 6000  ## Long enough for a slow computer to load the lake.
const LOOKS_PER_SECOND := 500  ## How often it checks for messages. Each wait adds to everyone's delay.
const MOST_MESSAGES_PER_SECOND := 150
const SECONDS_TO_SAY_HELLO := 5.0

enum { WAITING, RACING }

class Player extends RefCounted:
	var id := 0
	var name := ""  ## Empty until they say hello.
	var room: Room = null
	var paint := 0
	var finish := 0.0  ## Race time in seconds, or 0 while still racing.
	var messages := 0
	var waited := 0.0

class Room extends RefCounted:
	var code := ""
	var state := WAITING
	var laps := 1
	var track := 0
	var round := 0  ## Counts the races, so games can tell a new one has begun.
	var go_at := 0.0  ## On the server's clock.
	var players: Array[Player] = []  ## The first one is the host.

var rooms := {}
var players := {}

var _peer := ENetMultiplayerPeer.new()
var _second_left := 1.0


static func now() -> float:
	return Time.get_ticks_usec() / 1000.0


func listen(port: int) -> Error:
	var result := _peer.create_server(port, MOST_PLAYERS, 3)
	if result != OK:
		return result
	_peer.peer_connected.connect(_on_connected)
	_peer.peer_disconnected.connect(_on_disconnected)
	return OK


## Only for a program that does nothing else.
func take_over_program() -> void:
	Engine.max_fps = LOOKS_PER_SECOND
	Engine.physics_ticks_per_second = 5


func _exit_tree() -> void:
	_peer.close()


func _process(delta: float) -> void:
	if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_peer.poll()
	while _peer.get_available_packet_count() > 0:
		var from := _peer.get_packet_peer()
		_receive(from, _peer.get_packet())
	_peer.host.flush()

	_second_left -= delta
	if _second_left <= 0.0:
		_second_left = 1.0
		for player: Player in players.values():
			player.messages = 0
			player.waited += 1.0
			if player.name == "" and player.waited > SECONDS_TO_SAY_HELLO:
				_peer.disconnect_peer(player.id)


func _on_connected(id: int) -> void:
	var player := Player.new()
	player.id = id
	players[id] = player
	_peer.get_peer(id).set_timeout(32, 3000, 8000)


func _on_disconnected(id: int) -> void:
	var player: Player = players.get(id)
	players.erase(id)
	if player != null:
		_leave(player)


func _receive(id: int, bytes: PackedByteArray) -> void:
	var player: Player = players.get(id)
	if player == null or bytes.is_empty():
		return
	player.messages += 1
	if player.messages > MOST_MESSAGES_PER_SECOND or bytes.size() > Messages.BIGGEST_FROM_PLAYER:
		if player.messages == MOST_MESSAGES_PER_SECOND * 4:
			_peer.disconnect_peer(id)
		return
	if bytes[0] == Messages.MOVE:
		_pass_along(player, bytes)
		return
	var contents := Messages.unpack(bytes)
	if bytes[0] == Messages.HELLO:
		_greet(player, contents)
	elif player.name != "":
		match bytes[0]:
			Messages.PING: _send(player, Messages.pack(Messages.PONG, {sent = contents.get("sent"), server = now()}), true)
			Messages.CREATE: _create(player)
			Messages.JOIN: _join(player, contents.get("code"))
			Messages.START: _start(player, contents.get("laps"), contents.get("track"))
			Messages.FINISH: _finish(player, contents.get("seconds"))


func _greet(player: Player, contents: Dictionary) -> void:
	if contents.get("protocol") is not int or contents.protocol != Messages.PROTOCOL:
		var is_old: bool = contents.get("protocol") is int and contents.protocol < Messages.PROTOCOL
		_refuse(player, "Your game is out of date. Download the newest version." if is_old else "The race server is older than your game. It needs updating.")
		return
	player.name = Messages.clean_name(str(contents.get("name")))
	_send(player, Messages.pack(Messages.WELCOME, {id = player.id}))


func _create(player: Player) -> void:
	_leave(player)
	var room := Room.new()
	while room.code == "" or rooms.has(room.code):
		room.code = ""
		for i in Messages.CODE_LENGTH:
			room.code += Messages.CODE_LETTERS[randi() % Messages.CODE_LETTERS.length()]
	rooms[room.code] = room
	_enter(player, room)


func _join(player: Player, code: Variant) -> void:
	var room: Room = rooms.get(code) if code is String else null
	if room == null:
		_refuse(player, "No room has that code.")
	elif room == player.room:
		return
	elif room.players.size() >= Messages.MAX_RACERS:
		_refuse(player, "That room is full.")
	elif room.state == RACING:
		_refuse(player, "They are in the middle of a race. Try again when it ends.")
	else:
		_leave(player)
		_enter(player, room)


func _enter(player: Player, room: Room) -> void:
	var taken := room.players.map(func(other: Player) -> int: return other.paint)
	player.paint = 0
	while player.paint in taken:
		player.paint += 1
	player.room = room
	player.finish = 0.0
	room.players.append(player)
	_describe(room)


func _leave(player: Player) -> void:
	var room := player.room
	if room == null:
		return
	player.room = null
	room.players.erase(player)
	if room.players.is_empty():
		rooms.erase(room.code)
		return
	_end_if_all_finished(room)
	_describe(room)


func _start(player: Player, laps: Variant, track: Variant) -> void:
	var room := player.room
	if room == null or room.players[0] != player or laps is not int or track is not int:
		return
	room.laps = clampi(laps, 1, Messages.MAX_LAPS)
	room.track = clampi(track, 0, Course.TRACKS.size() - 1)
	room.state = RACING
	room.round += 1
	room.go_at = now() + COUNTDOWN_MS
	for racer in room.players:
		racer.finish = 0.0
	_describe(room)


## The racer's own game times the finish, so a slow connection costs nobody a place.
func _finish(player: Player, seconds: Variant) -> void:
	var room := player.room
	if room == null or room.state != RACING or player.finish > 0.0 or seconds is not float:
		return
	var by_now := (now() - room.go_at) / 1000.0
	if not is_finite(seconds) or seconds <= 0.0 or seconds > by_now + 0.5:
		return
	player.finish = seconds
	_end_if_all_finished(room)
	_describe(room)


func _end_if_all_finished(room: Room) -> void:
	if room.state == RACING and room.players.all(func(racer: Player) -> bool: return racer.finish > 0.0):
		room.state = WAITING


func _pass_along(player: Player, bytes: PackedByteArray) -> void:
	if player.room == null or bytes.size() != Messages.MOVE_BYTES:
		return
	var out := PackedByteArray([Messages.MOVED, 0, 0, 0, 0])
	out.encode_u32(1, player.id)
	out.append_array(bytes)
	for other in player.room.players:
		if other != player:
			_send(other, out, true)


func _describe(room: Room) -> void:
	var racers := []
	for player in room.players:
		racers.append({id = player.id, name = player.name, paint = player.paint, finish = player.finish})
	var bytes := Messages.pack(Messages.ROOM, {
		code = room.code, is_racing = room.state == RACING, laps = room.laps, track = room.track,
		round = room.round, go_at = room.go_at, racers = racers})
	for player in room.players:
		_send(player, bytes)


func _refuse(player: Player, why: String) -> void:
	_send(player, Messages.pack(Messages.REFUSED, {why = why}))


func _send(player: Player, bytes: PackedByteArray, fast := false) -> void:
	if not players.has(player.id):
		return
	_peer.set_target_peer(player.id)
	_peer.transfer_channel = Messages.CHANNEL_FAST if fast else Messages.CHANNEL_SURE
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE if fast else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	_peer.put_packet(bytes)
