## A picture in which nothing changed asks nothing of the phones' news (the owner's TV: it was compared field by field
## for every phone in every picture), and each thing the news or the looks are made of is still sent in the next picture.
extends "res://tests/party_phones_case.gd"

const Codec := preload("res://scripts/join/codec.gd")

## Every field of the party's news that party_news.gd was written for.
const READ: Array[String] = ["turn", "phase", "paused", "lead", "ready", "can_start", "game", "games", "kind", "place",
	"points", "gain", "who", "wc", "ws", "colors"]


func test_a_still_party_compares_no_phones_news() -> void:
	_room(4)
	for i in 10:
		_tick()
	var compared := phones.compared
	var messages := sent.size() + looked.size() + lots.size()
	for i in 50:
		_tick()
	eq(phones.compared - compared, 0, "compares in 50 still pictures")
	eq(sent.size() + looked.size() + lots.size() - messages, 0, "messages in 50 still pictures")


# Changed by hand, one at a time and with no turn raised, so that each is seen for itself. In this order: a change
# shows in a phone's news only where its page has it (the name under Pause, the gain on the results).
func test_each_change_is_told_in_the_next_picture() -> void:
	_room(2)
	var changes: Dictionary[String, Callable] = {
		"points": func() -> void: party.player(1).points = 7,
		"ready": func() -> void: party.player(1).ready = true,
		"color": func() -> void: party.player(1).look.color = 5,
		"hat": func() -> void: party.player(1).look.hat = "cap",
		"animal": func() -> void: party.player(1).look.animal = "frog",
		"face": func() -> void: party.player(1).look.face = "star",
		"seat": func() -> void: party.player(1).seat = 4,
		"here": func() -> void: party.player(2).here = false,
		"length": func() -> void: party.length = 7,
		"paused": func() -> void: party.paused = true,
		"paused by": func() -> void: party.paused_by = 1,
		"name": func() -> void: party.player(1).name = "Zed",
		"phase": func() -> void:
			party.paused = false
			party.phase = Party.Phase.BOARD,
		"games played": func() -> void: party.games_played = 1,
		"results": func() -> void: party.phase = Party.Phase.RESULTS,
		"gain": func() -> void: party.gains[1] = 3,
		"rewarded": func() -> void:
			party.phase = Party.Phase.REWARD
			party.rewarded.append(1),
		"color set": func() -> void: phones.colors = 1,
	}
	for what: String in changes:
		for i in 5:
			_tick()
		var before := sent.size() + looked.size() + lots.size()
		changes[what].call()
		_tick()
		check(sent.size() + looked.size() + lots.size() > before, "told after: " + what)


func test_a_welcome_and_a_wish_are_answered_in_a_still_party() -> void:
	_room(2)
	for i in 10:
		_tick()
	var messages := sent.size()
	phones.came(1, 1)
	_tick()
	eq(sent.size() - messages, 1, "told after the welcome")
	for i in 10:
		_tick()
	var answers := looked.size()
	phones.looked(1, party.player(1).look.color, party.player(1).look.hat, party.player(1).look.animal,
			party.player(1).look.face)
	_tick()
	eq(looked.size() - answers, 1, "the same wish is answered")


# A phone is not asked while party_news.gd sees no change: what a new field is made of has to be read there first.
func test_every_field_of_the_news_is_one_the_reading_knows() -> void:
	eq(Codec.FIELDS[Message.PARTY], READ, "a new field: keep what it reads in party_news.gd, then add it here")
