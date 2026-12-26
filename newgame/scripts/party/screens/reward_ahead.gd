## The page after a game, got ready from the results on: the houses built to the lots as they are after the game, in
## the room of the page that follows, so that both show the same picture.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const EndPage := preload("res://scripts/party/screens/end_page.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## The lots shown, and what the page after this one keeps free above and below and at the sides.
var lots: Array[ViewLot] = []
var above_px := 0.0
var below_px := 0.0
var sides := Vector2.ZERO
## And where the big crown hangs under the words there (board_page.crown_under).
var crown_under := 0.0
## Goes up each time the town is asked for other lots or another room.
var asks := 0

var _town: TownGate
var _shown := ShownParty.new()
var _area := Rect2()


## For each picture of the results and the reward. Once the reward is up and its houses stand, a player who goes or
## comes does not rebuild them: the next page shows that.
func follow(town: TownGate, party: Party, area: Rect2) -> void:
	if town != _town:
		drop()
		_town = town
	if party.phase == Party.Phase.REWARD and area == _area and not lots.is_empty() and _town.is_standing():
		return
	if _shown.changed(party) or area != _area or lots.is_empty():
		_area = area
		_ask(party)


## Forgets what was asked: the next follow() asks anew.
func drop() -> void:
	lots = []


func _ask(party: Party) -> void:
	var screen := _town.get_viewport().get_visible_rect().size
	var over := party.games_played >= party.length
	# After the last game the board's lots have no floors to come; alone they still hold the crown up.
	var next := BoardPage.lots_of(party)
	var room := EndPage.room_of(_area, screen.y) if over else BoardPage.room_of(_area, screen.y)
	var side := TownGate.sides_of(_area, screen.x)
	if not lots.is_empty() and not _town.would_change(next, room.x, room.y, side, true):
		return
	lots = next
	above_px = room.x
	below_px = room.y
	sides = side
	crown_under = BoardPage.crown_under(party, room.x)
	asks += 1
	_town.view.crown_under = crown_under
	_town.build(lots, above_px, below_px, sides, true)
