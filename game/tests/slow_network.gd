extends Node
## A pretend bad connection for tests. Games connect to it instead of the server, and it passes
## everything along late, unevenly late, or not at all.

var one_way_ms := 0.0
var jitter_ms := 0.0
var loss := 0.0

var _door := UDPServer.new()
var _server_port := 0
var _links: Array[Dictionary] = []
var _on_the_way: Array[Dictionary] = []
var _random := RandomNumberGenerator.new()


func open(port: int, server_port: int) -> Error:
	_random.seed = 5
	_server_port = server_port
	return _door.listen(port, "127.0.0.1")


func _process(_delta: float) -> void:
	carry()


func _physics_process(_delta: float) -> void:
	carry()


func carry() -> void:
	_door.poll()
	while _door.is_connection_available():
		var out := PacketPeerUDP.new()
		out.connect_to_host("127.0.0.1", _server_port)
		_links.append({player = _door.take_connection(), server = out})
	for link in _links:
		_pick_up(link.player, link.server)
		_pick_up(link.server, link.player)
	var now := Time.get_ticks_usec() / 1000.0
	var still: Array[Dictionary] = []
	for letter in _on_the_way:
		if letter.due <= now:
			letter.to.put_packet(letter.bytes)
		else:
			still.append(letter)
	_on_the_way = still


func _pick_up(from: PacketPeerUDP, to: PacketPeerUDP) -> void:
	while from.get_available_packet_count() > 0:
		var bytes := from.get_packet()
		if _random.randf() >= loss:
			_on_the_way.append({to = to, bytes = bytes, due = Time.get_ticks_usec() / 1000.0 + one_way_ms + _random.randf() * jitter_ms})
