## The phone knows whether it paused the party by the pauser's seat, as the phone and the host can hold different names,
## and clearing the name during a game changes nothing on the host.
extends "res://tests/party_phone_case.gd"


func _shown() -> Array[String]:
	var out: Array[String] = []
	for node_name: String in ["Title", "Keep", "Skip", "End"]:
		if _seen(node_name) != null:
			out.append(_words(node_name))
	return out


func _press_pause() -> void:
	var button := _seen("PausePhone") as Button
	check(button != null, "PausePhone")
	if button != null:
		button.pressed.emit()
		await _heard()


## Somebody typed "Player 1" beside a nameless seat 1, who leads; both ask for a pause at once and the other's counts.
func test_a_typed_number_name_is_not_taken_for_the_nameless_pauser() -> void:
	my_name = "Player 1"
	other_name = ""
	await _to_game(SCREENS[0], 5, false)
	eq(hosting.party.player(1).name, "Player 1", "the nameless one")
	# Not heard yet, so this phone's own ask is made in the same turn.
	check(other.ask("pause", other.party().turn), "the other asks")
	await _press_pause()
	eq(hosting.party.paused_by, 1, "the other paused")
	eq(_shown(), ["Player 1 paused"] as Array[String], "not this phone's pause")


## A nameless phone that came back on another seat: the host still calls it by its old number.
func test_a_nameless_phone_with_an_old_number_name_knows_its_own_pause() -> void:
	my_name = ""
	await _to_game(SCREENS[0], 5, false)
	hosting.party.player(2).name = "Player 5"
	await _press_pause()
	eq(_shown(), ["Player 5 paused", "Keep playing"] as Array[String], "its own pause")


func test_a_name_cleared_during_the_game_changes_nothing_and_the_pause_is_still_its_own() -> void:
	await _to_game(SCREENS[0], 5, false)
	check(_phone().player.client.set_player_name(""), "cleared")
	await _heard()
	eq(hosting.party.player(2).name, "Mia", "the host keeps the name")
	eq(_phone().player.client.state(), JoinClient.State.PLAYING, "still seated")
	await _press_pause()
	eq(_shown(), ["Mia paused", "Keep playing"] as Array[String], "its own pause")
