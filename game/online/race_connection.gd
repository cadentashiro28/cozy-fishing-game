extends Node
## This game's line to the race server. It stays open while scenes change.

const Messages := preload("res://online/online_messages.gd")

const SECONDS_TO_CONNECT := 8.0
const MOST_SECONDS_LEAVING := 3.0
const CLOCK_SAMPLES := 20
const QUICK_PINGS := 10  ## Sent close together at first, so the clock is right before any countdown.

signal welcomed
signal room_changed
signal refused(why: String)
signal lost(why: String)
signal boat_moved(id: int, move: Dictionary)

## The connection in use, or null when playing offline.
static var current: Node = null
## Why the last connection ended, for the menu to show.
static var why_lost := ""

var my_id := 0
var room := {}  ## The latest description of the room. Empty outside one.
var delay_ms := 0.0  ## There and back, at its recent best.

var _peer := ENetMultiplayerPeer.new()
var _name := ""
var _is_open := false
var _is_leaving := false
var _waited := 0.0
var _clock_offset := 0.0  ## The server's clock minus this computer's.
var _samples: Array[Dictionary] = []  ## Recent answers: how long there and back took, and the clock offset.
var _next_ping := 0.0
var _pings := 0


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100  # Hears the news before any boat moves.


## The address can end in a port, such as example.com:24680.
func open(address: String, player_name: String) -> bool:
	_name = player_name
	var parts := address.strip_edges().split(":")
	var port := int(parts[1]) if parts.size() == 2 else Messages.DEFAULT_PORT
	if parts[0] == "" or _peer.create_client(parts[0], port, 3) != OK:
		return false
	_peer.peer_connected.connect(_on_connected)
	return true


## Says goodbye, and stays in the background until the server has heard it. A goodbye sent only once
## can get lost, and then the others would share their room with a ghost for 13 seconds.
func close() -> void:
	if current == self:
		current = null
	room = {}
	if _is_leaving:
		return
	_is_leaving = true
	_waited = 0.0
	if _is_open and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED:
		_peer.get_peer(MultiplayerPeer.TARGET_PEER_SERVER).peer_disconnect()
	else:
		_finish_leaving()


func _finish_leaving() -> void:
	_peer.close()
	queue_free()


func _exit_tree() -> void:
	if current == self:
		current = null
	_peer.close()


## The server's clock right now, in milliseconds. Everyone in a room agrees on it.
func server_now() -> float:
	return _local_now() + _clock_offset


func is_host() -> bool:
	return not room.is_empty() and room.racers[0].id == my_id


func create_room() -> void:
	_send(Messages.pack(Messages.CREATE))


func join_room(code: String) -> void:
	_send(Messages.pack(Messages.JOIN, {code = code.strip_edges().to_upper()}))


## Track is its place in the list in race_course.gd.
func start_race(laps: int, track := 0) -> void:
	_send(Messages.pack(Messages.START, {laps = laps, track = track}))


func finish(seconds: float) -> void:
	_send(Messages.pack(Messages.FINISH, {seconds = seconds}))


func send_move(boat: Node3D, progress: float) -> void:
	_send(Messages.pack_move(server_now(), boat, progress), true)


func _process(delta: float) -> void:
	_waited += delta
	if _is_leaving:
		if _peer.get_connection_status() != MultiplayerPeer.CONNECTION_DISCONNECTED:
			_peer.poll()  # Repeats the goodbye until it is answered.
		if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED or _waited > MOST_SECONDS_LEAVING:
			_finish_leaving()
		return
	_listen()
	if not _is_open:
		if _waited > SECONDS_TO_CONNECT:
			_give_up("Could not reach the race server.")
		return
	_next_ping -= delta
	if _next_ping <= 0.0 and my_id != 0:
		_pings += 1
		_next_ping = 0.1 if _pings < QUICK_PINGS else 1.0
		_send(Messages.pack(Messages.PING, {sent = _local_now()}), true)


func _physics_process(_delta: float) -> void:
	_listen()


func _listen() -> void:
	if _is_leaving or _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
		return
	_peer.poll()
	while not _is_leaving and _peer.get_available_packet_count() > 0:
		_receive(_peer.get_packet())
	if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED and not _is_leaving:
		_give_up("The connection to the race server was lost." if _is_open else "Could not reach the race server.")


func _give_up(why: String) -> void:
	why_lost = why
	lost.emit(why)
	close()


func _on_connected(id: int) -> void:
	_is_open = true
	_peer.get_peer(id).set_timeout(32, 3000, 8000)
	_send(Messages.pack(Messages.HELLO, {protocol = Messages.PROTOCOL, name = _name}))


func _receive(bytes: PackedByteArray) -> void:
	if bytes.is_empty():
		return
	if bytes[0] == Messages.MOVED:
		var move := Messages.unpack_move(bytes.slice(5))
		if not move.is_empty():
			boat_moved.emit(bytes.decode_u32(1), move)
		return
	var contents := Messages.unpack(bytes)
	match bytes[0]:
		Messages.WELCOME:
			my_id = contents.id
			welcomed.emit()
		Messages.REFUSED:
			refused.emit(contents.why)
		Messages.PONG:
			_set_clock(contents.sent, contents.server)
		Messages.ROOM:
			room = contents
			room_changed.emit()


## The quickest answer is the most truthful one, because nothing held it up on the way.
func _set_clock(sent: float, server: float) -> void:
	var there_and_back := _local_now() - sent
	_samples.append({took = there_and_back, offset = server - (sent + there_and_back * 0.5)})
	if _samples.size() > CLOCK_SAMPLES:
		_samples.pop_front()
	var best := _samples[0]
	for sample in _samples:
		if sample.took < best.took:
			best = sample
	delay_ms = best.took
	# Later corrections are gradual, so no boat ever jumps.
	_clock_offset = best.offset if _pings <= QUICK_PINGS else move_toward(_clock_offset, best.offset, 5.0)


func _send(bytes: PackedByteArray, fast := false) -> void:
	if not _is_open or _is_leaving or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_peer.set_target_peer(MultiplayerPeer.TARGET_PEER_SERVER)
	_peer.transfer_channel = Messages.CHANNEL_FAST if fast else Messages.CHANNEL_SURE
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE if fast else MultiplayerPeer.TRANSFER_MODE_RELIABLE
	_peer.put_packet(bytes)
	_peer.host.flush()  # Leaves now instead of with the next frame.


static func _local_now() -> float:
	return Time.get_ticks_usec() / 1000.0
