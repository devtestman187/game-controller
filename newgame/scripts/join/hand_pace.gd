## What a phone with a hand sends and when: a button at once, a new stick at most 30 times a second, and what stays
## now and then, so that the host does not let the stick go. It also counts the taps of Grab (hand_input.gd).
extends RefCounted

const HandInput := preload("res://scripts/join/hand_input.gd")
const SendPace := preload("res://scripts/join/send_pace.gd")

const STICK_SENDS_PER_S := 30
## What stays is said again this often, a fifth of the host's 500 ms of silence.
const HELD_REPEAT_MS := SendPace.HELD_REPEAT_MS
## One turn in ms times STICK_SENDS_PER_S, so whole ms of picture time add up exactly.
const TURN := 1000
## What a first picture of 16 ms lacks of a turn, so that it sends.
const START_OWED := TURN - 16 * STICK_SENDS_PER_S

var _held := 0
var _taps := 0
var _owed := START_OWED
var _since_sent_ms := 0
## What was sent last; NAN equals nothing, so the first turn sends.
var _sent_x := NAN
var _sent_y := NAN
var _sent_buttons := 0


func press(button: int) -> void:
	if button == HandInput.GRAB and not _held & button:
		_taps += 1
	_held |= button


func release(button: int) -> void:
	_held &= ~button


## The buttons byte of the input to send now.
func buttons() -> int:
	return HandInput.pack(_held, _taps)


## True when the phone should send stick (x, y) and buttons() now. Call once each picture, and also with 0 ms right
## after a press or a release; call sent() for what the line took.
func wants(delta_ms: int, x: float, y: float) -> bool:
	_owed += delta_ms * STICK_SENDS_PER_S
	var turn := _owed >= TURN
	if turn:
		# A slow picture carries one turn at most, not a burst.
		_owed = mini(_owed - TURN, TURN)
	_since_sent_ms += delta_ms
	if buttons() != _sent_buttons or _since_sent_ms >= HELD_REPEAT_MS:
		return true
	return turn and (x != _sent_x or y != _sent_y)


## The line took the stick (x, y) with buttons().
func sent(x: float, y: float) -> void:
	_sent_x = x
	_sent_y = y
	_sent_buttons = buttons()
	_since_sent_ms = 0
