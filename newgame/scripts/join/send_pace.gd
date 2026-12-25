## Holds what goes over the line to at most 60 times a second, however many pictures there are. A phone that steers a
## race says even less: its side when it changes and a few times right after, else now and then, so that the host has
## fewer messages to read.
extends RefCounted

const SENDS_PER_S := 60
## A side that stays is said again this often. It is a fifth of the host's 500 ms of silence, after which a car goes
## straight.
const HELD_REPEAT_MS := 100
## A new side is said again at this many of the next turns: the line is TCP, which resends a lost packet quickly only
## when later ones follow it.
const CHANGE_REPEATS := 3
## One turn in ms times SENDS_PER_S, so whole ms of picture time add up exactly.
const TURN := 1000
## What a first picture of 16 ms lacks of a turn, so pictures of 16, 17, 17 ms (60 a second) all send.
const START_OWED := TURN - 16 * SENDS_PER_S

var _owed := START_OWED
## The side last sent in this race, NAN (which equals nothing) before one was.
var _sent_x := NAN
var _since_sent_ms := 0
var _steering := false
## Turns at which the last new side is still to be said again.
var _repeats := 0


## True when the phone should send the side `x` in this picture. While `steering` a race, a new side goes at the next
## turn of the 60 a second, so never later than it would there, and again at the CHANGE_REPEATS turns after it; then
## the same side only every HELD_REPEAT_MS. Without `steering`, every turn sends. Call once each picture, and sent()
## for what the line took.
func wants(delta_ms: int, x: float, steering: bool) -> bool:
	var turn := due(delta_ms)
	_since_sent_ms += delta_ms
	if steering != _steering:
		_steering = steering
		_sent_x = NAN
		_repeats = 0
	if not steering:
		return turn
	return (turn and (x != _sent_x or _repeats > 0)) or _since_sent_ms >= HELD_REPEAT_MS


## The line took the side `x`, from a picture or sent past the pace.
func sent(x: float) -> void:
	# The host steers straight until a race's first message, so only another side is a change there.
	if x != (0.0 if is_nan(_sent_x) else _sent_x):
		_repeats = CHANGE_REPEATS
	else:
		_repeats = maxi(_repeats - 1, 0)
	_sent_x = x
	_since_sent_ms = 0


## True when this picture, delta_ms after the last one, may send.
func due(delta_ms: int) -> bool:
	_owed += delta_ms * SENDS_PER_S
	if _owed < TURN:
		return false
	# A slow picture carries one turn at most, not a burst.
	_owed = mini(_owed - TURN, TURN)
	return true
