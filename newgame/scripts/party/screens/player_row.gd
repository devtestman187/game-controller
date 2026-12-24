## The row of players: up to four places of one size, the players in the order given. In the lobby the places nobody
## has taken follow as empty cards; elsewhere there are only the players, in the middle. The page says who is who and
## where the row stands; only what differs from what is shown is written.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PartyNames := preload("res://scripts/party/party_names.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const PlayerPlace := preload("res://scripts/party/screens/player_place.gd")

const PLACES := 4
## The gap between places, as a share of the row's width.
const GAP := 0.02
## The share of a place's width a name may take, so that its letters stay clear of the edge.
const NAME_WIDE := 0.9
## The font size names are measured at; the width grows with the size.
const MEASURE_PX := 100

## Changes made to what is on screen.
var writes: int:
	get:
		var sum := _moves
		for place in _places:
			sum += place.writes
		return sum

var _places: Array[PlayerPlace] = []
var _moves := 0
var _shown := 0
var _area := Rect2()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var faces: Dictionary[Color, Texture2D] = {}
	for i in PLACES:
		var place := PlayerPlace.new(faces)
		place.name = "Place%d" % i
		place.visible = false
		add_child(place)
		_places.append(place)


## players: at most four.
func show_players(players: Array[RowPlayer], free_places: bool) -> void:
	assert(players.size() <= PLACES, "the party has four places")
	for i in PLACES:
		_places[i].show_player(players[i] if i < players.size() else null)
	var shown := PLACES if free_places else players.size()
	if shown != _shown:
		_shown = shown
		_moves += 1
		_stand()


## rect: where the row stands; area: the safe area, which the text sizes are shares of.
func lay_out(rect: Rect2, area: Rect2) -> void:
	if area == _area and rect == Rect2(position, size):
		return
	_area = area
	position = rect.position
	size = rect.size
	var box := Vector2((size.x - size.x * GAP * (PLACES - 1)) / PLACES, size.y)
	var name_px := _name_px(box.x)
	for one in _places:
		one.layout(box, name_px, area.size.y)
	_stand()


## One size for every name: the usual one, or less where the longest name of wide letters needs it.
func _name_px(wide: float) -> int:
	var longest := "W".repeat(PartyNames.MAX_CHARS)
	var need := Style.title_font().get_string_size(longest, HORIZONTAL_ALIGNMENT_LEFT, -1, MEASURE_PX).x
	return mini(int(_area.size.y * Parts.NAME_TEXT), int(wide * NAME_WIDE * MEASURE_PX / need))


func _stand() -> void:
	var gap := size.x * GAP
	var wide := _places[0].size.x
	var left := (size.x - wide * _shown - gap * (_shown - 1)) / 2.0
	for i in PLACES:
		_places[i].visible = i < _shown
		_places[i].position = Vector2(left + (wide + gap) * i, 0)
