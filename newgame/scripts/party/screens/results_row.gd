## One row of the results: the place, the driver's face, the name and the gain. A computer car has a face and nothing
## else but its place. Only what differs from what it shows is written.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PartyNames := preload("res://scripts/party/party_names.gd")

## Widths as shares of the row's width: the place and the gain ("+999"); the face is a square of the row's height.
const PLACE_WIDE := 0.09
const GAIN_WIDE := 0.19
const GAP := 0.02
## Text as shares of the safe height.
const TEXT := 0.065

var writes := 0

var _place: Label
var _face := TextureRect.new()
var _name: Label
var _gain: Label


func _init(at: int) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_place = _text("Place%d" % at)
	_face.name = "Face%d" % at
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_face)
	_name = _text("Name%d" % at)
	_gain = _text("Gain%d" % at)
	_gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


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
	_write(_gain, gain)


## Places the parts in a row of this size; area_high is the safe height the text is a share of.
func lay_out(row: Vector2, area_high: float) -> void:
	size = row
	var gap := row.x * GAP
	var side := row.y * (1.0 - GAP)
	var name_left := row.x * PLACE_WIDE + side + gap * 2.0
	var name_wide := row.x * (1.0 - GAIN_WIDE) - name_left - gap
	var px := int(area_high * TEXT)
	# The longest name of wide letters has to fit, so that every name is as large as the others.
	var name_px := mini(px, Parts.name_px("W".repeat(PartyNames.MAX_CHARS), name_wide))
	_set_line(_place, 0.0, row.x * PLACE_WIDE, px)
	_face.position = Vector2(row.x * PLACE_WIDE + gap, (row.y - side) / 2.0)
	_face.size = Vector2(side, side)
	_set_line(_name, name_left, name_wide, name_px)
	_set_line(_gain, row.x * (1.0 - GAIN_WIDE), row.x * GAIN_WIDE, px)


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
