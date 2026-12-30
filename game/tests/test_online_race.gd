extends SceneTree
## A whole online race over a pretend bad connection, with the server and every racer in this one program.
## Run: godot --headless --path game --script res://tests/test_online_race.gd

const RaceServer := preload("res://online/race_server.gd")
const Connection := preload("res://online/race_connection.gd")
const Messages := preload("res://online/online_messages.gd")
const SlowNetwork := preload("res://tests/slow_network.gd")
const Boat := preload("res://boat/boat_movement.gd")

var failures := 0
var refusals: Array[String] = []
var server: Node
var network: Node
var port := 30000 + OS.get_process_id() % 20000


func _initialize() -> void:
	check_messages()
	server = RaceServer.new()
	root.add_child(server)
	check("the server starts", server.listen(port) == OK)
	network = SlowNetwork.new()
	root.add_child(network)
	network.one_way_ms = 40.0
	network.jitter_ms = 15.0
	network.loss = 0.03
	check("the pretend bad connection starts", network.open(port + 1, port) == OK)
	await check_rooms()
	await check_race()
	await check_strangers()
	print("ALL PASSED" if failures == 0 else "%d FAILED" % failures)
	quit(1 if failures else 0)


func check_messages() -> void:
	var boat := Boat.new()
	boat.position = Vector3(12.5, 0, -40.25)
	boat.velocity = Vector3(3, 0, -2)
	boat.heading = 7.5
	boat.right.is_paddling = true
	boat.right.phase = 1.0
	var move := Messages.unpack_move(Messages.pack_move(123456.7, boat, 88.0))
	check("a position survives the trip", move.time == 123456.0 and move.position.is_equal_approx(boat.position) and move.heading == 7.5 and move.progress == 88.0)
	check("so do the paddles", move.left == Messages.PADDLE_RESTING and absf(Messages.paddle_angle(move.right) - 1.0) < 0.02)
	boat.position.x = NAN
	check("nonsense positions are ignored", Messages.unpack_move(Messages.pack_move(0.0, boat, 0.0)).is_empty())
	check("nonsense messages are ignored", Messages.unpack(PackedByteArray([3, 1, 2])).is_empty() and Messages.unpack(PackedByteArray([3, 2, 0, 0, 0, 9, 9, 9, 9])).is_empty())
	boat.free()


func check_rooms() -> void:
	var a := await join("Ada", "")
	Connection.current = a
	var code: String = a.room.code
	check("making a room gives a code", code.length() == Messages.CODE_LENGTH and a.is_host())
	var b := await join("Bo\n  ", code.to_lower())
	check("a friend joins with the code", b.room.get("code") == code and a.room.racers.size() == 2 and not b.is_host())
	check("names are cleaned up", b.room.racers[1].name == "Bo")
	b.start_race(1)
	await seconds(0.4)
	check("only the host can start", not a.room.is_racing)
	var c := await join("Cy", "AAAA")
	check("a wrong code is refused kindly", refusals == ["No room has that code."])
	await seconds(1.2)
	# Everything is in one program here, so the clocks are truly the same and the right answer is 0.
	# News is only noticed once a frame, so no measurement can beat 17 ms for certain.
	check("everyone agrees on the time (%.1f and %.1f ms off)" % [a._clock_offset, b._clock_offset], absf(a._clock_offset) < 17.0 and absf(b._clock_offset) < 17.0)
	check("the delay is measured (%.0f ms)" % a.delay_ms, a.delay_ms > 75.0 and a.delay_ms < 130.0)
	c.close()


func check_race() -> void:
	var a: Node = Connection.current
	var b: Node = root.get_node("Bo")
	a.start_race(1)
	await seconds(0.4)
	check("both hear the start", a.room.is_racing and b.room.is_racing and a.room.go_at == b.room.go_at)
	var late := await join("Di", a.room.code)
	check("nobody joins in the middle", late.room.is_empty() and refusals.size() == 2)
	late.close()

	change_scene_to_file("res://race/buoy_race.tscn")
	await scene_changed
	await steps(5)
	var online := current_scene.get_node("OnlineRace")
	var race := current_scene.get_node("Race")
	var boat: Node3D = current_scene.get_node("Boat")
	race.save_folder = OS.get_cache_dir().path_join("online_race_test_%d" % OS.get_process_id())
	var start := boat.position
	var angle := [0.0]
	boat.get_node("ControllerInput").autopilot = func(controls: Node, delta: float) -> void:
		controls.reset_pressed = true
		row(controls, angle, delta)
	await seconds(0.5)
	check("boats wait for the signal", online.race_seconds() < 0.0 and Vector2(boat.position.x - start.x, boat.position.z - start.z).length() < 0.01)
	check("the other boat is there", online.others.size() == 1 and online.others.values()[0].is_inside_tree())
	await until(func() -> bool: return online.race_seconds() > 0.0)

	# Bo rows with real strokes. Compare where Ada sees that boat with where it truly is.
	var theirs := Boat.new()
	theirs.position = Vector3(40, 0, 60)
	theirs.heading = 1.0
	var their_angle := [0.0]
	var worst := 0.0
	var fastest := 0.0
	var seen: Node3D = online.others.values()[0]
	var was_at: Array[Vector3] = []
	for step in 300:
		await physics_frame
		row(theirs, their_angle, 1.0 / 60.0)
		if step % 2 == 0:
			b.send_move(theirs, step * 0.05)
		was_at.append(theirs.position)
		if step > 60:
			fastest = maxf(fastest, theirs.forward_speed())
			worst = maxf(worst, flat(seen.position - was_at[-2]))  # The scene has not taken this step yet.
	check("a rowing friend is shown within 30 cm of the truth (%.0f cm, at %.1f m/s)" % [worst * 100.0, fastest], worst < 0.3 and fastest > 2.0)
	check("your own boat moved, and restart did nothing", flat(boat.position - start) > 3.0)
	theirs.free()

	b.finish(99999.0)
	await seconds(0.3)
	check("an impossible finish is ignored", a.room.racers[1].finish == 0.0)
	b.finish(5.0)
	race.laps_done = 1
	await until(func() -> bool: return not a.room.is_racing)
	check("both finishes arrive and the race ends", not a.room.is_racing and a.room.racers.all(func(racer: Dictionary) -> bool: return racer.finish > 0.0))
	check("the standings put the faster one first", online._describe_standings().begins_with("1  Bo") == (a.room.racers[0].finish > 5.0))
	a.start_race(2, 1)
	await until(func() -> bool: return a.room.round == 2 and boat.is_held)
	check("racing again lines everyone up", a.room.is_racing and a.room.round == 2 and a.room.track == 1 and boat.is_held and race.laps_done == 0)

	# The first goodbye is always lost here, so it has to be said again.
	network.loss = 1.0
	a.close()
	await seconds(0.15)
	network.loss = 0.03
	var left_at := Time.get_ticks_msec()
	await until(func() -> bool: return b.room.racers.size() == 1)
	var ghost_seconds := (Time.get_ticks_msec() - left_at) / 1000.0
	check("a lost goodbye leaves no ghost racer (%.1f s)" % ghost_seconds, ghost_seconds < 3.0)
	check("when the host leaves, someone else hosts", b.is_host() and b.room.racers.size() == 1)
	b.close()
	await until(func() -> bool: return server.rooms.is_empty())
	check("empty rooms are removed", server.rooms.is_empty())


func check_strangers() -> void:
	var raw := ENetMultiplayerPeer.new()
	raw.create_client("127.0.0.1", port, 3)
	for i in 30:
		raw.poll()
		await steps(1)
	raw.set_target_peer(1)
	for kind in 20:
		raw.put_packet(PackedByteArray([kind]))
		raw.put_packet(Messages.pack(kind, {code = 7, laps = "x", seconds = [], name = {}, protocol = "?", sent = null}))
	var huge := PackedByteArray()
	huge.resize(5000)
	raw.put_packet(huge)
	for i in 400:
		raw.put_packet(PackedByteArray([Messages.CREATE]))
	raw.poll()
	await seconds(0.3)
	check("rubbish and floods make no rooms", server.rooms.is_empty())
	raw.close()
	var old := Connection.new()
	root.add_child(old)
	old.open("127.0.0.1:%d" % port, "Old")
	var reply: Array[String] = []
	old.refused.connect(func(why: String) -> void: reply.append(why))
	await until(func() -> bool: return old.my_id != 0)
	old._send(Messages.pack(Messages.HELLO, {protocol = Messages.PROTOCOL - 1, name = "Old"}))
	await seconds(0.3)
	check("an old game is told to update", reply.size() == 1 and reply[0].contains("out of date"))
	old.close()


## Joins a room, or makes one without a code.
func join(who: String, code: String) -> Node:
	var connection := Connection.new()
	connection.name = who.strip_edges()
	root.add_child(connection)
	connection.open("127.0.0.1:%d" % (port + 1), who)
	connection.refused.connect(func(why: String) -> void: refusals.append(why))
	connection.welcomed.connect(func() -> void:
		if code == "":
			connection.create_room()
		else:
			connection.join_room(code))
	var before := refusals.size()
	await until(func() -> bool: return not connection.room.is_empty() or refusals.size() > before)
	await seconds(0.1)
	return connection


## Rolls both sticks. Works on a boat's controls, or straight on a boat without any.
func row(what: Node, angle: Array, delta: float) -> void:
	angle[0] = wrapf(angle[0] + 0.9 * TAU * delta, -PI, PI)
	var left := Vector2(-sin(angle[0]), -cos(angle[0]))
	var right := Vector2(sin(angle[0]), -cos(angle[0]))
	if what is Boat:
		what.step(delta, left, right, 0.0, 0.0)
	else:
		what.left_stick = left
		what.right_stick = right


func flat(away: Vector3) -> float:
	return Vector2(away.x, away.z).length()


func seconds(time: float) -> void:
	await create_timer(time).timeout


func steps(count: int) -> void:
	for i in count:
		await physics_frame


func until(is_true: Callable) -> void:
	for i in 60 * 10:
		if is_true.call():
			return
		await physics_frame
	check("waited too long", false)


func check(what: String, passed: bool) -> void:
	print("%s  %s" % ["ok  " if passed else "FAIL", what])
	if not passed:
		failures += 1
