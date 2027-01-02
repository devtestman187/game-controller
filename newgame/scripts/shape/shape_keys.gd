## Keys, a TV remote and a gamepad on the Shape Race screen, turned into what shape_controls says. A remote has only
## arrows and OK, so OK also turns: a short press grabs or drops, and OK held on a piece in hand turns it. It draws
## nothing and knows no nodes.
extends RefCounted

const Controls := preload("res://scripts/shape/shape_controls.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")

enum Role { LEFT, RIGHT, UP, DOWN, OK, TURN_CCW, TURN_CW }

## OK held this long turns the piece: longer than a child's ordinary press, short enough not to feel stuck.
const HOLD_TO_TURN_S := 0.4
## A trigger counts as pressed from half its travel, so that a resting finger turns nothing.
const TRIGGER_DOWN := 0.5
## Stands for the keyboard and the remote where a pad has its device number, which is never negative.
const KEY_DEVICE := -2
## Keeps a trigger's number apart from the button numbers.
const TRIGGER_CODE := 1000

const KEYS: Dictionary[Key, Role] = {KEY_LEFT: Role.LEFT, KEY_RIGHT: Role.RIGHT, KEY_UP: Role.UP,
	KEY_DOWN: Role.DOWN, KEY_ENTER: Role.OK, KEY_KP_ENTER: Role.OK, KEY_SPACE: Role.OK}
const BUTTONS: Dictionary[JoyButton, Role] = {JOY_BUTTON_DPAD_LEFT: Role.LEFT, JOY_BUTTON_DPAD_RIGHT: Role.RIGHT,
	JOY_BUTTON_DPAD_UP: Role.UP, JOY_BUTTON_DPAD_DOWN: Role.DOWN, JOY_BUTTON_A: Role.OK,
	JOY_BUTTON_LEFT_SHOULDER: Role.TURN_CCW, JOY_BUTTON_RIGHT_SHOULDER: Role.TURN_CW}
const TRIGGERS: Dictionary[JoyAxis, Role] = {JOY_AXIS_TRIGGER_LEFT: Role.TURN_CCW,
	JOY_AXIS_TRIGGER_RIGHT: Role.TURN_CW}

## What is down now, by (device, code).
var _down: Dictionary[Vector2i, Role] = {}
## Where each stick axis stands, by (device, axis).
var _axes: Dictionary[Vector2i, float] = {}
var _holding: bool = false
## An OK pressed on a piece in hand, not yet known to be a drop or a turn.
var _waiting: bool = false
var _waited_s: float = 0.0
## A grab or drop no step has seen yet.
var _tapped: bool = false
## While the round is paused no press counts: OK neither grabs nor drops, whether pressed or let go then. An OK held
## all through it goes on as it was, and held arrows and turn buttons act again once it is over.
var paused := false
## The Role a key or button newly pressed in the last take(), -1 for any other event and while paused; for the play
## stats.
var pressed_now := -1


func take(event: InputEvent) -> void:
	pressed_now = -1
	var key := event as InputEventKey
	var button := event as InputEventJoypadButton
	var motion := event as InputEventJoypadMotion
	if key != null and not key.echo and KEYS.has(key.keycode):
		_set_down(Vector2i(KEY_DEVICE, key.keycode), KEYS[key.keycode], key.pressed)
	elif button != null and BUTTONS.has(button.button_index):
		_set_down(Vector2i(button.device, button.button_index), BUTTONS[button.button_index], button.pressed)
	elif motion != null and TRIGGERS.has(motion.axis):
		_set_down(Vector2i(motion.device, TRIGGER_CODE + motion.axis), TRIGGERS[motion.axis],
			motion.axis_value >= TRIGGER_DOWN)
	elif motion != null:
		_axes[Vector2i(motion.device, motion.axis)] = motion.axis_value


## An OK still waiting when its piece goes must not act on what comes next.
func set_holding(holding: bool) -> void:
	_holding = holding
	if not holding:
		_waiting = false


func release_all() -> void:
	_down.clear()
	_axes.clear()
	_waiting = false
	_tapped = false


## An unplugged pad reports no releases; its OK is forgotten, not taken as a drop.
func drop_device(device: int) -> void:
	for source: Vector2i in _down.keys():
		if source.x == device:
			_down.erase(source)
	for source: Vector2i in _axes.keys():
		if source.x == device:
			_axes.erase(source)
	if not _down.values().has(Role.OK):
		_waiting = false


## What the controls show for the next step, which lasts dt_s.
func read(dt_s: float) -> Controls:
	var controls := Controls.new()
	var arrows := Vector2(_axis_of(Role.RIGHT, Role.LEFT), _axis_of(Role.DOWN, Role.UP))
	controls.move = arrows.limit_length()
	var right_stick := 0.0
	for source: Vector2i in _axes:
		if source.y == JOY_AXIS_RIGHT_X:
			right_stick += _axes[source]
	controls.move = (controls.move + _left_sticks()).limit_length()
	controls.turn_stick = clampf(right_stick, -1.0, 1.0)
	controls.turn_buttons = _axis_of(Role.TURN_CW, Role.TURN_CCW)
	if _waiting:
		_waited_s += dt_s
		if _waited_s >= HOLD_TO_TURN_S:
			controls.turn_buttons = clampi(controls.turn_buttons + 1, -1, 1)
	controls.grab = _tapped
	_tapped = false
	return controls


func _axis_of(plus: Role, minus: Role) -> int:
	return int(_down.values().has(plus)) - int(_down.values().has(minus))


## Each pad's left stick, with the dead zone of the touch stick.
func _left_sticks() -> Vector2:
	var devices: Dictionary[int, bool] = {}
	for source: Vector2i in _axes:
		devices[source.x] = true
	var sum := Vector2.ZERO
	for device: int in devices:
		sum += Touch.push_of(Vector2(_axes.get(Vector2i(device, JOY_AXIS_LEFT_X), 0.0),
			_axes.get(Vector2i(device, JOY_AXIS_LEFT_Y), 0.0)))
	return sum


func _set_down(source: Vector2i, role: Role, down: bool) -> void:
	var was_ok := _down.values().has(Role.OK)
	if down:
		if not paused and not _down.has(source):
			pressed_now = role
		_down[source] = role
	else:
		_down.erase(source)
	var is_ok := _down.values().has(Role.OK)
	if is_ok and not was_ok:
		_ok_pressed()
	elif was_ok and not is_ok:
		_ok_released()


## With empty hands OK grabs at once; on a piece in hand it waits, to tell a drop from a turn.
func _ok_pressed() -> void:
	if paused:
		return
	if _holding:
		_waiting = true
		_waited_s = 0.0
	else:
		_tapped = true


func _ok_released() -> void:
	if _waiting and _waited_s < HOLD_TO_TURN_S and not paused:
		_tapped = true
	_waiting = false
