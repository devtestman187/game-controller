## The look's file on the device and the party's save keep the animal and the face; what an older app wrote still reads.
extends "res://tests/party_case.gd"

const JoinParty := preload("res://scripts/join/join_party.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Save := preload("res://scripts/party/party_save.gd")
const Saved := preload("res://scripts/party/party_saved.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


func _look_file(data: Dictionary) -> void:
	JoinParty.default_look_path = run_path("look_animal.json")
	SavedJson.remove(JoinParty.default_look_path)
	eq(SavedJson.write(JoinParty.default_look_path, 1, data), OK, "written")


## [color, animal, face, hat] of the kept wish, or nothing.
func _kept() -> Array:
	var wish := JoinParty.saved_look()
	return [] if wish == null else [wish.color, wish.animal, wish.face, wish.hat]


func test_an_old_file_s_ears_are_a_bear_with_no_hat() -> void:
	_look_file({"color": 3, "hat": "ears"})
	eq(_kept(), [3, "bear", "smile", "none"], "ears")


func test_an_old_file_s_hat_is_kept_with_the_color_s_animal() -> void:
	_look_file({"color": 4, "hat": "bow"})
	eq(_kept(), [4, "frog", "smile", "bow"], "bow")


func test_missing_and_unknown_things_in_the_file_fall_back() -> void:
	_look_file({"color": 5, "hat": "zzz", "animal": "x", "face": 9})
	eq(_kept(), [5, "elephant", "smile", "none"], "unknown")
	_look_file({"color": 2})
	eq(_kept(), [2, "bunny", "smile", "none"], "missing")


func test_a_file_without_a_color_keeps_no_wish() -> void:
	_look_file({"hat": "bow", "animal": "cat"})
	eq(_kept(), [], "no color")


func test_the_wished_animal_and_face_are_kept() -> void:
	JoinParty.default_look_path = run_path("look_animal.json")
	eq(JoinParty.new().wish(3, "cap", Callable(), "lion", "star"), OK, "kept")
	eq(_kept(), [3, "lion", "star", "cap"], "all of it")
	eq(SavedJson.read(JoinParty.default_look_path, 1),
		{"color": 3.0, "hat": "cap", "animal": "lion", "face": "star"}, "the file")


func test_an_animal_or_face_nobody_can_have_is_not_wished() -> void:
	JoinParty.default_look_path = run_path("look_animal.json")
	eq(JoinParty.new().wish(3, "cap", Callable(), "zebra", "star"), ERR_INVALID_PARAMETER, "animal")
	eq(JoinParty.new().wish(3, "cap", Callable(), "lion", "frown"), ERR_INVALID_PARAMETER, "face")


func test_play_here_wears_the_kept_animal_and_face() -> void:
	_look_file({"color": 6, "hat": "tuft", "animal": "dino", "face": "cool"})
	var server := HostServer.new()
	var rng := RandomNumberGenerator.new()
	var alone := PartyAlone.new(server, rng)
	alone.open_alone("Mia")
	var look := alone.me().look
	eq([look.color, look.animal, look.face, look.hat], [6, "dino", "cool", "tuft"], "the player")
	alone.free()
	server.free()


## A save as version 4 or 3 wrote it: one player with a name, points and an entry, and `parts`.
func _old_data(parts: Dictionary) -> Dictionary:
	return {"length": 3, "turn": 1, "kinds": [0], "played": 1, "highest": 1, "seed": 7,
		"players": [{"number": 1, "seat": 1, "name": "Ada", "parts": parts, "points": 3, "secret_hash": "",
			"rewards": ["cup"], "entries": ["-3"]}]}


func _read_back(data: Dictionary, version: int) -> Array:
	var path := run_path("party_animal.json")
	SavedJson.remove(path)
	eq(SavedJson.write(path, version, data), OK, "written")
	var party := Saved.read(path, RandomNumberGenerator.new(), [0] as Array[int])
	if party == null:
		return []
	var player := party.player(1)
	return [player.look.color, player.look.animal, player.look.face, player.look.hat, player.name,
		player.points, player.rewards.size(), player.entries.size()]


func test_the_save_is_version_5_and_keeps_animal_and_face() -> void:
	eq(Save.VERSION, 5, "version")
	var party := _party(1)
	party.players[0].name = "Ada"
	check(party.wish(1, PlayerLook.new(2, "party", "dog", "googly")), "wished")
	var data := Save.to_data(party)
	eq(data["players"][0]["parts"], {"color": 2, "hat": "party", "animal": "dog", "face": "googly"}, "parts")
	eq(_read_back(data, Save.VERSION), [2, "dog", "googly", "party", "Ada", 0, 0, 0], "read back")


func test_a_version_4_save_is_read_and_keeps_everything() -> void:
	eq(_read_back(_old_data({"color": 4, "hat": "ears"}), 4), [4, "bear", "smile", "none", "Ada", 3, 1, 1], "ears")
	eq(_read_back(_old_data({"color": 1, "hat": "cap"}), 4), [1, "cat", "smile", "cap", "Ada", 3, 1, 1], "cap")


func test_a_version_3_save_is_read() -> void:
	var data := _old_data({"color": 7, "hat": "ears"})
	data.erase("seed")
	eq(_read_back(data, 3), [7, "bear", "smile", "none", "Ada", 3, 1, 1], "ears")


func test_unknown_parts_in_a_save_fall_back() -> void:
	var parts := {"color": 3, "hat": 5, "animal": "horse", "face": null}
	eq(_read_back(_old_data(parts), Save.VERSION), [3, "dog", "smile", "none", "Ada", 3, 1, 1], "unknown")
	eq(_read_back(_old_data({"color": 3}), Save.VERSION), [3, "dog", "smile", "none", "Ada", 3, 1, 1], "none")
