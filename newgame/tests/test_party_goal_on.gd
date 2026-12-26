## The goal is on wherever a party is made: hosted, alone and gone on with. A new start shows it (also "Play again" and
## "New party"); a saved party that goes on does not.
extends "res://tests/party_host_case.gd"

const PartyAlone := preload("res://scripts/party/party_alone.gd")


func test_a_hosted_party_starts_with_the_goal() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	eq(hosting.party.phase, Party.Phase.GOAL, "after Start")
	# 5 s, from the spec.
	eq(hosting.party.goal_length_ms, 5000, "its length")


func test_play_again_and_a_new_party_show_the_goal_again() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	check(screen(Asks.What.END), "ended")
	check(screen(Asks.What.AGAIN), "again")
	eq(hosting.party.phase, Party.Phase.GOAL, "after Play again")
	check(screen(Asks.What.END), "ended")
	check(screen(Asks.What.FRESH), "new party")
	eq(hosting.party.phase, Party.Phase.LOBBY, "the lobby")
	check(screen(Asks.What.START), "started")
	eq(hosting.party.phase, Party.Phase.GOAL, "after New party and Start")


func test_a_saved_party_goes_on_without_the_goal_and_play_again_shows_it() -> void:
	open_room(1)
	check(screen(Asks.What.START), "started")
	check(pictures_to(Party.Phase.CARD), "on the card")
	check(screen(Asks.What.SKIP), "on the board")
	drop_host()
	mount_host()
	check(hosting.go_on_saved(), "gone on with")
	eq(hosting.party.phase, Party.Phase.BOARD, "no goal")
	check(screen(Asks.What.END), "ended")
	# What "Play again" does; asking for it needs a phone back in its seat.
	hosting.party.start()
	eq(hosting.party.phase, Party.Phase.GOAL, "after Play again")


func test_a_party_alone_starts_with_the_goal() -> void:
	start()
	var alone := PartyAlone.new(server, RandomNumberGenerator.new())
	alone.save_path = SAVE_PATH
	tree.root.add_child(alone)
	alone.open_alone("Mia")
	check(alone.ask(Asks.What.START, alone.party.turn), "started")
	eq(alone.party.phase, Party.Phase.GOAL, "after Start")
	tree.root.remove_child(alone)
	alone.free()
