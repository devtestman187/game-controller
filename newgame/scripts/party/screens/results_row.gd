## One row of the results: the place, the driver's face, the name and the gain beside its gold star, the largest thing
## in the row after the head. A computer car has a face and nothing else but its place. Only what differs from what it
## shows is written.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PartyNames := preload("res://scripts/party/party_names.gd")
const StarNumber := preload("res://scripts/party/screens/star_number.gd")

## Widths as shares of the row's width: the place ("4th") and the gain with its star; the face is a square of the row's
## height.
const PLACE_WIDE := 0.11
const GAIN_WIDE := 0.21
## In a row with no place, which is half as wide.
const SIDE_GAIN_WIDE := 0.26
const GAP := 0.02
## Text as shares of the safe height: the place and name, and the gain, which the row's height may hold smaller.
const TEXT := 0.065
const GAIN_TEXT := 0.1
## The share of the row's height the gain's plate takes, so that two rows' plates stand apart.
const PLATE_HIGH := 0.93

var writes := 0

var _place: Label
var _face := TextureRect.new()
var _name: Label
var _gain: StarNumber
## Whether the row has a column for the place; a side's row has none.
var _placed := true


func _init(at: String, placed := true) -> void:
	_placed = placed
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_place = _text("Place" + at)
	_face.name = "Face" + at
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_name = _text("Name" + at)
	_gain = StarNumber.new("Gain" + at)
	add_child(_gain)


## place and gain are "" for none; called is "" for a computer car.
func show_row(place: String, face: Texture2D, called: String, gain: String) -> void:
	if not visible:
		visible = true
		writes += 1
	if _face.texture != face:
		_face.texture = face
		writes += 1
	_write(_place, place)
	_write(_name, called)
	if _gain.say(gain):
		writes += 1


func settle() -> void:
	_gain.settle()


## Places the parts in a row of this size; area_high is the safe height the text is a share of.
func lay_out(row: Vector2, area_high: float) -> void:
	size = row
	var gap := row.x * GAP
	var side := row.y * (1.0 - GAP)
	var place_wide := row.x * PLACE_WIDE if _placed else 0.0
	var gain_wide := row.x * (GAIN_WIDE if _placed else SIDE_GAIN_WIDE)
	var name_left := place_wide + side + gap * 2.0
	var name_wide := row.x - gain_wide - name_left - gap
	var px := int(area_high * TEXT)
	# The longest name of wide letters has to fit, so that every name is as large as the others.
	var name_px := mini(px, Parts.name_px("W".repeat(PartyNames.MAX_CHARS), name_wide))
	_set_line(_place, 0.0, place_wide, px)
	_face.position = Vector2(place_wide + gap, (row.y - side) / 2.0)
	_face.size = Vector2(side, side)
	_set_line(_name, name_left, name_wide, name_px)
	var line_share := Style.number_font().get_height(Parts.MEASURE_PX) / Parts.MEASURE_PX
	var gain_px := mini(int(area_high * GAIN_TEXT), int(row.y * PLATE_HIGH / line_share))
	_gain.set_text_size(gain_px, gain_wide)
	_gain.place_at(Vector2(row.x, row.y / 2.0), Vector2(1.0, 0.5))


func _set_line(line: Label, left: float, wide: float, px: int) -> void:
	line.add_theme_font_size_override("font_size", px)
	var high := ceilf(line.get_theme_font("font").get_height(px))
	line.position = Vector2(left, floorf((size.y - high) / 2.0))
	line.size = Vector2(wide, high)


func _text(node_name: String) -> Label:
	var line := Style.label("", Style.title_font(), 16)
	line.name = node_name
	add_child(line)
	return line


func _write(line: Label, words: String) -> void:
	if line.text == words:
		return
	line.text = words
	line.visible = words != ""
	writes += 1
