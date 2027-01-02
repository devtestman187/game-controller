## The Shape Race controls on the screen: it hands input to shape_touch and shows the floating stick, Grab or Drop,
## and the two Turn buttons while a piece is held.
extends Control

const Controls := preload("res://scripts/shape/shape_controls.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")
const ShapeButton := preload("res://scripts/shape/shape_button.gd")
const Style := preload("res://scripts/style.gd")
const Keys := preload("res://scripts/shape/shape_keys.gd")
const ControlCounts := preload("res://scripts/stats/control_counts.gd")

## Player words; placeholders.
const GRAB_WORD := "Grab"
const DROP_WORD := "Drop"
## The knob, and how far it rolls, as shares of the stick's travel radius.
const KNOB_SHARE := 0.45
const ROLL_SHARE := 0.75
## The edge grows with the ring, so a big stick's line keeps its look; the minimum is today's 3 px, which a small ring
## (0.03 of 50 px is 1.5 px) would otherwise lose on a phone.
const EDGE_SHARE := 0.03
const EDGE_MIN_PX := 3.0
const RING_CORNERS := 40
## The stick is always see-through, so that it can be big and lie over the board: the ring's fill lightest, its edge
## and the knob strong enough to aim by.
const FILL_ALPHA := 0.35
const LINE_ALPHA := 0.6
## A floating stick nobody touches is fainter still, as on today's phone, to say only where a thumb may go. A fixed
## one is the place to touch, so it is not.
const IDLE_SHARE := 0.8

var touch := Touch.new()
var keys := Keys.new()
var grab := ShapeButton.new()
var turn_ccw := ShapeButton.new()
var turn_cw := ShapeButton.new()

## Where the stick is drawn while nobody touches it.
var idle_at := Vector2.ZERO
## A TV has no finger for the stick, so none is drawn; Grab and Turn stay, as they say what the remote does.
var tv := false
## The play stats' counts of a joined phone; null counts nothing.
var counts: ControlCounts

var _layout: Layout
## The stick as last drawn: its middle and radius; its push and how strong its lines are.
var _ring := Vector3.ZERO
var _push := Vector3.ZERO


## Whether the stick is drawn.
func stick_shown() -> bool:
	return not tv


## How strongly the stick is drawn now: the ring's fill, or else its edge and the knob.
func stick_alpha(fill: bool) -> float:
	var full := FILL_ALPHA if fill else LINE_ALPHA
	return full if touch.stick_held() or not touch.floating else full * IDLE_SHARE


## The width of the edge of the ring and of the knob: a share of the ring's radius, never under the minimum.
func edge_px(radius_px: float) -> float:
	return maxf(radius_px * EDGE_SHARE, EDGE_MIN_PX)


## Where the stick is drawn: its middle, while a finger holds it.
func _middle() -> Vector2:
	return touch.stick_center if touch.stick_held() else idle_at


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	grab.name = "GrabButton"
	turn_ccw.name = "TurnLeft"
	turn_cw.name = "TurnRight"
	turn_ccw.turn = -1
	turn_cw.turn = 1
	for button: ShapeButton in [grab, turn_ccw, turn_cw]:
		add_child(button)
	show_state(false)


func place(layout: Layout) -> void:
	_layout = layout
	touch.place(layout)
	grab.place(layout.grab)
	turn_ccw.place(layout.turn_ccw)
	turn_cw.place(layout.turn_cw)
	idle_at = layout.stick_rest
	_show_down()


## Fingers, keys and pads at once: two of a kind are one, never faster.
func read(dt_s: float = 0.0) -> Controls:
	var controls := touch.read()
	var other := keys.read(dt_s)
	controls.move = (controls.move + other.move).limit_length()
	controls.turn_buttons = clampi(controls.turn_buttons + other.turn_buttons, -1, 1)
	controls.turn_stick = other.turn_stick
	controls.grab = controls.grab or other.grab
	return controls


func show_state(holding: bool) -> void:
	touch.set_holding(holding)
	keys.set_holding(holding)
	grab.label.text = DROP_WORD if holding else GRAB_WORD
	turn_ccw.visible = holding
	turn_cw.visible = holding
	_show_down()


func _enter_tree() -> void:
	Input.joy_connection_changed.connect(_on_pad_changed)


func _exit_tree() -> void:
	Input.joy_connection_changed.disconnect(_on_pad_changed)


func _input(event: InputEvent) -> void:
	touch.take(event)
	keys.take(event)
	if _counting():
		counts.event(event)
	_show_down()
	if keys.pressed_now >= 0 and _counting():
		_count_key(keys.pressed_now)


# The arrows move as the stick does. A button a finger holds is counted already.
func _count_key(role: int) -> void:
	match role:
		Keys.Role.OK:
			if not touch.is_down(Touch.Role.GRAB):
				counts.tap("grab")
		Keys.Role.TURN_CCW:
			if not touch.is_down(Touch.Role.TURN_CCW):
				counts.tap("turn_left")
		Keys.Role.TURN_CW:
			if not touch.is_down(Touch.Role.TURN_CW):
				counts.tap("turn_right")
		_:
			if not touch.stick_held():
				counts.tap("stick")


## A finger, key or button lifted while the app is away is never reported.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED]:
		touch.release_all()
		keys.release_all()
		_show_down()


func _on_pad_changed(device: int, connected: bool) -> void:
	if not connected:
		keys.drop_device(device)


## Whether these controls are counted; their count begins once they show, and lifts are told to it also after.
func _counting() -> bool:
	# Off first: this runs on every picture, and begin() would be handed a new list each time.
	if counts == null or counts.off:
		return false
	if not counts.running("grab") and _layout != null and is_visible_in_tree():
		# The one on top last, as a press is taken.
		counts.begin(get_viewport_rect().size, {"landing": _layout.landing, "stick": _layout.stick,
			"turn_left": _layout.turn_ccw, "turn_right": _layout.turn_cw, "grab": _layout.grab})
	return counts.running("grab")


func _count_held() -> void:
	if not _counting():
		return
	counts.held("grab", touch.is_down(Touch.Role.GRAB))
	counts.held("turn_left", touch.is_down(Touch.Role.TURN_CCW))
	counts.held("turn_right", touch.is_down(Touch.Role.TURN_CW))
	counts.held("stick", touch.stick_held())
	counts.stick(touch.stick_held(), touch.stick_value.length())


func _show_down() -> void:
	_count_held()
	grab.set_down(touch.is_down(Touch.Role.GRAB))
	turn_ccw.set_down(touch.is_down(Touch.Role.TURN_CCW))
	turn_cw.set_down(touch.is_down(Touch.Role.TURN_CW))
	var at := _middle()
	var ring := Vector3(at.x, at.y, touch.stick_radius_px)
	var push := Vector3(touch.stick_value.x, touch.stick_value.y, stick_alpha(false) if stick_shown() else 0.0)
	if ring != _ring or push != _push:
		_ring = ring
		_push = push
		queue_redraw()


func _draw() -> void:
	if not stick_shown():
		return
	var at := _middle()
	var radius := touch.stick_radius_px
	var edge := edge_px(radius)
	var line := Color(Style.INK, stick_alpha(false))
	draw_circle(at, radius, Color(Style.CARD, stick_alpha(true)))
	draw_arc(at, radius, 0.0, TAU, RING_CORNERS, line, edge, true)
	var knob := at + touch.stick_value * radius * ROLL_SHARE
	draw_circle(knob, radius * KNOB_SHARE, Color(Style.ACCENT, stick_alpha(false)))
	draw_arc(knob, radius * KNOB_SHARE, 0.0, TAU, RING_CORNERS, line, edge, true)
