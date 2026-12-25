## One of the four places of the row: a card in the player's color with the player's head, the name and what the mark says
## (nothing, a ready tick, points, or points with a crown on the head), or an empty card with a faint edge for a free
## place. It writes only what differs from what it shows.
extends Panel

const Style := preload("res://scripts/style.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")

const FREE_EDGE_ALPHA := 0.35
## Shares of the place's height: the face, the space around things, the card's edge and, of its width, a mark.
const FACE_HIGH := 0.365
const PAD := 0.04
## The air above the face, in pads.
const TOP_PADS := 2.0
const EDGE := 0.025
const MARK_WIDE := 0.5
## How far a crown's point stands above the head picture, as a share of the picture's side.
const CROWN_ABOVE := 0.28

var writes := 0

var _crown_room := false
var _box := StyleBoxFlat.new()
var _face := TextureRect.new()
var _name: Label
var _points: Label
var _gain: Label
var _mark := PlayerMark.new()
## What is on screen now: seat 0 is a free place.
var _seat := -1
var _away := false
## The color and hat shown, kept by value: a pick changes the player's look in place; and the color set shown.
var _set := -1
var _color := -1
var _hat := ""
var _shows := RowPlayer.Mark.NONE
## The smallest and the largest font size of a name at this layout.
var _name_floor := 0
var _name_big := 0


## crown_room: leave room over the face for a crown.
func _init(crown_room: bool) -> void:
	_crown_room = crown_room
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", _box)
	_face.name = "Face"
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_name = _text("Name", Style.title_font())
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	var look: PlayerLook = null if player == null else player.look
	var color := -1 if look == null else look.color
	var hat := "" if look == null else look.hat
	var other := seat != _seat or color != _color or _set != PlayerColors.active()
	if other:
		_paint_card(look)
	if other or away != _away or hat != _hat:
		_paint_face(look, away)
	_set = PlayerColors.active()
	_seat = seat
	_away = away
	_color = color
	_hat = hat
	var called := "" if player == null else player.player_name
	# Setting a font size draws the label anew, even to the same size; layout sizes it for a new place.
	if _name.text != called:
		# The size first, so that a longer name never widens the label. It counts as the write of both.
		_size_name(called)
		_name.text = called
	# A free place and a car without a name have no line of text at all.
	_name.visible = _name.text != ""
	_show_mark(player)


## Sizes the things in a place of this size; area_high is the safe height the text is a share of.
func layout(place: Vector2, name_floor_px: int, area_high: float) -> void:
	size = place
	var pad := place.y * PAD
	var side := minf(place.y * FACE_HIGH, place.x - pad * 2.0)
	var top := pad + side * CROWN_ABOVE if _crown_room else pad * TOP_PADS
	_face.position = Vector2((place.x - side) / 2.0, top)
	_face.size = Vector2(side, side)
	_name_floor = name_floor_px
	_name_big = maxi(int(area_high * Parts.NAME_BIG_TEXT), name_floor_px)
	# A whole pixel, so that what stands right under the name does not reach into it.
	_name.position = Vector2(pad, floorf(_face.position.y + side + pad / 2.0))
	_size_name(_name.text)
	_box.set_corner_radius_all(Parts.radius_px(area_high))
	_points.add_theme_font_size_override("font_size", int(area_high * Parts.POINTS_TEXT))
	_gain.add_theme_font_size_override("font_size", int(area_high * Parts.GAIN_TEXT))
	_box.set_border_width_all(maxi(int(place.y * EDGE), 3))
	_arrange_status()


## As large as these words fit, between the two sizes. The label is as high as the largest, so that what stands under
## a short and a long name is level.
func _size_name(words: String) -> void:
	writes += 1
	if _name_floor == 0:
		return
	var px := _name_big if words == "" else clampi(Parts.name_px(words, size.x), _name_floor, _name_big)
	_name.add_theme_font_size_override("font_size", px)
	var high := ceilf(_name.get_theme_font("font").get_height(_name_big))
	_name.size = Vector2(size.x - size.y * PAD * 2.0, high)


func _text(node_name: String, font: Font) -> Label:
	var l := Style.label("", font, 16)
	l.name = node_name
	add_child(l)
	return l


## look: null for a free place.
func _paint_card(look: PlayerLook) -> void:
	_box.bg_color = Style.CARD if look != null else Style.PAPER
	_box.border_color = look.ink() if look != null else Color(Style.DISABLED_INK, FREE_EDGE_ALPHA)
	writes += 1


func _paint_face(look: PlayerLook, away: bool) -> void:
	_face.visible = look != null
	if look != null:
		_face.texture = Heads.for_look(look, away)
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
	var counted := shows != RowPlayer.Mark.NONE and shows != RowPlayer.Mark.READY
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


## Centers the tick, or the points with the gain beside them, in what is left under the name; a crown goes on the head.
func _arrange_status() -> void:
	var top := _name.position.y + _name.size.y
	var free := Rect2(0, top, size.x, size.y - size.y * PAD - top)
	if _shows == RowPlayer.Mark.CROWN:
		var crown := PlayerMark.crown_on(Rect2(_face.position, _face.size))
		_mark.position = crown.position
		_mark.size = crown.size
	else:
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
