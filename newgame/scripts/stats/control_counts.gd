## The present game's TouchCount, fed by a joined phone's controls: it makes one for the buttons that show, keeps the
## clock of the pictures' steps and the stick as last told, and gives the result at the game's end. Positions are the
## screen's px.
extends RefCounted

const TouchCount := preload("res://scripts/stats/touch_count.gd")

const MM_PER_INCH := 25.4

## While paused no time passes, so a pause is no play time.
var paused := false
## Without the player's yes: no count begins.
var off := false

var _count: TouchCount
## Only asked for its names.
var _buttons: Dictionary[String, Rect2] = {}
var _now_s := 0.0
var _stick_held := false
var _deflection := 0.0


## Counting starts with these buttons, the one on top last; a count that ran is dropped.
func begin(area: Vector2, buttons: Dictionary[String, Rect2]) -> void:
	if off:
		return
	_count = TouchCount.new(area.x, area.y, DisplayServer.screen_get_dpi() / MM_PER_INCH)
	_buttons = buttons
	for button: String in buttons:
		var rect := buttons[button]
		_count.add_button(button, rect.position.x, rect.position.y, rect.size.x, rect.size.y)
	_now_s = 0.0
	_stick_held = false
	_deflection = 0.0
	_count.begin(_now_s)


## Whether counting runs, and with `button` when one is named.
func running(button := "") -> bool:
	return _count != null and (button == "" or _buttons.has(button))


## A finger on the screen. A mouse is not counted: a phone makes one of its first finger.
func event(input: InputEvent) -> void:
	if _count == null:
		return
	var touch := input as InputEventScreenTouch
	var drag := input as InputEventScreenDrag
	if drag != null:
		_count.touch_move(drag.index, drag.position.x, drag.position.y)
	elif touch == null:
		return
	elif not touch.pressed:
		_count.touch_up(touch.index)
	elif touch.long_press:
		# The iPhone's second press of a finger that is down already.
		_count.touch_move(touch.index, touch.position.x, touch.position.y)
	else:
		_count.touch_down(touch.index, touch.position.x, touch.position.y, _now_s)


## Said as often as liked: only a change counts.
func held(button: String, down: bool) -> void:
	if _count == null:
		return
	if down:
		_count.press(button, _now_s)
	else:
		_count.release(button, _now_s)


## A key's or a gamepad's press: counted, with no time held. Not for a button a finger holds: it would let it go.
func tap(button: String) -> void:
	held(button, true)
	held(button, false)


## The stick as it is from now on: whether a finger is on it, and how far out, 0 to 1.
func stick(on: bool, deflection: float) -> void:
	_stick_held = on
	_deflection = deflection


## One picture's time.
func step(delta_s: float) -> void:
	if _count == null or paused:
		return
	_now_s += delta_s
	if _stick_held:
		_count.stick_used(delta_s)
		_count.stick_deflection(delta_s, _deflection)


## The finished game's counts, and counting ends; {} when none ran.
func take() -> Dictionary[String, Variant]:
	if _count == null:
		return {}
	_count.finish(_now_s)
	var out := _count.result()
	_count = null
	return out
