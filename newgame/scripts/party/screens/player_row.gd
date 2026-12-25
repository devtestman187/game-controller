## The row of players: up to four places of one size, the players in the order given. In the lobby the places nobody
## has taken follow as empty cards; elsewhere there are only the players, in the middle. The page says who is who and
## where the row stands; only what differs from what is shown is written.
extends Control

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PartyNames := preload("res://scripts/party/party_names.gd")
const RowPlayer := preload("res://scripts/party/screens/row_player.gd")
const PlayerPlace := preload("res://scripts/party/screens/player_place.gd")
const Limits := preload("res://scripts/limits.gd")

const PLACES := Limits.PARTY_PLAYERS
## The gap between places, as a share of the row's width.
const GAP := 0.02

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


## crown_room: the places leave room over the face for a champion's crown, all of them, so that their faces are level.
func _init(crown_room := false) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in PLACES:
		var place := PlayerPlace.new(crown_room)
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
	var floor_px := _name_floor_px(box.x)
	for one in _places:
		one.layout(box, floor_px, area.size.y)
	_stand()


## The smallest a name gets: the usual size, or less where the longest name of wide letters needs it.
func _name_floor_px(wide: float) -> int:
	var longest := "W".repeat(PartyNames.MAX_CHARS)
	return mini(int(_area.size.y * Parts.NAME_TEXT), Parts.name_px(longest, wide))


func _stand() -> void:
	var gap := size.x * GAP
	var wide := _places[0].size.x
	var left := (size.x - wide * _shown - gap * (_shown - 1)) / 2.0
	for i in PLACES:
		_places[i].visible = i < _shown
		_places[i].position = Vector2(left + (wide + gap) * i, 0)
