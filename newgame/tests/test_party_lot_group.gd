## The lot says which group of stars the phone's own floor falls in on the big screen.
extends "res://tests/party_phones_case.gd"

const Entry := preload("res://scripts/party/party_entry.gd")


## The party as at its reward, each player's newest entry of these stars; what each phone's lot then says.
func _groups(stars: Array[int], phase := Party.Phase.REWARD, played := true) -> Array[int]:
	_room(stars.size())
	_tick()
	for i in stars.size():
		party.player(i + 1).entries = [Entry.of("", stars[i])] as Array[Entry]
	party.phase = phase
	party.turn += 1
	party.last_result = Result.new() if played else null
	lots.clear()
	lots_to.clear()
	# Outside the reward the party's news goes first and the lot in the next picture.
	_tick()
	_tick()
	var out: Array[int] = []
	for i in stars.size():
		var at := lots_to.rfind(i + 1)
		out.append(-1 if at < 0 else lots[at].group)
	return out


# The group is the number of lower star counts that somebody has.
func test_each_phone_is_told_its_own_group() -> void:
	eq(_groups([3] as Array[int]), [0] as Array[int], "alone")
	eq(_groups([3, 1] as Array[int]), [1, 0] as Array[int], "no 2 stars: no time for them")
	eq(_groups([3, 2, 1] as Array[int]), [2, 1, 0] as Array[int], "all three")


func test_without_a_moment_the_group_is_0() -> void:
	eq(_groups([3, 1] as Array[int], Party.Phase.BOARD), [0, 0] as Array[int], "not the reward")
	eq(_groups([3, 1] as Array[int], Party.Phase.REWARD, false), [0, 0] as Array[int], "no result, no moment")
