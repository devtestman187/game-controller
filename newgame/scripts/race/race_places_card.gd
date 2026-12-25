## After the race: the four cars from first to last, and Again or Back.
extends "res://scripts/race/race_card.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceCars := preload("res://scripts/race/race_cars.gd")
const Words := preload("res://scripts/race/race_words.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

signal again_pressed
signal back_pressed

var rows: Array[Label] = []
var swatches: Array[ColorRect] = []

# A swatch and its text side by side, one holder for each place.
var _holders: Array[Control] = []


func _init() -> void:
	super()
	title.text = "Finish"
	for i in RaceSession.GRID.size():
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var swatch := ColorRect.new()
		swatch.name = "Swatch%d" % (i + 1)
		var row := Style.label("", Style.number_font(), 16)
		row.name = "Row%d" % (i + 1)
		holder.add_child(swatch)
		holder.add_child(row)
		_panel.add_child(holder)
		_holders.append(holder)
		swatches.append(swatch)
		rows.append(row)
	_add_button("Again", again_pressed)
	_add_button("Back", back_pressed)


## order: car ids from first to last, as RaceSession.places() gives them.
func show_places(order: Array[String]) -> void:
	for i in order.size():
		rows[i].text = "%s  %s" % [Words.ordinal(i + 1), Words.NAMES[order[i]]]
		swatches[i].color = PlayerLook.of_color(RaceCars.COLOR_OF_CAR[order[i]]).ink()
	if _safe.has_area():
		lay_out(_safe)


func _fit_lines(text_px: int) -> Array[Control]:
	var widest := 0.0
	for row in rows:
		row.add_theme_font_size_override("font_size", text_px)
		Style.fit(row)
		widest = maxf(widest, row.size.x)
	var out: Array[Control] = []
	for i in rows.size():
		var tall := rows[i].size.y
		swatches[i].size = Vector2.ONE * text_px
		swatches[i].position = Vector2(0, (tall - text_px) / 2.0)
		rows[i].position = Vector2(text_px * 2.0, 0)
		# All one width, so that the swatches stand in a column.
		_holders[i].size = Vector2(text_px * 2.0 + widest, tall)
		out.append(_holders[i])
	return out
