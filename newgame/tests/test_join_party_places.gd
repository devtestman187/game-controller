## A phone that joins while the Host page shows the places card.
extends "res://tests/join_page_case.gd"

const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")


func _race_messages(client: Client) -> Array[Message]:
	var out: Array[Message] = []
	for text in client.messages:
		var message := Codec.decode(text.to_utf8_buffer()).message
		if message != null and message.type == Message.RACE:
			out.append(message)
	return out


# One phone, so three computer cars fill the four places.
func _to_the_places_card() -> void:
	await open_host()
	host.rally.race_file = FakeRaceFile.new()
	player()
	tick(TICK_MS)
	await settle()
	host.rally.button.pressed.emit()
	# The places after one lap do as well as those after five.
	host.rally.race.session.sim.settings.laps = 1
	for i in 20000:
		if host.rally.race.session.race_over():
			break
		host.rally.race.session.run_for(0.25)
	tick(PICTURE_MS)
	await settle()


func test_a_phone_that_joins_on_the_places_card_waits_and_races_after_again() -> void:
	await _to_the_places_card()
	var first: RefCounted = host.rally.race.session
	var places := host.rally.race.session.places()
	var again := host.rally.hud.card.find_child("Again", true, false) as Button
	var late := player()
	for i in 10:
		tick(PICTURE_MS)
	await settle()
	check(host.rally.hud.card.is_visible_in_tree(), "the places stay")
	check(host.rally.race.session == first, "the same race")
	eq(host.rally.race.session.places(), places, "the same places")
	eq(page.get_viewport().gui_get_focus_owner(), again as Control, "Again stays chosen")
	var heard := _race_messages(late)
	eq([heard.back().phase, heard.back().of], ["wait", 4] if not heard.is_empty() else [], "told to wait")
	again.pressed.emit()
	tick(PICTURE_MS)
	await settle()
	eq(host.rally.race.session.players.map(func(p: RacePlayer) -> String: return p.id), ["s1", "s2"], "both race")
	check(until(func() -> bool: return _race_messages(late).back().phase == Message.PHASE_COUNT), "the late one too")
