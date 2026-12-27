## Who has which look: no two players of one color, a hat that goes with it, and picking in the lobby only.
extends "res://tests/case.gd"

const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const Save := preload("res://scripts/party/party_save.gd")
const Result := preload("res://scripts/party/party_result.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The spec's 30 s after which a lobby player who is away is removed.
const AWAY_LIMIT_MS := 30000
## The six hats a player can pick, in the order their digit in "heads" counts.
const HATS: Array[String] = ["none", "antenna", "bow", "cap", "tuft", "party"]
const LOBBIES := 500
const ACTIONS_PER_LOBBY := 40
## Each kind of random thing has to happen at least this often over all the lobbies.
const FEWEST_OF_A_KIND := 100


func _rng(seed_number: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_number
	return rng


## Players at seats 1, 2, 3... with those numbers.
func _party(count: int) -> Party:
	var kinds: Array[int] = [Result.Game.RALLY]
	var party := Party.new(kinds, _rng(1))
	for i in count:
		party.join(i + 1, i + 1)
	return party


## "color hat animal" of each player, in the players' order.
func _looks(party: Party) -> Array:
	return party.players.map(func(p: Player) -> String: return _worn(p))


func _worn(player: Player) -> String:
	return "%d %s %s" % [player.look.color, player.look.hat, player.look.animal]


## A wish for a color and a hat, the animal being the color's own.
func _wish(party: Party, number: int, color: int, hat: String) -> bool:
	return party.wish(number, PlayerLook.new(color, hat))


func _leave(party: Party, number: int) -> void:
	party.set_here(number, false)
	party.step(AWAY_LIMIT_MS)


func test_a_new_player_gets_the_first_free_color_and_its_animal() -> void:
	eq(_looks(_party(3)), ["0 none bear", "1 none cat", "2 none bunny"], "three joiners")


func test_eight_players_get_eight_colors() -> void:
	eq(_looks(_party(8)), ["0 none bear", "1 none cat", "2 none bunny", "3 none dog", "4 none frog",
			"5 none elephant", "6 none lion", "7 none dino"], "a full party")


func test_a_removed_player_frees_the_color() -> void:
	var party := _party(3)
	_leave(party, 2)
	party.join(2, 4)
	eq(_looks(party), ["0 none bear", "2 none bunny", "1 none cat"], "the newcomer has the freed one")


func test_a_player_who_comes_back_keeps_their_look() -> void:
	var party := _party(2)
	_wish(party, 1, 5, "cap")
	party.set_here(1, false)
	party.join(3, 1)
	party.join(1, 3)
	eq(_looks(party), ["5 cap elephant", "1 none cat", "0 none bear"], "kept, and 0 went to the newcomer")


func test_a_wish_in_the_lobby_is_applied() -> void:
	var party := _party(1)
	eq(_wish(party, 1, 6, "tuft"), true, "taken")
	eq(_looks(party), ["6 tuft lion"], "look")


func test_a_wish_for_a_taken_color_changes_nothing_and_says_who_has_it() -> void:
	var party := _party(2)
	eq(_wish(party, 1, 1, "party"), false, "refused")
	eq(_looks(party), ["0 none bear", "1 none cat"], "the hat too")
	eq(Looks.holder(party.players, 1), 2, "who has it")
	eq(Looks.holder(party.players, 4), 0, "a free color")


func test_a_wish_for_ones_own_color_changes_the_hat() -> void:
	var party := _party(2)
	eq(_wish(party, 2, 1, "party"), true, "taken")
	eq(_looks(party), ["0 none bear", "1 party cat"], "look")


func test_a_bad_wish_changes_nothing() -> void:
	var party := _party(1)
	# Colors are 0 to 7; "cap_side" is a drawing of the cap, not a hat to pick.
	for bad: Array in [[1, -1, "cap"], [1, 8, "cap"], [1, 3, ""], [1, 3, "crown"],[1, 3, "cap_side"],
			[2, 3, "cap"], [0, 3, "cap"]]:
		eq(_wish(party, bad[0], bad[1], bad[2]), false, "refused: %s" % [bad])
		eq(_looks(party), ["0 none bear"], "unchanged: %s" % [bad])


func test_a_wish_during_a_party_is_ignored() -> void:
	for phase: Party.Phase in [Party.Phase.CARD, Party.Phase.GAME, Party.Phase.RESULTS, Party.Phase.BOARD,
			Party.Phase.END, Party.Phase.REWARD]:
		var party := _party(1)
		party.phase = phase
		eq(_wish(party, 1, 4, "cap"), false, "refused in phase %d" % phase)
		eq(_looks(party), ["0 none bear"], "unchanged in phase %d" % phase)


func test_of_two_wishes_for_one_color_the_first_wins() -> void:
	var party := _party(2)
	eq(_wish(party, 2, 7, "cap"), true, "first")
	eq(_wish(party, 1, 7, "tuft"), false, "second")
	eq(_looks(party), ["0 none bear", "7 cap dino"], "looks")


func test_two_players_may_wear_the_same_hat() -> void:
	var party := _party(2)
	# A second bear with no hat.
	eq(party.wish(2, PlayerLook.new(1, "none", "bear")), true, "taken")
	eq(_looks(party), ["0 none bear", "1 none bear"], "both")


func test_heads_says_the_holders_hat_for_each_color() -> void:
	var party := _party(2)
	eq(Looks.heads(party.players), "00------", "as joined, with no hat")
	_wish(party, 1, 5, "cap")
	_wish(party, 2, 7, "party")
	# Color 5 holds the cap, the fourth hat; color 7 the party hat, the sixth.
	eq(Looks.heads(party.players), "-----3-5", "after the wishes")
	eq(Looks.heads(_party(0).players), "--------", "nobody")


func test_play_again_keeps_the_looks() -> void:
	var party := _party(2)
	_wish(party, 1, 5, "cap")
	party.start()
	party.end_party()
	party.start()
	eq(_looks(party), ["5 cap elephant", "1 none cat"], "after play again")
	party.end_party()
	party.fresh()
	eq(_looks(party), ["5 cap elephant", "1 none cat"], "in a new party's lobby")


func _restored(party: Party) -> Party:
	var read: Variant = JSON.parse_string(JSON.stringify(Save.to_data(party)))
	return Save.from_data(read, _rng(1))


func test_a_restored_color_held_twice_goes_to_the_first_seat() -> void:
	var party := _party(3)
	party.player(1).look.hat = "party"
	party.player(2).look.color = 0
	party.player(3).look.color = 1
	party.player(3).look.hat = "tuft"
	var back := _restored(party)
	check(back != null, "the save is believed")
	if back != null:
		# 0 and 1 are held, so the first free color is 2, and whoever moves there takes that color's toy. The third
		# player's color is free of others, so they stay the bunny they joined as.
		eq(_looks(back), ["0 party bear", "2 none bunny", "1 tuft bunny"], "only the later seat changed")


func test_the_later_seat_counts_and_not_the_later_in_the_list() -> void:
	var kinds: Array[int] = [Result.Game.RALLY]
	var party := Party.new(kinds, _rng(1))
	party.join(2, 1)
	party.join(1, 2)
	party.player(1).look.color = 3
	party.player(2).look.color = 3
	var back := _restored(party)
	check(back != null, "the save is believed")
	if back != null:
		eq(back.player(2).look.color, 3, "seat 1 keeps it")
		eq(_worn(back.player(1)), "0 none bear", "seat 2 moves")


func test_play_here_gives_a_look_and_takes_a_wish() -> void:
	var server := HostServer.new()
	var alone := PartyAlone.new(server, _rng(1))
	alone.open_alone("Mia")
	eq(_looks(alone.party), ["0 none bear"], "at the start")
	eq(_wish(alone.party, PartyAlone.SEAT, 4, "cap"), true, "taken")
	eq(_looks(alone.party), ["4 cap frog"], "after the wish")
	alone.free()
	server.free()


## One random thing that happens to a lobby. Numbers are the party's own: a newcomer gets one past the highest.
func _act(party: Party, rng: RandomNumberGenerator, done: Dictionary) -> void:
	var known := 0 if party.players.is_empty() else party.players[rng.randi_range(0, party.players.size() - 1)].number
	match rng.randi_range(0, 6):
		0, 1:
			var number := party.highest_number + 1
			if party.join(rng.randi_range(1, Party.SEATS), number) != null:
				done["joins"] += 1
		2:
			party.set_here(known, false)
		3:
			var back := party.player(known)
			if back != null:
				party.join(back.seat, known)
		4:
			var before := party.players.size()
			party.step(AWAY_LIMIT_MS)
			done["removals"] += before - party.players.size()
		5:
			var hat := HATS[rng.randi_range(0, HATS.size() - 1)]
			if _wish(party, known, rng.randi_range(-1, 8), hat):
				done["wishes"] += 1
		6:
			if party.phase == Party.Phase.LOBBY:
				party.start()
				done["starts"] += 1
			else:
				party.end_party()
				party.fresh()


## What is wrong with the looks of this party; empty when nothing is.
func _fault(party: Party) -> String:
	var colors: Array[int] = []
	var want: Array[String] = ["-", "-", "-", "-", "-", "-", "-", "-"]
	for p in party.players:
		if p.look == null or p.look.color < 0 or p.look.color > 7 or not HATS.has(p.look.hat):
			return "player %d has no look" % p.number
		if colors.has(p.look.color):
			return "two of color %d: %s" % [p.look.color, _looks(party)]
		colors.append(p.look.color)
		want[p.look.color] = str(HATS.find(p.look.hat))
	var heads := Looks.heads(party.players)
	return "" if heads == "".join(want) else "heads %s for %s" % [heads, _looks(party)]


func test_random_lobbies_never_share_a_color() -> void:
	var rng := _rng(20261225)
	var done := {"joins": 0, "removals": 0, "wishes": 0, "starts": 0}
	for lobby in LOBBIES:
		var party := _party(0)
		for action in ACTIONS_PER_LOBBY:
			_act(party, rng, done)
			var fault := _fault(party)
			if not fault.is_empty():
				check(false, "lobby %d, action %d: %s" % [lobby, action, fault])
				return
	# Each kind of thing has to have happened, or the lobbies tested nothing.
	for kind: String in done:
		check(done[kind] > FEWEST_OF_A_KIND,"%s happened %d times" % [kind, done[kind]])


func test_play_here_keeps_no_look_the_party_refused() -> void:
	eq(JoinParty.new().wish(3, "party", Callable()), OK, "kept before")
	var server := HostServer.new()
	var alone := PartyAlone.new(server, _rng(1))
	alone.open_alone("Mia")
	alone.party.start()
	check(alone.party.phase != Party.Phase.LOBBY, "past the lobby")
	eq(alone.pick_look(6, "bow"), ERR_INVALID_PARAMETER, "refused")
	var held := JoinParty.saved_look()
	eq([held.color, held.hat], [3, "party"], "the device's look is the one before")
	alone.free()
	server.free()
