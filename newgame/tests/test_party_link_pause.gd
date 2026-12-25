## Pause over the real link, in each phase of a party: no time passes, every phone hears who paused, and go on picks up
## where it stopped.
extends "res://tests/party_link_case.gd"

## Longer than the card (3 s) and than the race's countdown (3 s).
const HELD_PICTURES := 40


## Where every car is, by car id.
func _cars() -> Dictionary:
	var where := {}
	for car_id: String in hosting.race.session.sim.cars:
		var car: Variant = hosting.race.session.sim.cars[car_id]
		where[car_id] = [car.x, car.y]
	return where


## The second phone, which does not lead, pauses; time goes by; and it stays as it was, for everyone.
func _held_in(phase: Party.Phase, wire_phase: String) -> void:
	tap(phones[1], "pause")
	eq([hosting.party.paused, hosting.party.paused_by, hosting.party.phase], [true, 2, phase], wire_phase)
	var cars := {} if hosting.race.session == null else _cars()
	var turn := hosting.party.turn
	tap(phones[0], "next")
	settle(HELD_PICTURES)
	eq([hosting.party.phase, hosting.party.turn], [phase, turn], wire_phase + ": held")
	if hosting.race.session != null:
		eq(_cars(), cars, wire_phase + ": no car moved")
	for phone in phones:
		var news := phone.party()
		eq([news.paused, news.phase, news.who], [true, wire_phase, Names.to_wire("Ben")], wire_phase + ": told")
	tap(phones[1], "go_on")
	eq([hosting.party.paused, hosting.party.phase], [false, phase], wire_phase + ": goes on")
	eq(phones[0].party().paused, false, wire_phase + ": told it goes on")


func test_pause_holds_every_phase_of_a_party_and_does_nothing_outside_one() -> void:
	open_party_of(["Ada", "Ben"])
	tap(phones[1], "pause")
	eq(hosting.party.paused, false, "lobby")
	start_by_phones()
	_held_in(Party.Phase.CARD, "card")
	check(pictures_to(Party.Phase.GAME), "game")
	settle(HELD_PICTURES)
	_held_in(Party.Phase.GAME, "game")
	# Going on in a running game is a 3-2-1 first (3 s), which these pictures outlast.
	check(hosting.resume_left_ms > 0, "a count first")
	var stood := _cars()
	settle(HELD_PICTURES)
	check(_cars() != stood, "the cars drive again")
	check(pictures_to(Party.Phase.RESULTS), "results")
	settle()
	_held_in(Party.Phase.RESULTS, "results")
	tap(phones[0], "next")
	_held_in(Party.Phase.REWARD, "reward")
	watch_moment()
	_held_in(Party.Phase.BOARD, "board")
	tap(phones[0], "end")
	tap(phones[1], "pause")
	eq([hosting.party.phase, hosting.party.paused], [Party.Phase.END, false], "end")
