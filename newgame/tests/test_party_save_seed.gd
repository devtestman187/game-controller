## The party's seed: drawn at Start, saved, and what the list of games and the deal of the sides follow. A save from
## before it is still read, and gets a new one.
extends "res://tests/party_case.gd"

const Save := preload("res://scripts/party/party_save.gd")
const Saved := preload("res://scripts/party/party_saved.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const Picker := preload("res://scripts/party/party_picker.gd")
const Kinds := preload("res://scripts/party/party_kinds.gd")

## The version before the seed.
const OLD_VERSION := 3
## The largest number the generator draws, 2 to the power of 32 less 1.
const MOST_SEED := 4294967295

var _row: Kinds.Kind


func unmount() -> void:
	Kinds.table.erase(_row)
	super()


func _rng_of(chance_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = chance_seed
	return rng


## Two players with names, as a host saves them, one Shape Race of three played.
func _after_one_game(count := 2) -> Party:
	var party := _party(count, [SHAPE])
	party.set_length(3)
	for player in party.players:
		player.name = "Fox%d" % player.number
	_ask(party, Party.SCREEN, Asks.What.START)
	past_goal(party)
	_play(party)
	return party


## Written with this version, without the seed where the version had none; returns the file's path.
func _file(data: Dictionary, version: int) -> String:
	var folder := run_path("party_save_seed_test")
	DirAccess.make_dir_recursive_absolute(folder)
	var path := folder.path_join("party.json")
	SavedJson.remove(path)
	if version == OLD_VERSION:
		data.erase("seed")
	eq(SavedJson.write(path, version, data), OK, "written")
	return path


func _restore(data: Dictionary, chance_seed: int) -> Party:
	var party := Save.from_data(data, _rng_of(chance_seed))
	check(party != null, "the save is believed")
	return party


## JSON reads every number as a float.
func _data_of(party: Party) -> Dictionary:
	return JSON.parse_string(JSON.stringify(Save.to_data(party)))


func _shape_offered() -> Array[int]:
	return [SHAPE]


func test_start_and_play_again_draw_a_seed_each() -> void:
	var party := _party(2)
	_ask(party, Party.SCREEN, Asks.What.START)
	var first := party.party_seed
	_ask(party, Party.SCREEN, Asks.What.END)
	_ask(party, Party.SCREEN, Asks.What.AGAIN)
	check(party.party_seed != first, "a new one: %d" % first)


func test_the_seed_comes_back() -> void:
	var party := _after_one_game()
	party.party_seed = MOST_SEED
	eq(Save.to_data(party).get("seed"), MOST_SEED, "saved")
	var back := _restore(_data_of(party), 9)
	eq(back.party_seed, MOST_SEED, "restored")


## Whatever chance the host has after a restart, the second Shape Race has the sides it would have had.
func test_a_restored_party_deals_the_same_sides() -> void:
	for chance in 5:
		var party := _after_one_game(4)
		party.party_seed = 100 + chance
		var back := _restore(_data_of(party), 50 + chance)
		for number: int in [1, 2, 3, 4]:
			back.set_here(number, true)
		_next_and_moment(party)
		_ask(party, 1, Asks.What.NEXT)
		_ask(back, Party.SCREEN, Asks.What.NEXT)
		eq([back.phase, party.phase], [Party.Phase.TEAMS, Party.Phase.TEAMS], "both pick")
		eq(Array(back.sides), Array(party.sides), "seed %d" % party.party_seed)


## With three kinds the list is luck: the seed's, so that nothing else decides it.
func test_the_list_of_games_follows_the_seed() -> void:
	_row = Kinds.Kind.new()
	_row.id = 2
	_row.teams = true
	Kinds.table.append(_row)
	var offered: Array[int] = [RALLY, SHAPE, 2]
	for chance in 5:
		var party := _party(2, offered, chance + 1)
		party.set_length(7)
		_ask(party, Party.SCREEN, Asks.What.START)
		var want := Picker.list(offered, [], 2, 7, _rng_of(party.party_seed))
		eq(party.kinds, want, "seed %d" % party.party_seed)


func test_a_save_from_before_the_seed_is_read_and_gets_a_new_one() -> void:
	var path := _file(Save.to_data(_after_one_game()), OLD_VERSION)
	var back := Saved.read(path, _rng_of(5), _shape_offered())
	check(back != null, "offered to go on with")
	if back == null:
		return
	eq(back.games_played, 1, "played")
	eq(back.party_seed, _rng_of(5).randi(), "a new seed, by the host's chance")
	SavedJson.remove(path)


func test_a_save_of_today_is_read_with_its_seed() -> void:
	var party := _after_one_game()
	party.party_seed = 1234
	var path := _file(Save.to_data(party), Save.VERSION)
	var back := Saved.read(path, _rng_of(5), _shape_offered())
	check(back != null, "offered to go on with")
	if back != null:
		eq(back.party_seed, 1234, "its seed")
	eq(SavedJson.read(path, OLD_VERSION), {}, "an older app does not take it")
	SavedJson.remove(path)


func test_a_save_of_today_without_its_seed_is_refused() -> void:
	var data := Save.to_data(_after_one_game())
	data.erase("seed")
	var path := _file(data, Save.VERSION)
	eq(Saved.read(path, _rng_of(5), _shape_offered()), null, "not believed")
	SavedJson.remove(path)


func test_a_seed_is_a_whole_number_the_generator_can_draw() -> void:
	var good := _data_of(_after_one_game())
	for value: Variant in [0.0, float(MOST_SEED)]:
		good["seed"] = value
		check(Save.from_data(good, _rng_of(1)) != null, "%s is believed" % value)
	for value: Variant in [-1.0, float(MOST_SEED) + 1.0, 1.5, "1", null, true]:
		good["seed"] = value
		check(Save.from_data(good, _rng_of(1)) == null, "%s is refused" % var_to_str(value))
