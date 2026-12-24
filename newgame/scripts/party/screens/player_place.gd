## One of the four places of the row: a card in the seat's color with the face, the name and at most one mark, or an
## empty card with a faint edge for a free place. It writes only what differs from what it shows.
extends Panel

const Style := preload("res://scripts/style.gd")
const Hud := preload("res://scripts/hud.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")

## The face of somebody who is away.
const AWAY_COLOR := Color("#a6a6a6")
const FREE_EDGE_ALPHA := 0.35
## Shares of the place's height: the face, the space around things, the card's edge and, of its width, a mark.
const FACE_HIGH := 0.42
const PAD := 0.04
const EDGE := 0.025
const MARK_WIDE := 0.5

var writes := 0

var _faces: Dictionary[Color, Texture2D]
var _box := StyleBoxFlat.new()
var _face := TextureRect.new()
var _name: Label
var _points: Label
var _gain: Label
var _mark := PlayerMark.new()
## What is on screen now: seat 0 is a free place.
var _seat := -1
var _away := false
var _shows := RowPlayer.Mark.NONE


## faces: the face pictures already painted, by color, shared by the places of a row.
func _init(faces: Dictionary[Color, Texture2D]) -> void:
	_faces = faces
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.set_corner_radius_all(16)
	add_theme_stylebox_override("panel", _box)
	_face.name = "Face"
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_name = _text("Name", Style.title_font())
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_points = _text("Points", Style.number_font())
	_gain = _text("Gain", Style.number_font())
	_mark.name = "Mark"
	add_child(_mark)
	_hide_marks()
	show_player(null)


## null: a free place.
func show_player(player: RowPlayer) -> void:
	var seat := 0 if player == null else player.seat
	var away := player != null and player.away
	if seat != _seat:
		_paint_card(seat)
	if seat != _seat or away != _away:
		_paint_face(seat, away)
	_seat = seat
	_away = away
	_write(_name, "" if player == null else player.player_name)
	# A free place and a car without a name have no line of text at all.
	_name.visible = _name.text != ""
	_show_mark(player)


## Sizes the things in a place of this size; area_high is the safe height the text is a share of.
func layout(place: Vector2, name_px: int, area_high: float) -> void:
	size = place
	var pad := place.y * PAD
	var side := minf(place.y * FACE_HIGH, place.x - pad * 2.0)
	_face.position = Vector2((place.x - side) / 2.0, pad)
	_face.size = Vector2(side, side)
	_name.add_theme_font_size_override("font_size", name_px)
	_name.position = Vector2(pad, pad * 1.5 + side)
	_name.size = Vector2(place.x - pad * 2.0, ceilf(_name.get_theme_font("font").get_height(name_px)))
	_points.add_theme_font_size_override("font_size", int(area_high * Parts.POINTS_TEXT))
	_gain.add_theme_font_size_override("font_size", int(area_high * Parts.GAIN_TEXT))
	_box.set_border_width_all(maxi(int(place.y * EDGE), 3))
	_arrange_status()


func _text(node_name: String, font: Font) -> Label:
	var l := Style.label("", font, 16)
	l.name = node_name
	add_child(l)
	return l


func _paint_card(seat: int) -> void:
	_box.bg_color = Style.CARD if seat > 0 else Style.PAPER
	_box.border_color = Kit.COLORS[seat - 1] if seat > 0 else Color(Style.DISABLED_INK, FREE_EDGE_ALPHA)
	writes += 1


func _paint_face(seat: int, away: bool) -> void:
	_face.visible = seat > 0
	if seat > 0:
		var color := AWAY_COLOR if away else Kit.COLORS[seat - 1]
		if not _faces.has(color):
			_faces[color] = Hud.face(color)
		_face.texture = _faces[color]
	writes += 1


func _write(l: Label, text: String) -> bool:
	if l.text == text:
		return false
	l.text = text
	writes += 1
	return true


func _hide_marks() -> void:
	_points.visible = false
	_gain.visible = false
	_mark.visible = false


func _show_mark(player: RowPlayer) -> void:
	var shows := RowPlayer.Mark.NONE if player == null else player.mark
	var counted := shows == RowPlayer.Mark.POINTS or shows == RowPlayer.Mark.GAIN
	var changed := false
	if counted:
		changed = _write(_points, str(player.points))
	if shows == RowPlayer.Mark.GAIN:
		changed = _write(_gain, "+%d" % player.gain) or changed
	if shows != _shows:
		_shows = shows
		_points.visible = counted
		_gain.visible = shows == RowPlayer.Mark.GAIN
		_mark.visible = shows == RowPlayer.Mark.READY or shows == RowPlayer.Mark.CROWN
		_mark.show_mark(shows)
		writes += 1
		changed = true
	if changed:
		_arrange_status()


## Centers the mark, or the points with the gain beside them, in what is left under the name.
func _arrange_status() -> void:
	var top := _name.position.y + _name.size.y
	var free := Rect2(0, top, size.x, size.y - size.y * PAD - top)
	var side := minf(free.size.y, size.x * MARK_WIDE)
	_mark.size = Vector2(side, side)
	_mark.position = free.get_center() - _mark.size / 2.0
	_mark.queue_redraw()
	Style.fit(_points)
	Style.fit(_gain)
	var gap := size.x * PAD if _gain.visible else 0.0
	var wide := _points.size.x + (gap + _gain.size.x if _gain.visible else 0.0)
	_points.position = Vector2((size.x - wide) / 2.0, free.get_center().y - _points.size.y / 2.0)
	_gain.position = Vector2(_points.position.x + _points.size.x + gap,
		_points.position.y + _points.size.y - _gain.size.y)
