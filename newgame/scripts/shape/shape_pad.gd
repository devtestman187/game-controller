## The Shape Race controls on the screen: it hands input to shape_touch and shows the floating stick, Grab or Drop,
## and the two Turn buttons while a piece is held.
extends Control

const Controls := preload("res://scripts/shape/shape_controls.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Touch := preload("res://scripts/shape/shape_touch.gd")
const ShapeButton := preload("res://scripts/shape/shape_button.gd")
const Style := preload("res://scripts/style.gd")

## Player words; placeholders.
const GRAB_WORD := "Grab"
const DROP_WORD := "Drop"
## The knob, and how far it rolls, as shares of the stick's travel radius.
const KNOB_SHARE := 0.45
const ROLL_SHARE := 0.75
const RING_EDGE_PX := 3.0
const RING_CORNERS := 40
## A stick nobody touches is shown faintly, as on today's phone, to say where a thumb may go.
const IDLE_ALPHA := 0.45

var touch := Touch.new()
var grab := ShapeButton.new()
var turn_ccw := ShapeButton.new()
var turn_cw := ShapeButton.new()

var _idle_at := Vector2.ZERO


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
	_idle_at = Vector2(layout.stick.get_center().x, layout.grab.get_center().y)
	_show_down()


func read() -> Controls:
	return touch.read()


func show_state(holding: bool) -> void:
	touch.set_holding(holding)
	grab.label.text = DROP_WORD if holding else GRAB_WORD
	turn_ccw.visible = holding
	turn_cw.visible = holding
	_show_down()


func _input(event: InputEvent) -> void:
	touch.take(event)
	_show_down()


## A finger lifted while the app is away is never reported.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT,
			NOTIFICATION_APPLICATION_PAUSED]:
		touch.release_all()
		_show_down()


func _show_down() -> void:
	grab.set_down(touch.is_down(Touch.Role.GRAB))
	turn_ccw.set_down(touch.is_down(Touch.Role.TURN_CCW))
	turn_cw.set_down(touch.is_down(Touch.Role.TURN_CW))
	queue_redraw()


func _draw() -> void:
	var held := touch.stick_held()
	var at := touch.stick_center if held else _idle_at
	var radius := touch.stick_radius_px
	var alpha := 1.0 if held else IDLE_ALPHA
	draw_circle(at, radius, Color(Style.CARD, alpha))
	draw_arc(at, radius, 0.0, TAU, RING_CORNERS, Color(Style.INK, alpha), RING_EDGE_PX, true)
	var knob := at + touch.stick_value * radius * ROLL_SHARE
	draw_circle(knob, radius * KNOB_SHARE, Color(Style.ACCENT, alpha))
	draw_arc(knob, radius * KNOB_SHARE, 0.0, TAU, RING_CORNERS, Color(Style.INK, alpha), RING_EDGE_PX, true)
