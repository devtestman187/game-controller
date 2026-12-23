## The big screen's open ranking, at the top right with no panel: the lap on top, and under it a row per car in place
## order with its place, its face and its words. A row is written only when its words or its car change.
extends Control

const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const Words := preload("res://scripts/race/race_party_times.gd")
const CarTimes := preload("res://scripts/rally/rally_car_times.gd")
const Style := preload("res://scripts/style.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")

## Text and faces as shares of the safe height, from the sketch: 43 and 51 px of 1080 (the floor for text is 27).
const TEXT_HIGH := 0.04
const FACE_HIGH := 0.047
## From one row to the next, as a share of the safe height: 56 px of 1080, so that four rows end over the road.
const PITCH_HIGH := 56.0 / 1080.0
## A car always wins over the ranking: what has one behind it is this solid, out of 1.
const BEHIND_ALPHA := 0.25
## How long it takes to give way and to come back; a little under the 0.15 s and 0.3 s asked for.
const GIVE_WAY_S := 0.12
const COME_BACK_S := 0.25
## The room between place, face and words, and under Back, as shares of the safe height.
const GAP := 0.012
## The share of the safe area that stays free at the top and the right edge.
const EDGE_FREE := 0.025
## The longest words of a row that is not flashing: rows are placed for it, so that the faces stand in a line.
const COLUMN_WORDS := "0:00.0"
const SPLIT_INK: Dictionary[Words.Tone, Color] = {Words.Tone.EQUAL: Style.INK,
	Words.Tone.SLOWER: Color("#8e1f1a"), Words.Tone.FASTER: Color("#1b5e20")}
## How solid the words and faces are, so that the picture shows through a little. The plan asked for about 85 percent;
## the dark green on a tree behind the rows needs 90 to reach 4.5 to 1.
const DRAWN_ALPHA := 0.9
## The light soft edge round every letter, which stands in for a panel: its color, and its width (Godot's outline size,
## of which about half shows) as a share of the text's size.
const EDGE_INK := Color(Style.PAPER, 0.95)
const EDGE_SHARE := 0.2


## One row: place, face, words.
class RowView extends Control:
	var car := ""
	var place_label := Style.label("", Style.number_font(), 16)
	var face := TextureRect.new()
	var time_label := Style.label("", Style.number_font(), 16)
	var split_label := Style.label("", Style.number_font(), 16)
	var tone := Words.Tone.EQUAL
	var happy := false

	func _init(index: int) -> void:
		name = "Rank%d" % index
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		place_label.name = "RankPlace%d" % index
		time_label.name = "RankTime%d" % index
		split_label.name = "RankSplit%d" % index
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for part: Control in [place_label, face, time_label, split_label]:
			add_child(part)

	func says(id: String, words: Words.Row) -> bool:
		return car == id and time_label.text == words.text and split_label.text == words.split and tone == words.tone


var lap := Style.label("", Style.number_font(), 16)
var rows: Array[RowView] = []
## How often a label or face has been given something new.
var writes := 0
## Where the lap line starts and everything ends on the right, for the clock that takes the lap's place.
var top_px := 0.0
var right_px := 0.0

var _words := Words.new()
var _faces: Dictionary[String, Texture2D] = {}
var _happy_faces: Dictionary[String, Texture2D] = {}
var _times: Dictionary[String, CarTimes] = {}
var _rank_in_s := 0.0
var _high := 0.0
var _rows_top := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = DRAWN_ALPHA
	for i in RaceSession.MAX_PLAYERS:
		rows.append(RowView.new(i))
		add_child(rows[i])
	lap.name = "RankLap"
	add_child(lap)
	for label: Label in _labels():
		label.add_theme_color_override("font_outline_color", EDGE_INK)


## taken_px: how far down something else holds the corner (0 for nothing).
func lay_out(safe: Rect2, taken_px: float) -> void:
	_high = safe.size.y
	right_px = roundf(safe.end.x - safe.size.x * EDGE_FREE)
	top_px = roundf(safe.position.y + safe.size.y * EDGE_FREE)
	if taken_px > 0.0:
		top_px = maxf(top_px, roundf(taken_px + _high * GAP))
	var px := roundi(_high * TEXT_HIGH)
	for label: Label in _labels():
		label.add_theme_font_size_override("font_size", px)
		label.add_theme_constant_override("outline_size", roundi(px * EDGE_SHARE))
		Style.fit(label)
	_rows_top = top_px + lap.size.y
	_place_lap()
	for i in rows.size():
		_place_row(i)


## A new race, with each car's two faces.
func start(session: RaceSession, faces: Dictionary[String, Texture2D],
		happy_faces: Dictionary[String, Texture2D]) -> void:
	_faces = faces
	_happy_faces = happy_faces
	_times.clear()
	for id in session.places():
		_times[id] = session.times_of(id)
	_words.start()
	_rank_in_s = 0.0
	for row in rows:
		row.car = ""


## delta_s: the race time since the last call. The order and the gaps are asked for only so often: no child reads
## faster. A car crossing the line is shown at once.
func refresh(session: RaceSession, delta_s: float) -> void:
	var flashed := _words.tick(_times, delta_s)
	_rank_in_s -= delta_s
	if not flashed and delta_s > 0.0 and _rank_in_s > RaceHud.TIMER_SLACK_S:
		return
	_rank_in_s = RaceHud.RANK_EVERY_S
	var order := session.places()
	_show_lap("Lap %d of %d" % [session.lap_of(order[0]), session.sim.settings.laps])
	for i in rows.size():
		rows[i].visible = i < order.size()
		if i < order.size():
			_show_row(i, order[i], _words.row(order[i], i, _times[order[i]]))


## `state`: what the driver of that row's car shows. Their face laughs during a gain and a win.
func show_mood(index: int, state: DriverState) -> void:
	var row := rows[index]
	var happy := state.kind == DriverState.Kind.GAIN or state.kind == DriverState.Kind.WIN
	if row.happy == happy:
		return
	writes += 1
	row.happy = happy
	row.face.texture = _face_of(row.car, happy)


func _face_of(id: String, happy: bool) -> Texture2D:
	return _happy_faces[id] if happy else _faces[id]


## car_boxes: where the cars show on the screen. The lap line and each row give way to one behind them.
func give_way(car_boxes: Array[Rect2], delta_s: float) -> void:
	fade(lap, car_boxes, delta_s)
	for row in rows:
		fade(row, car_boxes, delta_s)


## One part's next step toward faded, with a car behind it, or back to solid. Nothing is made here: it runs each picture.
static func fade(part: Control, car_boxes: Array[Rect2], delta_s: float) -> void:
	var box := part.get_global_rect()
	var solid := 1.0
	var takes_s := COME_BACK_S
	for car in car_boxes:
		if box.intersects(car):
			solid = BEHIND_ALPHA
			takes_s = GIVE_WAY_S
			break
	part.modulate.a = move_toward(part.modulate.a, solid, (1.0 - BEHIND_ALPHA) / takes_s * delta_s)


## One box round the lap line and the rows, whether they show just now or not. It makes nothing: it runs each picture.
func covered() -> Rect2:
	var out := lap.get_global_rect()
	for row in rows:
		if row.visible:
			out = out.merge(row.get_global_rect())
	return out


## The boxes of everything that shows.
func parts() -> Array[Control]:
	var out: Array[Control] = []
	if lap.visible:
		out.append(lap)
	for row in rows:
		if row.visible:
			out.append(row)
	return out


func _labels() -> Array[Label]:
	var out: Array[Label] = [lap]
	for row in rows:
		out.append_array([row.place_label, row.time_label, row.split_label])
	return out


func _show_lap(text: String) -> void:
	if lap.text == text:
		return
	writes += 1
	lap.text = text
	Style.fit(lap)
	_place_lap()


func _show_row(index: int, id: String, words: Words.Row) -> void:
	var row := rows[index]
	if row.says(id, words):
		return
	writes += 1
	# Another car in this row is plain until its own driver is looked at.
	row.happy = row.happy and row.car == id
	row.car = id
	row.tone = words.tone
	row.face.texture = _face_of(id, row.happy)
	row.place_label.text = str(index + 1)
	row.time_label.text = words.text
	row.split_label.text = words.split
	row.split_label.add_theme_color_override("font_color", SPLIT_INK[words.tone])
	for label: Label in [row.place_label, row.time_label, row.split_label]:
		Style.fit(label)
	_place_row(index)


func _place_lap() -> void:
	lap.position = Vector2(right_px - lap.size.x, top_px).round()


# Right-aligned: split, words, face, place. A row with more words than the column moves its face and place aside.
func _place_row(index: int) -> void:
	var row := rows[index]
	var px := row.time_label.get_theme_font_size("font_size")
	var font := row.time_label.get_theme_font("font")
	var side := roundf(_high * FACE_HIGH)
	var gap := roundf(_high * GAP)
	# The rows stand closer than the font's line is high: only its empty room above and under overlaps.
	var high := roundf(_high * PITCH_HIGH)
	var number := ceilf(font.get_string_size("8", HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var column := ceilf(font.get_string_size(COLUMN_WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	var split_wide := 0.0 if row.split_label.text.is_empty() else row.split_label.size.x + gap
	var words := maxf(column, row.time_label.size.x + split_wide)
	row.size = Vector2(number + gap + side + gap + words, high)
	row.position = Vector2(right_px - row.size.x, _rows_top + index * high).round()
	row.place_label.position = Vector2(0.0, (high - row.place_label.size.y) / 2.0).round()
	row.face.size = Vector2(side, side)
	row.face.position = Vector2(number + gap, (high - side) / 2.0).round()
	var y := (high - row.time_label.size.y) / 2.0
	row.split_label.position = Vector2(row.size.x - row.split_label.size.x, y).round()
	row.time_label.position = Vector2(row.size.x - split_wide - row.time_label.size.x, y).round()
