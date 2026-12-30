extends RefCounted
## What the game and the race server say to each other, and how it is packed.
## Every message is one byte for its kind, then its contents.

## Raise this whenever a message changes. Games and servers with different numbers refuse each other politely.
const PROTOCOL := 1
const DEFAULT_PORT := 24680
const MAX_RACERS := 6
const MAX_LAPS := 5
const LONGEST_NAME := 16
const CODE_LENGTH := 4
const CODE_LETTERS := "BCDFGHJKMNPQRTVWXY"  ## Nothing that looks like something else, and no vowels, so no words.
const BIGGEST_FROM_PLAYER := 256  ## Bytes.

## Late positions are worthless, so they are never sent again. Everything else always arrives.
const CHANNEL_SURE := 1
const CHANNEL_FAST := 2

enum { HELLO, PING, CREATE, JOIN, START, FINISH, MOVE, WELCOME, REFUSED, PONG, ROOM, MOVED }

const MOVE_BYTES := 30
const PADDLE_RESTING := 255
const FARTHEST := 1000.0


static func pack(kind: int, contents: Dictionary = {}) -> PackedByteArray:
	var bytes := PackedByteArray([kind])
	bytes.append_array(var_to_bytes(contents))
	return bytes


## An empty dictionary if it makes no sense.
static func unpack(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() < 9 or bytes.decode_u32(1) & 0xffff != TYPE_DICTIONARY:
		return {}
	var contents: Variant = bytes_to_var(bytes.slice(1))
	return contents if contents is Dictionary else {}


## Where a boat is and how it moves, at a moment on the server's clock.
static func pack_move(server_ms: float, boat: Node3D, progress: float) -> PackedByteArray:
	var bytes := PackedByteArray()
	bytes.resize(MOVE_BYTES)
	bytes[0] = MOVE
	bytes.encode_u32(1, maxi(int(server_ms), 0))
	bytes.encode_float(5, boat.position.x)
	bytes.encode_float(9, boat.position.z)
	bytes.encode_float(13, boat.heading)
	bytes.encode_half(17, boat.velocity.x)
	bytes.encode_half(19, boat.velocity.z)
	bytes.encode_half(21, boat.turn_speed)
	bytes[23] = _pack_paddle(boat.left)
	bytes[24] = _pack_paddle(boat.right)
	bytes[25] = 1 if boat.alternating else 0
	bytes.encode_float(26, progress)
	return bytes


## An empty dictionary if it makes no sense.
static func unpack_move(bytes: PackedByteArray) -> Dictionary:
	if bytes.size() != MOVE_BYTES:
		return {}
	var move := {
		time = float(bytes.decode_u32(1)),
		position = Vector3(bytes.decode_float(5), 0, bytes.decode_float(9)),
		heading = bytes.decode_float(13),
		velocity = Vector3(bytes.decode_half(17), 0, bytes.decode_half(19)),
		turn_speed = bytes.decode_half(21),
		left = bytes[23],
		right = bytes[24],
		alternating = bytes[25] == 1,
		progress = bytes.decode_float(26),
	}
	if not move.position.is_finite() or not move.velocity.is_finite() or not is_finite(move.heading) or not is_finite(move.turn_speed) or not is_finite(move.progress):
		return {}
	if move.position.length() > FARTHEST or move.velocity.length() > 50.0:
		return {}
	return move


static func paddle_angle(packed: int) -> float:
	return packed / 254.0 * TAU - PI


static func clean_name(typed: String) -> String:
	var name := typed.strip_escapes().strip_edges().left(LONGEST_NAME)
	return name if name != "" else "Paddler"


static func _pack_paddle(stroke: RefCounted) -> int:
	return clampi(roundi((wrapf(stroke.phase, -PI, PI) + PI) / TAU * 254.0), 0, 254) if stroke.is_paddling else PADDLE_RESTING
