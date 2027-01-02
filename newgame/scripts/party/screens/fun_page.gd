## "Was that fun?": three round faces (big smile 3, small smile 2, plain 1; no sad face) and "Skip". One press on a
## face answers once, that face hops, then the page goes. It goes by itself after 20 s. Nothing is sent or saved here.
extends Control

signal answered(value: int)
signal gone

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Focus := preload("res://scripts/party/screens/party_focus.gd")
const PageStick := preload("res://scripts/party/screens/page_stick.gd")

const TITLE_WORDS := "Was that fun?"
## Seconds with nothing pressed before the page goes by itself.
const TIMEOUT_S := 20.0
## Seconds the chosen face hops before the page goes.
const HOP_S := 0.5
## Face sizes are shares of the safe area: at most 42 % of its height and 20 % of its width, so they grow with a TV
## or an iPad. At 390 px high a face is 164 px, above the 120 px floor on a phone.
const FACE_HIGH := 0.42
const FACE_WIDE := 0.2
const FACE_GAP := 0.04
const FACES_TOP := 0.24
const TITLE_TOP := 0.05
const TITLE_TEXT := 0.13
## Inside a face, as shares of its size: the disc's radius, the hop, the edge, the eyes and the mouth.
const RADIUS := 0.46
const HOP_SHARE := 0.08
const EDGE_SHARE := 0.05
const EYE_X := 0.38
const EYE_Y := 0.22
const EYE_SHARE := 0.06
const MOUTH_SHARE := 0.09
const MOUTH_LIFT := 0.1
const MOUTH_BIG := 0.5
const MOUTH_SMALL := 0.3
const LINE_HALF := 0.35
const LINE_DOWN := 0.3
## Where a smile starts, as an angle; its end is the mirror angle, so the smile is symmetric.
const SMILE_BIG_START := 0.15 * PI
const SMILE_SMALL_START := 0.3 * PI
const FACE_POINTS := 64
const SMILE_POINTS := 24
## Fill by value minus one: plain, small smile, big smile.
const FILLS: Array[Color] = [Color("d9cdf0"), Color("8fd3ff"), Color("ffd45c")]
## The faces from left to right, the big smile first.
const VALUES: Array[int] = [3, 2, 1]
## The face a remote or pad starts from, by its place in VALUES: the one that leans neither way.
const MIDDLE := 1
const FIRST_WAYS: Array[StringName] = [&"ui_left", &"ui_right", &"ui_up", &"ui_down"]

var _paper := Parts.paper()
var _title := Parts.line("Title", TITLE_WORDS)
var _skip := Parts.button("Skip", "Skip")
var _faces: Array[Button] = []
var _canvases: Array[Control] = []
var _elapsed_s := 0.0
var _hop_s := 0.0
var _hop_value := 0
var _answered := false
var _gone := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paper.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_paper)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title)
	for value: int in VALUES:
		_faces.append(_face(value))
	_skip.pressed.connect(_skip_pressed)
	add_child(_skip)
	PageStick.new(self)


## Once, in the tree and laid out. Nothing is marked, so that no answer is pushed; what the page covers lets go too.
func show_page() -> void:
	_link_focus()
	get_viewport().gui_release_focus()


## The first arrow, pad or stick press marks the middle face and does no more: the engine's own move would jump to
## whatever it found. Heard after the page's stick latch, so that a held stick stays there.
func _input(event: InputEvent) -> void:
	var marked := get_viewport().gui_get_focus_owner()
	if marked != null and is_ancestor_of(marked):
		return
	for way: StringName in FIRST_WAYS:
		if event.is_action_pressed(way, true):
			_faces[MIDDLE].grab_focus()
			get_viewport().set_input_as_handled()
			return


func lay_out(area: Rect2) -> void:
	if is_inside_tree():
		_paper.size = get_viewport_rect().size
	Parts.place_line(_title, area, TITLE_TOP, roundi(area.size.y * TITLE_TEXT))
	var side := minf(area.size.y * FACE_HIGH, area.size.x * FACE_WIDE)
	# A face the width holds back stands lower, so the row stays in the middle of the place kept for it.
	var top := area.size.y * FACES_TOP + (area.size.y * FACE_HIGH - side) / 2.0
	var gap := area.size.x * FACE_GAP
	var row := side * float(VALUES.size()) + gap * float(VALUES.size() - 1)
	var left := area.position.x + (area.size.x - row) / 2.0
	for i in _faces.size():
		_faces[i].position = Vector2(left + (side + gap) * i, area.position.y + top)
		_faces[i].size = Vector2(side, side)
	Parts.place(_skip, Parts.flat_rect(area), Parts.FLAT_TEXT, area)


## Runs the hop and the 20 s on the step time. The test calls it too, so no test waits for real time.
func advance(delta: float) -> void:
	if _gone:
		return
	if _answered:
		_hop_s += delta
		for canvas in _canvases:
			canvas.queue_redraw()
		if _hop_s >= HOP_S:
			_go()
		return
	_elapsed_s += delta
	if _elapsed_s >= TIMEOUT_S:
		_go()


func _process(delta: float) -> void:
	advance(delta)


func _face(value: int) -> Button:
	var b := Parts.button("Face_%d" % value, "")
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	b.pressed.connect(_answer.bind(value))
	var canvas := Control.new()
	canvas.name = "Drawing"
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	canvas.draw.connect(_draw_face.bind(canvas, value))
	b.add_child(canvas)
	_canvases.append(canvas)
	add_child(b)
	return b


func _answer(value: int) -> void:
	if _answered or _gone:
		return
	_answered = true
	_hop_value = value
	answered.emit(value)


func _skip_pressed() -> void:
	if not _answered:
		_go()


func _go() -> void:
	if _gone:
		return
	_gone = true
	gone.emit()


## The face's disc, eyes and mouth; the chosen face is lifted by a sine over the hop.
func _draw_face(canvas: Control, value: int) -> void:
	var r := canvas.size.x * RADIUS
	var hop := 0.0
	if _answered and value == _hop_value:
		hop = sin(PI * minf(_hop_s / HOP_S, 1.0)) * canvas.size.y * HOP_SHARE
	var c := canvas.size / 2.0 + Vector2(0.0, -hop)
	var ink: Color = Style.INK
	canvas.draw_circle(c, r, FILLS[value - 1])
	canvas.draw_arc(c, r, 0.0, TAU, FACE_POINTS, ink, r * EDGE_SHARE)
	for side: float in [-1.0, 1.0]:
		canvas.draw_circle(c + Vector2(side * r * EYE_X, -r * EYE_Y), r * EYE_SHARE, ink)
	_draw_mouth(canvas, value, c, r)


func _draw_mouth(canvas: Control, value: int, c: Vector2, r: float) -> void:
	var ink: Color = Style.INK
	var width := r * MOUTH_SHARE
	if value == 1:
		var half := r * LINE_HALF
		var at := c + Vector2(0.0, r * LINE_DOWN)
		canvas.draw_line(at - Vector2(half, 0.0), at + Vector2(half, 0.0), ink, width)
		return
	var big := value == 3
	var reach := r * (MOUTH_BIG if big else MOUTH_SMALL)
	var start: float = SMILE_BIG_START if big else SMILE_SMALL_START
	canvas.draw_arc(c + Vector2(0.0, -r * MOUTH_LIFT), reach, start, PI - start, SMILE_POINTS, ink, width)


## The faces go left and right, Skip below the middle one; Tab goes through them all.
func _link_focus() -> void:
	var last := _faces.size() - 1
	for i in _faces.size():
		Focus.neighbors(_faces[i], _faces[maxi(i - 1, 0)], _faces[i], _faces[mini(i + 1, last)], _skip)
	Focus.neighbors(_skip, _skip, _faces[1], _skip, _skip)
	var order: Array[Control] = [_faces[0], _faces[1], _faces[2], _skip]
	Focus.ring(order)
