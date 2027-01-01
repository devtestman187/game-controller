## One tab of the picking page's folder: a small picture of the current choice and the tab's word, on a paper tab with
## round, smooth corners. The open tab is taller, and its paper runs on into the sheet under it.
extends Button

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Paper := preload("res://scripts/party/screens/look_tab_paper.gd")

## The word's size as a share of the safe height: what "Color" had on the page before the tabs, a 6-year-old's floor.
const WORD_TEXT := 0.07
## Shares of the tab's height and width that stay free around the picture and the word.
const INSET_HIGH := 0.04
const INSET_WIDE := 0.05
## The picture beside the word is this much higher than the word's line, and at most this share of the tab's height.
const ICON_OVER_WORD := 1.15
const ICON_MOST := 0.72

var _paper := Paper.new()
var _icon := Parts.head_rect("Icon", true)
var _disc := Panel.new()
var _word := Parts.line("Word", "")
## The paper is the tab's frame.
var _no_frame := StyleBoxEmpty.new()
## Where and how it stands, and the color of the disc that shows.
var _rect := Rect2()
var _area := Rect2()
var _open := false
var _stacked := false
var _disc_color := Color.BLACK


func _init(words := "", color := Style.CARD) -> void:
	_paper.fill = color
	_paper.show_behind_parent = true
	_paper.name = "TabPaper"
	_disc.name = "Disc"
	_disc.visible = false
	_word.text = words
	for node: Control in [_paper, _icon, _disc, _word]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(node)


## The width a tab of this safe height needs to hold its picture beside the word.
func wide_beside(high: float, tab_high: float) -> float:
	return (word_wide(high) + _beside_side(high, tab_high) + tab_high * INSET_HIGH) / (1.0 - 2.0 * INSET_WIDE)


## Puts the tab on its rectangle, whose foot is the sheet's top edge. `stacked` puts the picture over the word, for
## tabs too narrow to hold them side by side.
func place(rect: Rect2, area: Rect2, open: bool, stacked: bool) -> void:
	if rect == _rect and area == _area and open == _open and stacked == _stacked:
		return
	_rect = rect
	_area = area
	_open = open
	_stacked = stacked
	# The disc's round box has this place's size: it is due again.
	_disc.visible = false
	var high := area.size.y
	Parts.place(self, rect, WORD_TEXT, area)
	for state: String in ["normal", "hover", "pressed"]:
		add_theme_stylebox_override(state, _no_frame)
	_paper.size = rect.size
	_paper.shape(Parts.edge_px(high), Parts.radius_px(high), open)
	_word.add_theme_font_size_override("font_size", int(high * WORD_TEXT))
	var line := Vector2(word_wide(high),ceilf(_word.get_theme_font("font").get_height(int(high * WORD_TEXT))))
	var inset := rect.size.y * INSET_HIGH
	if stacked:
		_word.size = Vector2(rect.size.x, line.y)
		_word.position = Vector2(0.0, rect.size.y - line.y - inset / 2.0)
		# A pixel short, so that the two never share an edge.
		var side := floorf(_word.position.y - inset) - 1.0
		_put_icon(Rect2((rect.size.x - side) / 2.0, inset, side, side))
		return
	var side := _beside_side(high, rect.size.y)
	var left := (rect.size.x - side - inset - line.x) / 2.0
	_put_icon(Rect2(left, (rect.size.y - side) / 2.0, side, side))
	_word.size = line
	_word.position = Vector2(left + side + inset, (rect.size.y - line.y) / 2.0)


## How wide the picture is, to paint it large enough.
func icon_side() -> float:
	return _icon.size.x


func show_head(texture: Texture2D) -> void:
	_icon.texture = texture


## The color tab's picture is the color itself.
func show_disc(color: Color, high: float) -> void:
	if _disc.visible and color == _disc_color:
		return
	_disc_color = color
	_disc.add_theme_stylebox_override("panel", Parts.disc(color, int(_disc.size.x), high))
	_disc.visible = true
	_icon.visible = false


func _put_icon(rect: Rect2) -> void:
	_icon.position = rect.position
	_icon.size = rect.size
	# The disc is a little smaller than a head's picture, which has room around the head.
	_disc.position = rect.position + rect.size * 0.1
	_disc.size = rect.size * 0.8


## How wide the word is at this safe height.
func word_wide(high: float) -> float:
	var px := int(high * WORD_TEXT)
	return ceilf(_word.get_theme_font("font").get_string_size(_word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)


func _beside_side(high: float, tab_high: float) -> float:
	var line := _word.get_theme_font("font").get_height(int(high * WORD_TEXT))
	return floorf(minf(line * ICON_OVER_WORD, tab_high * ICON_MOST))
