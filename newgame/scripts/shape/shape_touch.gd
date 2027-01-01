## Fingers and the mouse on the Shape Race controls, turned into what shape_controls says. Every finger is followed
## by its number and holds at most one control, so that none can stay stuck. Several may be on the stick, each with
## its own ring: a rolling thumb reports its new contact before it lifts the old one, so a contact beside another has
## the stick at once, and one far off has it once it pushes. It draws nothing and knows no nodes.
extends RefCounted

const Controls := preload("res://scripts/shape/shape_controls.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")

enum Role { NONE, STICK, GRAB, TURN_CCW, TURN_CW }

## The mouse counts as one more finger; screen fingers are numbered from 0.
const MOUSE_FINGER := -1
## Stands for no finger at all.
const NO_FINGER := -2
## The phone's stick today: a push this small (share of the travel) is none, so a resting thumb does not creep.
const STICK_DEAD_ZONE := 0.1
## A waiting finger takes the stick at this lean (share of the travel): a palm creeps a few pixels, while a real
## thumb gets this far in a few frames.
const TAKEOVER_LEAN := 0.35

## A floating stick stands where the finger lands and is pulled along past its rim; a fixed one stays at its
## resting place.
var floating := true
## Where the stick stands, while a finger is on it.
var stick_center: Vector2 = Vector2.ZERO
## The stick's push: a direction with a length up to 1.
var stick_value: Vector2 = Vector2.ZERO
var stick_radius_px: float = 0.0
## While the round is paused no press counts: a Grab pressed then is not taken, even if it is held past the pause.
## The stick is followed as ever, so that a thumb resting on it goes on steering afterwards.
var paused := false

var _layout: Layout
var _fingers: Dictionary[int, Role] = {}
## Where each finger on the stick is, in the order they landed, and the middle of its own ring.
var _stick_fingers: Dictionary[int, Vector2] = {}
var _rings: Dictionary[int, Vector2] = {}
## The fingers that have had the stick, the one that has it now last. Those on the stick but not here are waiting.
var _holders: Array[int] = []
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
	if touch != null and touch.long_press and touch.pressed:
		# Half a second into a touch the engine's iOS view sends one more press for it. No finger has landed: the one
		# that is down is only somewhere new, and one that was let go stays let go.
		_moved(touch.index, touch.position)
	elif touch != null:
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
	_rings.clear()
	_holders.clear()
	stick_value = Vector2.ZERO
	_tapped = false


func is_down(role: Role) -> bool:
	return _fingers.find_key(role) != null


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
	# A button is one finger's; the stick takes any number.
	if role == Role.NONE or (role != Role.STICK and is_down(role)) or (paused and role == Role.GRAB):
		return
	_fingers[finger] = role
	if role == Role.GRAB:
		_tapped = true
	elif role == Role.STICK:
		_land_on_stick(finger, at)


## The finger has the stick at once, unless it floats and lands away from every finger that has had it: that may be
## a resting palm, so it waits until it leans far enough.
func _land_on_stick(finger: int, at: Vector2) -> void:
	var ring := at
	var waits := false
	if not floating:
		ring = _layout.stick_rest
	elif not _holders.is_empty():
		var near := _finger_near(at)
		waits = near == NO_FINGER
		if not waits:
			ring = _rings[near]
	_stick_fingers[finger] = at
	_rings[finger] = ring
	if not waits:
		_hand_to(finger)


## A finger that has or has had the stick within a radius, the present one first: landing there is the same thumb
## rolling. Waiting fingers do not count, or a palm's two contacts would take the stick.
func _finger_near(at: Vector2) -> int:
	for i in range(_holders.size() - 1, -1, -1):
		if at.distance_to(_stick_fingers[_holders[i]]) <= stick_radius_px:
			return _holders[i]
	return NO_FINGER


func _hand_to(finger: int) -> void:
	_holders.append(finger)
	_follow()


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


func _moved(finger: int, at: Vector2) -> void:
	if not _stick_fingers.has(finger):
		return
	# Every finger is followed, to go on from where it is when it gets the stick back.
	_stick_fingers[finger] = at
	if finger == _holders.back():
		_follow()
	elif not _holders.has(finger) and at.distance_to(_rings[finger]) >= TAKEOVER_LEAN * stick_radius_px:
		_hand_to(finger)


## The finger that gets the stick back, if it is within a radius of where the lifted one was, is the same thumb's
## other contact: it takes over the ring as it stands, or the push would jump.
func _pass_on_ring(lifted: int) -> void:
	var back: int = _holders[-2]
	if _stick_fingers[back].distance_to(_stick_fingers[lifted]) <= stick_radius_px:
		_rings[back] = _rings[lifted]


## Shows the ring and the push of the finger that has the stick; no other ring moves.
func _follow() -> void:
	var finger: int = _holders.back()
	var at := _stick_fingers[finger]
	stick_center = _rings[finger]
	var from_center := at - stick_center
	# A floating ring is never more than its radius behind, so that going back works at once.
	if floating and from_center.length() > stick_radius_px:
		stick_center = at - from_center.normalized() * stick_radius_px
		_rings[finger] = stick_center
	stick_value = push_of((at - stick_center) / stick_radius_px)


## A stick's lean, 1 at the rim, as the push it gives; a gamepad's stick goes through here too.
static func push_of(lean: Vector2) -> Vector2:
	var past := minf(lean.length(), 1.0) - STICK_DEAD_ZONE
	return lean.normalized() * maxf(past, 0.0) / (1.0 - STICK_DEAD_ZONE)


func _release(finger: int) -> void:
	_fingers.erase(finger)
	if not _stick_fingers.has(finger):
		return
	if _holders.size() > 1 and _holders.back() == finger:
		_pass_on_ring(finger)
	_stick_fingers.erase(finger)
	_rings.erase(finger)
	_holders.erase(finger)
	if _stick_fingers.is_empty():
		stick_value = Vector2.ZERO
	elif _holders.is_empty():
		# Only waiting fingers are left: the newest has it, short of the takeover lean.
		_hand_to(_stick_fingers.keys().back())
	else:
		_follow()
