## A look's animal and face: the lists, a new player's look, what is drawn until the animals are, old things, and that
## the two choices go along wherever a look is carried.
extends "res://tests/case.gd"

const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Party := preload("res://scripts/party/party.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RaceCars := preload("res://scripts/race/race_cars.gd")
const SignData := preload("res://scripts/town/town_sign_data.gd")

## By color 0 to 7, from the spec.
const ANIMALS: Array[String] = ["bear", "cat", "bunny", "dog", "frog", "elephant", "lion", "dino"]
## The hat each color showed before there were animals.
const TODAY: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "party", "cap", "bow"]


func _four(look: PlayerLook) -> Array:
	return [look.color, look.animal, look.face, look.hat]


func test_the_lists() -> void:
	eq(Array(PlayerLook.ANIMALS), ANIMALS, "animals")
	eq(Array(PlayerLook.FACES), ["smile", "wink", "tongue", "teeth", "googly", "star", "cool", "angel"], "faces")
	eq(Array(CarParts.PICKABLE_HATS), ["none", "antenna", "bow", "cap", "tuft", "party"], "hats")


func test_a_new_look_follows_from_the_color() -> void:
	for color in 8:
		eq(_four(PlayerLook.of_color(color)), [color, ANIMALS[color], "smile", "none"], "color %d" % color)
		eq(_four(PlayerLook.new(color)), [color, ANIMALS[color], "smile", "none"], "new %d" % color)


func test_a_toy_with_no_hat_shows_today_s_hat() -> void:
	for color in 8:
		eq(PlayerLook.of_color(color).drawn_hat(), TODAY[color], "color %d" % color)
	# A bear keeps its ears on any color.
	eq(PlayerLook.new(3, "none", "bear").drawn_hat(), "ears", "a teal bear")


func test_a_picked_hat_and_no_hat_at_all_are_drawn_as_they_are() -> void:
	eq(PlayerLook.new(0, "tuft", "bear").drawn_hat(), "tuft", "picked")
	eq(PlayerLook.new(1, "", "cat").drawn_hat(), "", "taken off under a crown")


func test_the_key_tells_animals_and_faces_apart() -> void:
	var one := PlayerLook.new(2, "cap", "frog", "wink").paint_key()
	check(one != PlayerLook.new(2, "cap", "dino", "wink").paint_key(), "another animal")
	check(one != PlayerLook.new(2, "cap", "frog", "star").paint_key(), "another face")
	eq(one, PlayerLook.new(2, "party", "frog", "wink").paint_key(), "the hat is not in the color's key")


func test_a_copy_is_the_whole_look() -> void:
	eq(_four(PlayerLook.new(2, "cap", "lion", "cool").copy()), [2, "lion", "cool", "cap"], "copy")


func test_the_old_ears_are_a_bear_with_no_hat() -> void:
	eq(_four(PlayerLook.read(3, "ears", null, null)), [3, "bear", "smile", "none"], "ears")


func test_an_old_hat_is_kept_with_the_color_s_animal() -> void:
	eq(_four(PlayerLook.read(4, "bow", null, null)), [4, "frog", "smile", "bow"], "bow")


func test_what_is_read_is_kept_when_it_is_known() -> void:
	eq(_four(PlayerLook.read(1, "party", "dino", "angel")), [1, "dino", "angel", "party"], "all known")


func test_unknown_or_missing_things_fall_back() -> void:
	for bad: Variant in ["", "helmet", "Bear", 5, null, ["cat"]]:
		eq(_four(PlayerLook.read(5, bad, bad, bad)), [5, "elephant", "smile", "none"], str(bad))


func test_a_party_player_starts_with_the_color_s_toy() -> void:
	var party := Party.new([], RandomNumberGenerator.new())
	for seat in range(1, 9):
		party.join(seat, seat)
	for i in 8:
		eq(_four(party.players[i].look), [i, ANIMALS[i], "smile", "none"], "player %d" % (i + 1))


func test_the_race_carries_animal_and_face() -> void:
	var ids: Array[String] = ["a", "b"]
	var players: Array[RacePlayer] = [RacePlayer.new("a", 1, "cap", "frog", "wink")]
	var looks := RaceCars.looks_for(ids, players)
	eq(_four(looks[0]), [1, "frog", "wink", "cap"], "the player's car")
	# The computer car takes the first free color, 0.
	eq(_four(looks[1]), [0, "bear", "smile", "none"], "the computer's car")


func test_an_away_card_s_head_has_the_player_s_animal_and_face() -> void:
	var data: SignData = SignData.of("Ada", 2, 0)
	data.hat = "none"
	data.animal = "lion"
	data.face = "cool"
	var head := data.head_look()
	eq([head.animal, head.face, head.hat], ["lion", "cool", "none"], "head")
