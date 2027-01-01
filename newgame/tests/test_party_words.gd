## The words on the wire stand in the order of the party's own lists and are found by their place alone, so each is held
## against its name here: one put in the middle fails this and not a party.
extends "res://tests/case.gd"

const Message := preload("res://scripts/join/message.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Result := preload("res://scripts/party/party_result.gd")

## The kinds have their own words, which are the approved short ones.
const KIND_WORDS: Dictionary[String, String] = {"RALLY": "rally", "SHAPE_RACE": "shape"}


# The names of an enum by their number, in small letters, which is how the wire spells them.
func _words(names: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.resize(names.size())
	for name: String in names:
		out[names[name]] = name.to_lower()
	return out


func test_every_request_has_its_word() -> void:
	eq(Message.WHATS, _words(Asks.What), "requests")


func test_every_phase_has_its_word() -> void:
	eq(Message.PARTY_PHASES, _words(Party.Phase), "phases")


# The first word is that of no game.
func test_every_kind_has_its_word_one_place_on() -> void:
	eq(Message.KINDS.size(), Result.Game.size() + 1, "kinds")
	eq(Message.KINDS[0], "", "no game")
	for name: String in Result.Game:
		var number: int = Result.Game[name]
		eq(Message.KINDS[number + 1], KIND_WORDS.get(name, "no word yet"), name)
