## Fingers and the mouse on the Shape Race controls, turned into what shape_controls says. Every finger is followed
## by its number and holds at most one control, so that none can stay stuck. Several may be on the stick: a rolling
## thumb reports its new contact before it lifts the old one, so the newest one steers. It draws nothing and knows no
## nodes.
extends RefCounted

const Controls := preload("res://scripts/shape/shape_controls.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")

enum Role { NONE, STICK, GRAB, TURN_CCW, TURN_CW }

## The mouse counts as one more finger; screen fingers are numbered from 0.
const MOUSE_FINGER := -1
## The phone's stick today: a push this small (share of the travel) is none, so a resting thumb does not creep.
const STICK_DEAD_ZONE := 0.1

## A floating stick stands where the finger lands and is pulled along past its rim; a fixed one stays at its
## resting place.
var floating := true
## Where the stick stands, while a finger is on it.
var stick_center: Vector2 = Vector2.ZERO
## The stick's push: a direction with a length up to 1.
var stick_value: Vector2 = Vector2.ZERO
var stick_radius_px: float = 0.0

var _layout: Layout
var _fingers: Dictionary[int, Role] = {}
## Where each finger on the stick is, in the order they landed: the last one has the stick.
var _stick_fingers: Dictionary[int, Vector2] = {}
var _holding: bool = false
## A Grab press no step has seen yet: a tap can begin and end between two steps.
var _tapped: bool = false


## A new layout moves the controls from under the fingers, so all are let go.
func place(layout: Layout) -> void:
	_layout = layout
	stick_radius_px = layout.stick_radius()
	release_all()


func take(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	var drag := event as InputEventScreenDrag
	var button := event as InputEventMouseButton
	var motion := event as InputEventMouseMotion
	# A touch also arrives as a made-up mouse event, which would count the finger twice.
	var real_mouse := event.device != InputEvent.DEVICE_ID_EMULATION
	if touch != null:
		_touched(touch.index, touch.position, touch.pressed, touch.canceled)
	elif drag != null:
		_moved(drag.index, drag.position)
	elif button != null and real_mouse and button.button_index == MOUSE_BUTTON_LEFT:
		_touched(MOUSE_FINGER, button.position, button.pressed, button.canceled)
	elif motion != null and real_mouse:
		_moved(MOUSE_FINGER, motion.position)


## Turn works only while a piece is in hand; a finger on it when the piece goes is let go.
func set_holding(holding: bool) -> void:
	_holding = holding
	if holding:
		return
	for finger: int in _fingers.keys():
		if _fingers[finger] == Role.TURN_CCW or _fingers[finger] == Role.TURN_CW:
			_fingers.erase(finger)


func release_all() -> void:
	_fingers.clear()
	_stick_fingers.clear()
	stick_value = Vector2.ZERO
	_tapped = false


func is_down(role: Role) -> bool:
	return _fingers.values().has(role)


func stick_held() -> bool:
	return is_down(Role.STICK)


## What the controls show for the next step.
func read() -> Controls:
	var controls := Controls.new()
	controls.move = stick_value
	controls.grab = is_down(Role.GRAB) or _tapped
	controls.turn_buttons = int(is_down(Role.TURN_CW)) - int(is_down(Role.TURN_CCW))
	_tapped = false
	return controls


func _touched(finger: int, at: Vector2, pressed: bool, canceled: bool) -> void:
	if canceled:
		# A cancelled touch was never meant: its tap does not count either.
		if _fingers.get(finger, Role.NONE) == Role.GRAB:
			_tapped = false
		_release(finger)
	elif pressed:
		_press(finger, at)
	else:
		_release(finger)


func _press(finger: int, at: Vector2) -> void:
	# The same number pressing again means its lift got lost.
	_release(finger)
	var role := _role_at(at)
	# A button is one finger's; the stick goes to the newest.
	if role == Role.NONE or (role != Role.STICK and is_down(role)):
		return
	_fingers[finger] = role
	if role == Role.GRAB:
		_tapped = true
	elif role == Role.STICK:
		_take_stick(finger, at)


func _take_stick(finger: int, at: Vector2) -> void:
	if not floating:
		stick_center = _layout.stick_rest
	# Within a radius of the finger that had it, this is the same thumb rolling: the ring stays.
	elif _stick_fingers.is_empty() or at.distance_to(_stick_fingers[_newest()]) > stick_radius_px:
		stick_center = at
	_stick_fingers[finger] = at
	# A fixed stick pushes as soon as the finger is down; a new floating one is at its middle then.
	_follow(at)


func _role_at(at: Vector2) -> Role:
	# Back lies in the stick's room, and a press on it is Back's alone.
	if _layout.back.has_point(at):
		return Role.NONE
	if _layout.grab.has_point(at):
		return Role.GRAB
	if _holding and _layout.turn_ccw.has_point(at):
		return Role.TURN_CCW
	if _holding and _layout.turn_cw.has_point(at):
		return Role.TURN_CW
	return Role.STICK if _layout.takes_stick(at) else Role.NONE


## The newest finger on the stick; there must be one.
func _newest() -> int:
	return _stick_fingers.keys().back()


func _moved(finger: int, at: Vector2) -> void:
	if not _stick_fingers.has(finger):
		return
	# An older finger is followed too, to go on from where it is when the newer one lifts.
	_stick_fingers[finger] = at
	if finger == _newest():
		_follow(at)


func _follow(at: Vector2) -> void:
	var from_center := at - stick_center
	# A floating ring is never more than its radius behind, so that going back works at once.
	if floating and from_center.length() > stick_radius_px:
		stick_center = at - from_center.normalized() * stick_radius_px
	stick_value = push_of((at - stick_center) / stick_radius_px)


## A stick's lean, 1 at the rim, as the push it gives; a gamepad's stick goes through here too.
static func push_of(lean: Vector2) -> Vector2:
	var past := minf(lean.length(), 1.0) - STICK_DEAD_ZONE
	return lean.normalized() * maxf(past, 0.0) / (1.0 - STICK_DEAD_ZONE)


func _release(finger: int) -> void:
	_fingers.erase(finger)
	if not _stick_fingers.erase(finger):
		return
	if _stick_fingers.is_empty():
		stick_value = Vector2.ZERO
	else:
		_follow(_stick_fingers[_newest()])
