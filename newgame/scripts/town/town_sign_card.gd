## One player's name card: white, edged in their color, the name over the star and the points, and a tick after them
## when they are ready. Away, only their gray head and "is away" stand under the name, so that it reads as the game's
## "<name> is away" and never as "<points> is away".
extends Panel

const Style := preload("res://scripts/style.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerMark := preload("res://scripts/party/screens/player_mark.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const Star := preload("res://scripts/town/town_star.gd")
const SignData := preload("res://scripts/town/town_sign_data.gd")
const Chip := preload("res://scripts/town/town_sign_chip.gd")
const AwaySign := preload("res://scripts/party/screens/away_sign.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")

## Room and edges as shares of the text's size; the left edge is wide so that the color shows from the sofa.
const PAD_SIDE := 0.3
const PAD_HIGH := 0.12
const EDGE := 0.12
const EDGE_LEFT := 0.34
const ROUND := 0.4
const SHADOW := 0.16
const SHADOW_COLOR := Color(0, 0, 0, 0.22)
## Between the star, the points and the tick.
const GAP := 0.18

var _title := Style.title_font()
var _number := Style.number_font()
var _name := Style.label("", _title, 1)
var _points := Style.label("", _number, 1)
var _star := Star.new()
var _tick := PlayerMark.new()
var _face := TextureRect.new()
var _away_words := Style.label("", _title, 1)
var _color := 0
var _ready_mark := false
var _away := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_name.name = "Name"
	_points.name = "Points"
	_star.name = "Star"
	_tick.name = "Tick"
	_face.name = "AwayFace"
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_away_words.name = "AwayWords"
	# The game's own words for an away player, without the name, which is over them.
	_away_words.text = (AwaySign.WORDS % "").strip_edges()
	for part: Control in [_name, _points, _star, _tick, _face, _away_words]:
		add_child(part)


## The cards' two fonts, each read the first time it is asked for: ahead of the first card, a step each.
static func load_name_font() -> void:
	_wide(Style.title_font(), "0", 16)


static func load_number_font() -> void:
	_wide(Style.number_font(), "0", 16)


func set_player(data: SignData) -> void:
	_name.text = data.name
	_points.text = str(data.points)
	_color = data.color
	_away = data.away
	_ready_mark = data.ready and not _away
	_star.visible = not _away
	_points.visible = not _away
	_face.visible = _away
	_away_words.visible = _away
	if _away:
		_face.texture = Heads.of(data.seat, true)


## The card's size for text of `px`.
func size_at(px: int) -> Vector2:
	var row := px * (1.0 + GAP) + _wide(_number, _points.text, px)
	if _ready_mark:
		row += px * (1.0 + GAP)
	if _away:
		row = _head_side(px) + px * GAP + _wide(_title, _away_words.text, px)
	var wide := maxf(_wide(_title, _name.text, px), row)
	return Vector2(ceilf(wide + px * (EDGE_LEFT + PAD_SIDE * 2.0)),
		_line(_title, px) + _line(_number, px) + ceilf(px * PAD_HIGH) * 2.0)


func arrange(px: int) -> void:
	size = size_at(px)
	add_theme_stylebox_override("panel", _box(px))
	for label: Label in [_name, _points, _away_words]:
		Chip.fit_at(label, px)
	var left := roundf(px * (EDGE_LEFT + PAD_SIDE))
	var top := ceilf(px * PAD_HIGH)
	_name.position = Vector2(left, top)
	var second := top + _line(_title, px)
	var middle := second + _line(_number, px) * 0.5
	_star.size = Vector2(px, px)
	_star.position = Vector2(left, roundf(middle - px * 0.5))
	_points.position = Vector2(left + roundf(px * (1.0 + GAP)), second)
	_tick.size = Vector2(px, px)
	_tick.position = Vector2(_points.position.x + _points.size.x + roundf(px * GAP), _star.position.y)
	_tick.visible = _ready_mark
	_tick.show_mark(RowPlayer.Mark.READY)
	var side := _head_side(px)
	_face.position = Vector2(left, roundf(middle - side * 0.5))
	_face.size = Vector2(side, side)
	_away_words.position = Vector2(_face.position.x + side + roundf(px * GAP), second)
	_star.queue_redraw()


## The gray head is as high as the points' line: larger than the tick, so that it reads as a face.
func _head_side(px: int) -> float:
	return _line(_number, px)


func _box(px: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Style.CARD
	box.border_color = PlayerColors.of(_color)
	box.set_border_width_all(maxi(2, roundi(px * EDGE)))
	box.border_width_left = maxi(3, roundi(px * EDGE_LEFT))
	box.set_corner_radius_all(roundi(px * ROUND))
	box.shadow_color = SHADOW_COLOR
	box.shadow_size = roundi(px * SHADOW)
	box.shadow_offset = Vector2(0, px * SHADOW * 0.5)
	return box


static func _wide(font: Font, text: String, px: int) -> float:
	return ceilf(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


static func _line(font: Font, px: int) -> float:
	return ceilf(font.get_height(px))
