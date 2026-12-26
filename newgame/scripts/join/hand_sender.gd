## What the Shape Race's controls on this phone hold and when it is due to be sent, by the pace of hand_pace.gd. The
## player page sends it. It also keeps the count of taps after the controls are gone, for every later input.
extends RefCounted

const HandPace := preload("res://scripts/join/hand_pace.gd")
const HandInput := preload("res://scripts/join/hand_input.gd")

## The controls are up.
var up := false
var stick := Vector2.ZERO

var _pace := HandPace.new()
var _held := 0


## The buttons byte of the input to send now.
func buttons() -> int:
	return _pace.buttons()


## What the fingers hold now: the stick and HandInput's buttons.
func hold(at: Vector2, held: int) -> void:
	stick = at
	_held = held
	for button: int in [HandInput.GRAB, HandInput.TURN_LEFT, HandInput.TURN_RIGHT]:
		if held & button:
			_pace.press(button)
		else:
			_pace.release(button)


## Call once each picture, and with 0 ms right after hold(); sent() for what the line took.
func due(delta_ms: int) -> bool:
	return _pace.wants(delta_ms, stick.x, stick.y)


func sent() -> void:
	_pace.sent(stick.x, stick.y)


## Lets every finger go. False when nothing was held, so there is nothing to say.
func let_go() -> bool:
	if stick == Vector2.ZERO and _held == 0:
		return false
	hold(Vector2.ZERO, 0)
	return true
