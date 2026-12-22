## After a party race: the drivers' heads from first to last, and Again or Back. A head stands for its car; the card
## has no names, since the race for one has none for every seat's color.
extends "res://scripts/race/race_card.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const Words := preload("res://scripts/race/race_words.gd")

## A head's side as a share of the row's text size.
const HEAD_PER_TEXT := 1.6

signal again_pressed
signal back_pressed

var rows: Array[Label] = []
var faces: Array[TextureRect] = []
## Again and Back, for the phones' presence to grey Again out.
var again: Button
var back: Button

# A place and its head side by side, one holder for each place.
var _holders: Array[Control] = []
var _shown := 0
# Back took the focus because Again was greyed out; Again gets it back when a phone comes.
var _parked := false


func _init() -> void:
	super()
	title.text = "Finish"
	for i in RaceSession.MAX_PLAYERS:
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := Style.label("", Style.number_font(), 16)
		row.name = "Row%d" % (i + 1)
		var face := TextureRect.new()
		face.name = "Face%d" % (i + 1)
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(row)
		holder.add_child(face)
		_panel.add_child(holder)
		_holders.append(holder)
		rows.append(row)
		faces.append(face)
	_add_button("Again", again_pressed)
	_add_button("Back", back_pressed)
	again = buttons[0]
	back = buttons[1]


## Greys Again out while no phone is in, since a race needs one; then Back has the focus. When a phone comes back and
## the focus is still on Back, Again takes it again.
func offer_again(on: bool) -> void:
	again.disabled = not on
	if not is_visible_in_tree():
		return
	if not on:
		back.grab_focus()
		_parked = true
	elif _parked:
		_parked = false
		if back.has_focus():
			again.grab_focus()


## pictures: the cars' heads from first to last.
func show_places(pictures: Array[Texture2D]) -> void:
	_shown = pictures.size()
	for i in _holders.size():
		_holders[i].visible = i < _shown
		if i < _shown:
			rows[i].text = Words.ordinal(i + 1)
			faces[i].texture = pictures[i]
	if _safe.has_area():
		lay_out(_safe)


func _fit_lines(text_px: int) -> Array[Control]:
	var head := roundf(text_px * HEAD_PER_TEXT)
	var widest := 0.0
	for i in _shown:
		rows[i].add_theme_font_size_override("font_size", text_px)
		Style.fit(rows[i])
		widest = maxf(widest, rows[i].size.x)
	var out: Array[Control] = []
	for i in _shown:
		var tall := maxf(head, rows[i].size.y)
		rows[i].position = Vector2(0, (tall - rows[i].size.y) / 2.0)
		faces[i].size = Vector2(head, head)
		# All in one column, however wide the word is.
		faces[i].position = Vector2(widest + text_px, (tall - head) / 2.0)
		_holders[i].size = Vector2(widest + text_px + head, tall)
		out.append(_holders[i])
	return out
