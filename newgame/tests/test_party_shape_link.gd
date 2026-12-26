## The party's Shape Race over the real link: real JoinClients as the phones, a host on loopback.
extends "res://tests/party_link_case.gd"

const HandPace := preload("res://scripts/join/hand_pace.gd")
const HandInput := preload("res://scripts/join/hand_input.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")
const Match := preload("res://scripts/shape/shape_match.gd")

## Far past what the search and the 3-2-1 take, in pictures.
const MOST_WAITS := 600


func test_a_tap_on_the_phone_takes_the_piece_on_the_big_screen() -> void:
	open_party_of(["Ann", "Ben"])
	var of_match := _to_match()
	if of_match == null:
		return
	of_match.hand_of(0).pointer = of_match.board_of(0).lies[0].pos
	var pace := HandPace.new()
	pace.press(HandInput.GRAB)
	check(phones[0].send_input(0.0, 0.0, pace.buttons()) > 0, "pressed")
	pace.release(HandInput.GRAB)
	check(phones[0].send_input(0.0, 0.0, pace.buttons()) > 0, "let go")
	settle()
	eq(of_match.hand_of(0).held, 0, "the piece is in the hand")
	var told := phones[0].hand()
	eq([told != null and told.holding, told.phase if told != null else ""], [true, Message.PHASE_RACE],
		"and the phone is told")


# A party whose games are all Shape Race, past the card, the search and the count; null when it got nowhere.
func _to_match() -> Match:
	check(screen(Asks.What.START), "started")
	hosting.party.kinds = [Result.Game.SHAPE_RACE] as Array[int]
	past_goal(hosting.party)
	check(pictures_to(Party.Phase.GAME), "in the game")
	for i in MOST_WAITS:
		var game := hosting.shape
		if game != null and game.game_match != null and game.count_left_ms == 0:
			return game.game_match
		picture()
	check(false, "the match is playing")
	return null
