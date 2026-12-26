## Phones that go away over the real link: one in every phase and back, a restarted app, the leader, everybody, and the
## winner after the finish. Numbers, seats and points are the party's to keep.
extends "res://tests/party_link_case.gd"

## Longer than the 4 s of silence after which the host drops a phone, and than the card's 3 s.
const AWAY_PICTURES := 50
## The points of a first place, plan "Points".
const WIN_POINTS := 3
## 1.6 s of pictures, past the moment's 1.5 s without a press.
const MOMENT_DEAF_PICTURES := 16


## The app closes: the host has heard it when this returns.
func _leave(i: int) -> void:
	var number := i + 1
	phones[i].close()
	check(until(func() -> bool: return not hosting.party.player(number).here), "phone %d is away" % number)
	settle()


## The same phone types the code again and is who they were.
func _come_back(i: int) -> void:
	rejoin(phones[i])
	settle()
	eq([phones[i].state(), phones[i].seat()], [JoinClient.State.PLAYING, i + 1], "phone %d back" % (i + 1))


## [number, seat, name, points] of every player, in the party's order.
func _roster() -> Array:
	return hosting.party.players.map(
		func(player: Variant) -> Array: return [player.number, player.seat, player.name, player.points])


## The second phone leaves and returns; nothing of anybody changes and they are told where the party is.
func _drops_and_returns(phase: String) -> void:
	var before := _roster()
	_leave(1)
	_come_back(1)
	eq(_roster(), before, phase + ": the same players and points")
	var news := phones[1].party()
	eq([news.phase, news.points], [phase, hosting.party.player(2).points], phase + ": told")


func test_a_phone_drops_in_every_phase_and_comes_back() -> void:
	open_party_of(["Ada", "Ben", "Cleo"])
	check(hosting.party.set_length(3), "3 games")
	_drops_and_returns("lobby")
	start_by_phones()
	_drops_and_returns("card")
	check(pictures_to(Party.Phase.GAME), "game")
	_drops_and_returns("game")
	check(pictures_to(Party.Phase.RESULTS), "results")
	settle()
	check(hosting.party.player(2).points > 0, "the second has points to keep")
	_drops_and_returns("results")
	tap(phones[0], "next")
	_drops_and_returns("reward")
	watch_moment()
	_drops_and_returns("board")
	tap(phones[0], "end")
	_drops_and_returns("end")


func test_a_locked_phone_is_dropped_by_silence_and_comes_back_by_itself() -> void:
	open_party_of(["Ada", "Ben"])
	start_by_phones()
	check(pictures_to(Party.Phase.RESULTS), "results")
	tap(phones[0], "next")
	watch_moment()
	var before := _roster()
	phones[1].pause()
	settle(AWAY_PICTURES)
	eq(hosting.party.player(2).here, false, "dropped")
	phones[1].resume()
	check(until(func() -> bool: return hosting.party.player(2).here), "back")
	settle()
	eq(_roster(), before, "the same players and points")
	eq([phones[1].seat(), phones[1].party().phase], [2, "board"], "told")


func test_a_restarted_phone_app_is_the_same_player_with_its_points() -> void:
	open_party_of(["Ada", "Ben"])
	start_by_phones()
	check(pictures_to(Party.Phase.RESULTS), "results")
	settle()
	var before := _roster()
	var points := phones[1].party().points
	check(points > 0, "points to keep")
	var secret_file := phones[1].secret_file
	_leave(1)
	phones[1].free()
	# A new app: no code typed, only the secret it saved.
	var again := JoinClient.new()
	again.secret_file = secret_file
	phones[1] = again
	eq(again.start(LOOPBACK, server.port()), OK, "started")
	check(until(func() -> bool: return again.state() == JoinClient.State.PLAYING), "back without the code")
	settle()
	eq(_roster(), before, "the same players, names and points")
	eq([again.seat(), again.party().points], [2, points], "told")


func test_when_the_leader_drops_the_next_player_can_go_on() -> void:
	open_party_of(["Ada", "Ben", "Cleo"])
	_leave(0)
	eq([phones[1].party().lead, phones[2].party().lead], [true, false], "the second leads the lobby")
	for i: int in [1, 2]:
		tap(phones[i], "ready")
	# Start also waits for one who has been gone for less than 30 s, so the first says ready before leaving again.
	_come_back(0)
	tap(phones[0], "ready")
	_leave(0)
	tap(phones[1], "start")
	past_goal(hosting.party)
	settle()
	eq(hosting.party.phase, Party.Phase.CARD, "the second starts")
	_come_back(0)
	check(pictures_to(Party.Phase.RESULTS), "results")
	settle()
	eq(phones[0].party().lead, true, "the first leads again")
	_leave(0)
	tap(phones[2], "next")
	eq(hosting.party.phase, Party.Phase.RESULTS, "the third does not lead")
	tap(phones[1], "next")
	eq(hosting.party.phase, Party.Phase.REWARD, "the moment")
	# "Go on" takes a press after 1.5 s.
	settle(MOMENT_DEAF_PICTURES)
	tap(phones[1], "next")
	eq(hosting.party.phase, Party.Phase.BOARD, "the second goes on")
	tap(phones[1], "next")
	eq(hosting.party.phase, Party.Phase.CARD, "and starts the next game")


func _everyone_leaves() -> void:
	for i in phones.size():
		_leave(i)


func _everyone_returns() -> void:
	for i in phones.size():
		_come_back(i)


## Nobody is here for longer than the card and nothing moves on.
func _waits_in(phase: Party.Phase, what: String) -> void:
	_everyone_leaves()
	var turn := hosting.party.turn
	settle(AWAY_PICTURES)
	eq([hosting.party.phase, hosting.party.turn], [phase, turn], what + ": waits")
	_everyone_returns()


func test_when_everyone_drops_the_party_waits() -> void:
	open_party_of(["Ada", "Ben"])
	start_by_phones()
	_waits_in(Party.Phase.CARD, "card")
	check(pictures_to(Party.Phase.GAME), "game")
	_everyone_leaves()
	eq([hosting.party.paused, hosting.party.paused_by], [true, Party.NOBODY], "the game pauses itself")
	var places := hosting.race.session.places()
	var car: Variant = hosting.race.session.sim.cars[places[0]]
	var where := [car.x, car.y]
	settle(AWAY_PICTURES)
	eq([car.x, car.y], where, "no car moves")
	_everyone_returns()
	eq([phones[0].party().paused, phones[0].party().who], [true, ""], "told")
	tap(phones[0], "go_on")
	check(pictures_to(Party.Phase.RESULTS), "goes on to the results")
	settle()
	_waits_in(Party.Phase.RESULTS, "results")
	tap(phones[0], "next")
	_waits_in(Party.Phase.REWARD, "the moment")
	watch_moment()
	_waits_in(Party.Phase.BOARD, "board")
	tap(phones[0], "next")
	eq(hosting.party.phase, Party.Phase.CARD, "the next game")


func test_the_winner_whose_phone_goes_away_after_the_finish_keeps_the_win() -> void:
	open_party_of(["Ada", "Ben", "Cleo", "Dot"])
	start_by_phones()
	check(pictures_to(Party.Phase.GAME), "game")
	var session := hosting.race.session
	for i in MOST_PICTURES:
		if session.sim.cars[session.places()[0]].finished:
			break
		picture()
	check(session.sim.cars[session.places()[0]].finished, "a car crossed the line")
	var winner: int = places_by_number()[0]
	_leave(winner - 1)
	eq(hosting.party.phase, Party.Phase.GAME, "left while the others still drive")
	check(pictures_to(Party.Phase.RESULTS), "results")
	settle()
	eq(hosting.party.player(winner).points, WIN_POINTS, "the points of the win")
	var other := phones[winner % phones.size()].party()
	eq(other.who, Names.to_wire(hosting.party.player(winner).name), "the winner's name")
	_come_back(winner - 1)
	var news := phones[winner - 1].party()
	eq([news.place, news.gain, news.points], [1, WIN_POINTS, WIN_POINTS], "told the win")
