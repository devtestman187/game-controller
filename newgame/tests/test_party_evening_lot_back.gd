## A phone's lot that is told its floors, then a lot without them, then the floors again before the house has rebuilt
## (as when the phone finds a restarted big screen: the party's news comes before the lot): the floors must stand.
extends "res://tests/case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SIZE := Vector2i(844, 390)
## Far more frames than a house has pieces.
const FRAMES := 300


func _lot(floors: Array[String]) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = 1
	lot.name = "Leo"
	lot.look = PlayerLook.of_seat(1)
	for written in floors:
		lot.entries.append(Entry.of_text(written))
	return lot


func _build(page: PhoneLot) -> void:
	for i in FRAMES:
		if page.is_standing():
			return
		await tree.process_frame


## Where the toy stands on the roof: two floors of 3 stars are 1.19 + 0.656 + 10 parts of 0.656.
func _toy_high(page: PhoneLot) -> float:
	var toy := page.view.get_node_or_null("Built/Lot0/Toy") as Node3D
	return -1.0 if toy == null else toy.position.y


func test_floors_taken_away_and_given_back_at_once_stand() -> void:
	var page := PhoneLot.new()
	page.size = Vector2(SIZE)
	await mount(page, SIZE)
	page.set_shown(true)
	page.show_lot(_lot(["-3", "-3"]))
	await _build(page)
	check(absf(_toy_high(page) - 8.406) < 0.01, "two floors stand: %s" % _toy_high(page))
	page.show_lot(_lot([]))
	page.show_lot(_lot(["-3", "-3"]))
	for i in FRAMES:
		await tree.process_frame
	check(absf(_toy_high(page) - 8.406) < 0.01, "two floors stand again: %s" % _toy_high(page))
