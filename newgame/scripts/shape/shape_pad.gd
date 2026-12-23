## The Shape Race controls on the screen: it hands input to shape_touch and shows the floating stick, Grab or Drop,
## and the two Turn buttons while a piece is held.
extends Control

const Controls := preload("res://scripts/shape/shape_controls.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")
const ShapeButton := preload("res://scripts/shape/shape_button.gd")
const Style := preload("res://scripts/style.gd")
const Keys := preload("res://scripts/shape/shape_keys.gd")

## Player words; placeholders.
const GRAB_WORD := "Grab"
const DROP_WORD := "Drop"
## The knob, and how far it rolls, as shares of the stick's travel radius.
const KNOB_SHARE := 0.45
const ROLL_SHARE := 0.75
const RING_EDGE_PX := 3.0
const RING_CORNERS := 40
## A floating stick nobody touches is shown faintly, as on today's phone, to say where a thumb may go. A fixed one
## is the place to touch, so it is drawn in full.
const IDLE_ALPHA := 0.45
## A stick drawn over the board or the tray is see-through, so the outlines and the player show through it.
const OVER_BOARD_ALPHA := 0.35

var touch := Touch.new()
var keys := Keys.new()
var grab := ShapeButton.new()
var turn_ccw := ShapeButton.new()
var turn_cw := ShapeButton.new()

## Where the stick is drawn while nobody touches it.
var idle_at := Vector2.ZERO
## The board and the tray from the layout, for the see-through check.
var board := Rect2()
var tray := Rect2()
## A TV has no finger for the stick, so none is drawn; Grab and Turn stay, as they say what the remote does.
var tv := false


## Whether the stick is drawn.
func stick_shown() -> bool:
	return not tv


## How strongly the stick is drawn now.
func stick_alpha() -> float:
	if _over_board_or_tray():
		return OVER_BOARD_ALPHA
	return 1.0 if touch.stick_held() or not touch.floating else IDLE_ALPHA


## Where the stick is drawn: its middle, while a finger holds it.
func _middle() -> Vector2:
	return touch.stick_center if touch.stick_held() else idle_at


## Whether the ring as drawn overlaps the board or the tray.
func _over_board_or_tray() -> bool:
	var at := _middle()
	return _circle_hits(at, touch.stick_radius_px, board) or _circle_hits(at, touch.stick_radius_px, tray)


## A circle overlaps a rectangle when the rectangle's point nearest the circle's middle is nearer than the radius.
static func _circle_hits(at: Vector2, radius: float, rect: Rect2) -> bool:
	return at.distance_to(at.clamp(rect.position, rect.end)) < radius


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
	touch.place(layout)
	grab.place(layout.grab)
	turn_ccw.place(layout.turn_ccw)
	turn_cw.place(layout.turn_cw)
	idle_at = layout.stick_rest
	board = layout.board
	tray = layout.tray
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
	_show_down()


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


func _show_down() -> void:
	grab.set_down(touch.is_down(Touch.Role.GRAB))
	turn_ccw.set_down(touch.is_down(Touch.Role.TURN_CCW))
	turn_cw.set_down(touch.is_down(Touch.Role.TURN_CW))
	queue_redraw()


func _draw() -> void:
	if not stick_shown():
		return
	var at := _middle()
	var radius := touch.stick_radius_px
	var alpha := stick_alpha()
	draw_circle(at, radius, Color(Style.CARD, alpha))
	draw_arc(at, radius, 0.0, TAU, RING_CORNERS, Color(Style.INK, alpha), RING_EDGE_PX, true)
	var knob := at + touch.stick_value * radius * ROLL_SHARE
	draw_circle(knob, radius * KNOB_SHARE, Color(Style.ACCENT, alpha))
	draw_arc(knob, radius * KNOB_SHARE, 0.0, TAU, RING_CORNERS, Color(Style.INK, alpha), RING_EDGE_PX, true)
