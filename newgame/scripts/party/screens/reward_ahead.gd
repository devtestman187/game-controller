## The moment after a game, got ready from the results on: the town built to the lots as they are after the game, then
## the moment's own steps, so that the reward page can play it at once. It keeps the moment until it is dropped.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const EndPage := preload("res://scripts/party/screens/end_page.gd")
const ShownParty := preload("res://scripts/party/screens/shown_party.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Moment := preload("res://scripts/town/town_moment.gd")
const Win := preload("res://scripts/town/town_moment_win.gd")
const Step := preload("res://scripts/town/town_step.gd")

## The lots of the moment, and what the page after it keeps free above and below and at the sides: the moment has the
## same room, so that this page takes over the same picture.
var lots: Array[ViewLot] = []
var above_px := 0.0
var below_px := 0.0
var sides := Vector2.ZERO
## Goes up each time the town is asked for other lots or another room.
var asks := 0

var _moment: Moment
var _built := false
var _town: TownGate
var _wins: Array[Win] = []
var _shown := ShownParty.new()
var _area := Rect2()


## Whether the moment is built and can be posed.
func is_ready() -> bool:
	return _built and not _moment.is_over()


func pose(time_s: float) -> void:
	if is_ready():
		_moment.pose(time_s)


## For each picture of the results and the moment. Once the moment plays, a player who goes or comes does not rebuild
## it: the next page shows that.
func follow(town: TownGate, party: Party, area: Rect2) -> void:
	if town != _town:
		drop()
		_town = town
		_town.view.ahead.done.connect(_make)
	if is_ready() and party.phase == Party.Phase.REWARD and area == _area:
		return
	var lost := _moment != null and _moment.is_over()
	if _shown.changed(party) or lost or area != _area or lots.is_empty():
		_area = area
		_ask(party, lost)
	_make()


## Ends the moment, at any time: the town stands as after the game.
func drop() -> void:
	if _moment != null:
		_moment.finish()
	_moment = null
	_built = false
	lots = []
	_wins = []


func _ask(party: Party, lost: bool) -> void:
	var screen := _town.get_viewport().get_visible_rect().size
	var next := TownGate.lots_of(party)
	var room := EndPage.room_of(_area, screen.y) if party.games_played >= party.length \
		else BoardPage.room_of(_area, screen.y, party.games_played == party.length - 1)
	var side := TownGate.sides_of(_area, screen.x)
	if not lost and not lots.is_empty() and not _town.would_change(next, room.x, room.y, side):
		return
	# Before any new lots.
	drop()
	lots = next
	above_px = room.x
	below_px = room.y
	sides = side
	_wins = _wins_of(party)
	asks += 1
	_town.build(lots, above_px, below_px, sides)


# The moment's steps go into the town's queue once the town stands; the last of them says it can be played.
func _make() -> void:
	if _moment != null or _wins.is_empty() or not _town.view.is_inside_tree() or not _town.is_standing():
		return
	_moment = Moment.new(_town.view, lots, _wins, above_px, below_px)
	var steps := _moment.steps()
	steps.append(Step.new("moment ready", _now_built.bind(_moment)))
	_town.view.ahead.build(steps)


# drop() leaves the queue as it is, so this step can run for a moment that was let go.
func _now_built(moment: Moment) -> void:
	if moment == _moment:
		_built = true


static func _wins_of(party: Party) -> Array[Win]:
	var out: Array[Win] = []
	for number in party.rewarded:
		var player: Player = party.player(number)
		if player != null:
			out.append(Win.new(player.seat - 1, player.points - party.gains.get(number, 0)))
	return out
