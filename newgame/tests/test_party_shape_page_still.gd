## A picture in which no count and no player changed writes nothing over the boards (the owner's TV: heads were looked
## up and the counts' words made in every picture), and each change still shows in the next one.
extends "res://tests/shape_page_case.gd"

const Heads := preload("res://scripts/party/screens/player_heads.gd")


func test_still_boards_are_not_written_again() -> void:
	await open([0, 1, 0, 1])
	if start() == null:
		return
	picture()
	var written := page.sides_written
	pictures(30, 100)
	eq(page.sides_written - written, 0, "boards written in 30 pictures with nothing new")


func test_a_placed_piece_and_a_gone_player_show_in_the_next_picture() -> void:
	await open([0, 1])
	var of_match := start()
	if of_match == null:
		return
	picture()
	var total := of_match.boards[0].lies.size()
	fill(0, 1)
	picture()
	eq([shown_text("Count0"), shown_text("Count1")], ["1/%d" % total, "0/%d" % total], "counted")
	var player := host.party_host.party.player(2)
	player.here = false
	picture()
	var head := named("Side1").find_child("Head0", true, false) as TextureRect
	eq(head.texture if head != null else null, Heads.for_look(player.look, true), "gray")
