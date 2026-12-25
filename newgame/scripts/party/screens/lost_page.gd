## What a phone in a party shows while its line to the big screen is lost: that it is looking, the player's own face so
## they know their seat is kept, and a small Back. It holds no rules; who shows it decides when.
extends Control

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const FINDING_WORDS := "Finding the screen…"
const SAFE_WORDS := "Your place is safe."
## Tops and heights as shares of the safe height, then the text's. Back stands in the corner above the first line.
const FINDING_TOP := 0.18
const FACE_TOP := 0.32
const FACE_HIGH := 0.4
const SAFE_TOP := 0.76
const TEXT_HIGH := 0.08

var back := Parts.button("LostBack", "Back")

var _finding := Parts.line("LostFinding", FINDING_WORDS)
var _face := TextureRect.new()
var _safe := Parts.line("LostSafe", SAFE_WORDS)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.name = "LostFace"
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for node: Control in [_finding, _face, _safe, back]:
		add_child(node)


## The seat this phone had, 1 to 4, taken while it was still seated; `look` is the player's, where the phone knows
## it, else the seat's is shown.
func show_seat(seat: int, look: PlayerLook = null) -> void:
	var head := Heads.of(seat) if look == null else Heads.for_look(look)
	if _face.texture != head:
		_face.texture = head


## `area` is the safe area in this control's own coordinates.
func lay_out(area: Rect2) -> void:
	var px := int(area.size.y * TEXT_HIGH)
	Parts.place_line(_finding, area, FINDING_TOP, px)
	var side := area.size.y * FACE_HIGH
	_face.position = Vector2(area.get_center().x - side / 2.0, area.position.y + area.size.y * FACE_TOP)
	_face.size = Vector2(side, side)
	Parts.place_line(_safe, area, SAFE_TOP, px)
	Parts.place(back, Parts.left_corner_rect(area), Parts.CORNER_TEXT, area)
