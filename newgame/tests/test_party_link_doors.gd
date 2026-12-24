## Who gets into a party over the real link: a new phone during one, a fifth, and a phone whose lobby seat lapsed.
extends "res://tests/party_link_case.gd"

## Longer than the 30 s a lobby keeps a gone player.
const LAPSE_PICTURES := 320
## Longer than the 3 s between two asks while a party is on.
const ASK_PICTURES := 35


func _numbers() -> Array[int]:
	var numbers: Array[int] = []
	for player in hosting.party.players:
		numbers.append(player.number)
	return numbers


## Joins, leaves, and stays away until the lobby has forgotten them.
func _lapsed() -> JoinClient:
	open_party_of(["Ada"])
	var gone := join_phone("Gil")
	settle()
	eq(_numbers(), [1, 2] as Array[int], "both in")
	gone.close()
	settle(LAPSE_PICTURES)
	eq(_numbers(), [1] as Array[int], "lapsed")
	return gone


func test_a_new_phone_during_a_party_gets_in_at_the_next_lobby() -> void:
	open_party_of(["Ada", "Ben"])
	start_by_phones()
	var late := join_phone("Cleo")
	eq([late.state(), late.problem()], [JoinClient.State.WAITING, "party_on"], "waits")
	settle(ASK_PICTURES)
	eq(late.state(), JoinClient.State.WAITING, "still waits after asking again")
	eq(_numbers(), [1, 2] as Array[int], "not in")
	tap(phones[0], "end")
	tap(phones[0], "fresh")
	settle(ASK_PICTURES)
	eq([late.state(), late.seat()], [JoinClient.State.PLAYING, 3], "in")
	eq(_numbers(), [1, 2, 3] as Array[int], "a new number")
	eq(late.party().phase, "lobby", "told")


func test_a_fifth_phone_hears_full() -> void:
	open_party_of(["Ada", "Ben", "Cleo", "Dot"])
	var fifth := join_phone("Eve")
	eq([fifth.state(), fifth.problem()], [JoinClient.State.FAILED, "full"], "turned away")
	eq(_numbers(), [1, 2, 3, 4] as Array[int], "four")


func test_a_lapsed_lobby_player_cannot_come_in_during_a_party() -> void:
	var gone := _lapsed()
	start_by_phones()
	rejoin(gone)
	eq([gone.state(), gone.problem()], [JoinClient.State.WAITING, "party_on"], "not known any more")
	settle(ASK_PICTURES)
	eq(gone.state(), JoinClient.State.WAITING, "nor on the next ask")
	eq(_numbers(), [1] as Array[int], "not in")


func test_a_lapsed_lobby_player_cannot_come_in_as_a_fifth() -> void:
	var gone := _lapsed()
	for wanted: String in ["Ben", "Cleo", "Dot"]:
		join_phone(wanted)
	settle()
	eq(_numbers().size(), 4, "four")
	rejoin(gone)
	eq([gone.state(), gone.problem()], [JoinClient.State.FAILED, "full"], "full")
	eq(_numbers().size(), 4, "still four")
