## A third phone comes while a party of two is in its first game: it waits, the party's pages take no notice of it, and
## it is in the next lobby with an empty lot.
extends "res://tests/party_evening_trouble_case.gd"

const PARTY_ON := "A party is on. Join the next one!"


func test_a_late_comer_waits_for_the_next_party() -> void:
	await open_big()
	for wanted: String in ["Leo", "Mia"]:
		await add_phone(wanted)
	await setup_page("late")
	await card_page("late game 1", 1)
	if not await to_phase(Party.Phase.GAME):
		return
	var late := await add_late("Sam")
	for game in range(1, 4):
		var at := "late game %d" % game
		if game > 1:
			await card_page(at, game)
		await race_page(at)
		says(late, PARTY_ON, at + " race, late phone")
		await results_page(at)
		says(late, PARTY_ON, at + " results, late phone")
		await moment_page(at)
		if game < 3:
			says(late, PARTY_ON, at + " board, late phone")
			await board_page(at)
	await end_page("late")
	says(late, PARTY_ON, "end, late phone")
	eq(party().players.size(), 2, "the party stayed two")
	await press(big, "NewParty")
	for i in MOST_PICTURES:
		if party().players.size() == 3:
			break
		tick(FRAME_MS)
		OS.delay_msec(2)
	eq(party().players.size(), 3, "the late comer is in the lobby")
	if party().players.size() != 3:
		return
	waiting.erase(late)
	phones.append(late)
	await heard()
	# The picking page stands before the lobby.
	await press(late, "Done")
	await lobby_page("late new party")
	eq(player_of(late).rewards.size(), 0, "an empty lot")
