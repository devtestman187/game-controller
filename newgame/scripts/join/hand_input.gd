## A hand's stick and buttons as an input message carries them, and the host's reading of one phone's inputs. The
## buttons byte holds 3 bits for the buttons held now and 5 bits that count the taps of Grab, so that two quick taps
## between two pictures are still two.
extends RefCounted

const GRAB := 1
const TURN_LEFT := 2
const TURN_RIGHT := 4
const HELD_BITS := 7
## Where the count starts, and the number after which it starts over: the 5 bits above the held ones.
const TAP_SHIFT := 3
const TAP_COUNTS := 32

## The newest stick, -1 to 1.
var x := 0.0
var y := 0.0
var _held := 0
## The buttons down at any time since take_held().
var _seen := 0
## The newest count; -1 before the first message, which may carry taps from before this reader.
var _count := -1
var _taps := 0


static func pack(held: int, taps: int) -> int:
	return (held & HELD_BITS) | (posmod(taps, TAP_COUNTS) << TAP_SHIFT)


static func held_in(buttons: int) -> int:
	return buttons & HELD_BITS


static func taps_in(buttons: int) -> int:
	return posmod(buttons >> TAP_SHIFT, TAP_COUNTS)


## One input of the phone, in the order sent.
func hear(stick_x: float, stick_y: float, buttons: int) -> void:
	x = stick_x
	y = stick_y
	_held = held_in(buttons)
	_seen |= _held
	var count := taps_in(buttons)
	if _count < 0:
		# Grab held in the first message is a tap made now; the count itself is only where to start.
		_taps += 1 if _held & GRAB else 0
	else:
		_taps += posmod(count - _count, TAP_COUNTS)
	_count = count


## The buttons down now, and those down at any time since the last call, so that a quick turn is not lost.
func take_held() -> int:
	var out := _seen
	_seen = _held
	return out


## The taps of Grab since the last call.
func take_taps() -> int:
	var out := _taps
	_taps = 0
	return out
