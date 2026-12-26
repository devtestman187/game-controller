## One of the speed trial's parts that show the party's own town: the town built by its own steps, and then the moment
## after a game, the golden floors before the last one or the end of a party, posed as the big screen's pages pose
## them. Only the players and their games are made up.
extends Node3D

const Parts := preload("res://scripts/house_trial/trial_parts.gd")
const Street := preload("res://scripts/house_trial/trial_street.gd")
const HouseTown := preload("res://scripts/house/house_town.gd")
const HouseMomentShow := preload("res://scripts/house/house_moment_show.gd")
const HouseEndShow := preload("res://scripts/house/house_end_show.gd")
const HouseLast := preload("res://scripts/house/house_last.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const BoardPage := preload("res://scripts/party/screens/board_page.gd")
const EndPage := preload("res://scripts/party/screens/end_page.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The town stands as asked for.
signal stood

## The winner's place in the street.
const WINNER := 1
## Games behind a party of 7 when the moment or the golden floors are shown, and when it has ended.
const GAMES_BEFORE := 6
const GAMES_WHOLE := 7

var view := HouseTown.new()
var lots: Array[ViewLot] = []
var stands := false

var _part: String
var _area := Rect2()
## What the page after the town keeps free above (x) and below (y).
var _room := Vector2.ZERO
var _moment: HouseMomentShow
var _end: HouseEndShow


func _init(part: String) -> void:
	_part = part
	var players := 8 if part == Parts.END_8 else 4
	var ended := part == Parts.END_4 or part == Parts.END_8
	for i in players:
		lots.append(_lot(i, GAMES_WHOLE if ended else GAMES_BEFORE, ended))
		if part == Parts.LAST:
			lots[i].pale = HouseLast.FLOORS
			lots[i].pale_golden = true
	add_child(view)
	view.ahead.done.connect(_stand)


## Starts the town's steps, one a picture. `area` is the screen's safe area.
func build(area: Rect2) -> void:
	_area = area
	var screen := get_viewport().get_visible_rect().size
	var ended := _part == Parts.END_4 or _part == Parts.END_8
	_room = EndPage.room_of(area, screen.y) if ended else BoardPage.room_of(area, screen.y)
	view.signs.sides = TownGate.sides_of(area, screen.x)
	view.prepare(lots, _room.x, _room.y)


func is_building() -> bool:
	return view.ahead.is_processing()


## The town at `time_s` of what the part shows; `settled` once the pictures count. The end's clock starts only then, as
## it does when the town is first seen, so that what it makes on the way is in the numbers.
func pose(time_s: float, settled: bool) -> void:
	if _moment != null:
		_moment.pose(time_s)
	elif _end != null and settled:
		_end.play(time_s)
	elif _part == Parts.LAST:
		view.show_pale(HouseLast.grown(time_s), 1.0)
		view.lift_toys(HouseLast.lift(time_s))
		view.shine_pale(HouseLast.shine(time_s))


## Ends what is shown; what a show holds is let go.
func close() -> void:
	if _moment != null:
		_moment.finish()
		_moment = null
	if _end != null:
		_end.leave()
		_end = null


func _stand() -> void:
	stands = true
	if _part == Parts.MOMENT:
		_moment = HouseMomentShow.new(view, lots, _room.y)
	elif _part == Parts.END_4 or _part == Parts.END_8:
		_end = HouseEndShow.new()
		view.add_child(_end)
		_end.setup(view, lots, [WINNER] as Array[int])
	stood.emit()


## A player after `games` games: the winner of the last one has 3 stars there, the others 1 or 2. A whole party's last
## game counts twice.
static func _lot(i: int, games: int, ended: bool) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = i + 1
	lot.name = "Player %d" % (i + 1)
	lot.look = PlayerLook.of_color(i)
	for game in games:
		var last := game == games - 1
		var stars := 1 + (i + game) % 3
		if last:
			stars = 3 if i == WINNER else 1 + (i + 1) % 2
		var entry := Entry.of(Street.PRIZES[(i * games + game) % Street.PRIZES.size()], stars, last and ended)
		lot.entries.append(entry)
		lot.points += entry.stars * (2 if entry.double else 1)
	lot.cheers = i == WINNER
	lot.leads = i == WINNER
	lot.champion = ended and i == WINNER
	return lot
