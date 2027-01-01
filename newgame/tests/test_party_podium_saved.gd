## The app goes to the background while the Rally's ending runs: the race is counted and saved at once, and it counts
## once however the party goes on.
extends "res://tests/party_host_case.gd"


# A party of two whose race has just crossed the line, a second into the ending.
func _to_ending(podium_ms: int) -> bool:
	open_room(2)
	hosting.podium_ms = podium_ms
	to_game()
	for i in MOST_PICTURES:
		if hosting.race.session == null or hosting.race.session.race_over():
			break
		picture()
	for i in 10:
		picture()
	return hosting.party.phase == Party.Phase.GAME or podium_ms == 0


func _points() -> Array[int]:
	var out: Array[int] = []
	for player in hosting.party.players:
		out.append(player.points)
	return out


func _plain_points() -> Array[int]:
	_to_ending(0)
	check(pictures_to(Party.Phase.RESULTS), "results without an ending")
	var out := _points()
	drop_host()
	return out


func _background_in_the_ending(pause_first: bool) -> void:
	var want := _plain_points()
	check(_to_ending(6000), "the ending runs")
	if pause_first:
		check(screen(Asks.What.PAUSE), "paused")
	background()
	eq([hosting.party.phase, hosting.party.games_played], [Party.Phase.RESULTS, 1], "counted at once")
	eq(_points(), want, "the points")
	check(hosting.party.paused, "waits for somebody to look")
	# Coming back: the results are there.
	check(screen(Asks.What.GO_ON), "go on")
	picture()
	eq([hosting.party.phase, _points()], [Party.Phase.RESULTS, want], "the results on coming back")
	# Or the system closes the app meanwhile.
	drop_host()
	mount_host()
	check(hosting.go_on_saved(), "gone on")
	eq([hosting.party.games_played, _points()], [1, want], "the race exactly once")


func test_a_background_in_the_ending_counts_and_saves_the_race() -> void:
	_background_in_the_ending(false)


func test_a_background_in_a_paused_ending_counts_and_saves_the_race() -> void:
	_background_in_the_ending(true)
