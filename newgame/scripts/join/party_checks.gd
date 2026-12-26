## The codec's checks of the party's messages: hello, ask, party, bye, and the town's look, looks and lot.
extends RefCounted

const Message := preload("res://scripts/join/message.gd")
const Values := preload("res://scripts/join/value_checks.gd")
const Names := preload("res://scripts/party/party_names.gd")
const Limits := preload("res://scripts/limits.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## These share field names with other types (phase, place, reason, color) but are checked here.
const TYPES: Array[String] = [Message.HELLO, Message.ASK, Message.PARTY, Message.BYE, Message.LOOK, Message.LOOKS,
	Message.LOT]
## Party limits. Games: the longest party is 7. Points: three digits, far above 7 games with the last one double.
## Gain: what one game gave, two digits. A turn takes 0 to MAX_COUNT, as it jumps by 1000 on every restored save.
const PARTY_MAX_GAMES := 7
const PARTY_MAX_POINTS := 999
const PARTY_MAX_GAIN := 99
## A player has at most one reward a game, and a phone is told the newest four of them.
const LOT_MAX_COUNT := PARTY_MAX_GAMES
const LOT_NEWEST := 4
## A puzzle id is small letters. The join layer checks its shape only, so it does not depend on the puzzles' data
## (test_join_codec_looks.gd holds every shipped one against it). The longest today, "lighthouse", has 10.
const PUZZLE_MAX_CHARS := 12
const PUZZLE_LETTERS := "abcdefghijklmnopqrstuvwxyz"
## A mark in "heads", "animals" and "faces" is one of these: a place in the hats, animals or faces.
const HAT_DIGITS := "0123456789"
## A pick in "picks" is one of these: what pick_0 to pick_3 ask for.
const PICK_DIGITS := "0123"


static func is_valid(field: String, value: Variant) -> bool:
	match field:
		"name":
			return _is_name(value)
		"who":
			return (typeof(value) == TYPE_STRING and value == "") or _is_name(value)
		"what":
			return typeof(value) == TYPE_STRING and Message.WHATS.has(value)
		"turn":
			return Values.is_whole(value, 0, Values.MAX_COUNT)
		"phase":
			return typeof(value) == TYPE_STRING and Message.PARTY_PHASES.has(value)
		"paused", "lead", "ready", "can_start":
			return typeof(value) == TYPE_BOOL
		"colors":
			return Values.is_whole(value, PlayerColors.EVERYONE, PlayerColors.BLUE_YELLOW)
		"game":
			return Values.is_whole(value, 0, PARTY_MAX_GAMES)
		"games":
			return Values.is_whole(value, 1, PARTY_MAX_GAMES)
		"kind":
			return typeof(value) == TYPE_STRING and Message.KINDS.has(value)
		"place":
			return Values.is_whole(value, 0, Limits.SEATS)
		"points":
			return Values.is_whole(value, 0, PARTY_MAX_POINTS)
		"gain":
			return Values.is_whole(value, 0, PARTY_MAX_GAIN)
		"wc":
			return Values.is_whole(value, Message.NO_COLOR, Limits.PLAYER_COLORS - 1)
		"ws":
			return Values.is_whole(value, 0, Limits.SEATS)
		"reason":
			return typeof(value) == TYPE_STRING and Message.BYE_REASONS.has(value)
	return _is_valid_town(field, value)


## The fields of look, looks and lot.
static func _is_valid_town(field: String, value: Variant) -> bool:
	match field:
		"color":
			return Values.is_whole(value, 0, Limits.PLAYER_COLORS - 1)
		"hat":
			return typeof(value) == TYPE_STRING and CarParts.PICKABLE_HATS.has(value)
		"animal":
			return typeof(value) == TYPE_STRING and PlayerLook.ANIMALS.has(value)
		"face":
			return typeof(value) == TYPE_STRING and PlayerLook.FACES.has(value)
		"heads":
			return _are_marks(value, CarParts.PICKABLE_HATS.size())
		"animals":
			return _are_marks(value, PlayerLook.ANIMALS.size())
		"faces":
			return _are_marks(value, PlayerLook.FACES.size())
		"picks":
			return Values.is_made_of(value, Limits.PLAYER_COLORS, PICK_DIGITS + Message.PICK_NONE)
		"count":
			return Values.is_whole(value, 0, LOT_MAX_COUNT)
		"won":
			return _are_rewards(value)
		"floors":
			return _are_floors(value)
		"group":
			return Values.is_whole(value, 0, HouseFloor.STARS_MOST - HouseFloor.STARS_LEAST)
	return false


## One mark a color: a place in a list of `size`, or that the color is free.
static func _are_marks(value: Variant, size: int) -> bool:
	return Values.is_made_of(value, Limits.PLAYER_COLORS, HAT_DIGITS.left(size) + Message.HEAD_FREE)


## A look or looks may name a hat, animal or face that is not known here: it falls back (PlayerLook.read), so that it
## never closes a join. A held color with an unknown hat stays held, with no hat; an unknown animal or face mark is the
## color's own. Missing fields and marks of another length are left to be refused.
static func fall_back(kind: String, data: Dictionary) -> void:
	if kind != Message.LOOK and kind != Message.LOOKS:
		return
	if not Values.is_whole(data.get("color"), 0, Limits.PLAYER_COLORS - 1):
		return
	var color: float = data["color"]
	var read := PlayerLook.read(int(color), data.get("hat"), data.get("animal"), data.get("face"))
	for part: Array in [["hat", read.hat], ["animal", read.animal], ["face", read.face]]:
		if data.has(part[0]):
			data[part[0]] = part[1]
	var no_hat := str(CarParts.PICKABLE_HATS.find(CarParts.NO_HAT))
	_fall_back_marks(data, "heads", CarParts.PICKABLE_HATS.size(), no_hat)
	_fall_back_marks(data, "animals", PlayerLook.ANIMALS.size(), Message.HEAD_FREE)
	_fall_back_marks(data, "faces", PlayerLook.FACES.size(), Message.HEAD_FREE)


static func _fall_back_marks(data: Dictionary, field: String, size: int, unknown: String) -> void:
	var said: Variant = data.get(field)
	if typeof(said) != TYPE_STRING:
		return
	var marks: String = said
	if marks.length() != Limits.PLAYER_COLORS:
		return
	var known := HAT_DIGITS.left(size) + Message.HEAD_FREE
	var out := ""
	for mark in marks:
		out += mark if known.contains(mark) else unknown
	data[field] = out


## A party's game is at most its games, and a lot lists as many rewards as it counts, up to the newest four.
## The field that breaks this, or "".
static func out_of_order(message: Message) -> String:
	if message.type == Message.PARTY and message.game > message.games:
		return "game"
	if message.type == Message.LOT and _entries(message.won).size() != mini(message.count, LOT_NEWEST):
		return "won"
	return ""


## The parts of a "won" or a "floors".
static func _entries(joined: String) -> PackedStringArray:
	return joined.split(Message.WON_MARK) if joined != "" else PackedStringArray()


## Each entry is "cup", "car" or "statue:" and a puzzle id.
static func _are_rewards(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var won: String = value
	for entry in _entries(won):
		if not is_reward(entry):
			return false
	return true


## At most one entry a game, and only the last game can have counted double.
static func _are_floors(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var written: String = value
	var entries := _entries(written)
	if entries.size() > PARTY_MAX_GAMES:
		return false
	for i in entries.size():
		if not is_entry(entries[i]) or (i < entries.size() - 1 and entries[i].ends_with(Message.DOUBLE_MARK)):
			return false
	return true


## One entry's text (party_entry.gd), as a save keeps it.
static func is_entry(entry: String) -> bool:
	var body := entry.trim_suffix(Message.DOUBLE_MARK)
	if body.length() < 2:
		return false
	var digit := body.right(1)
	var name := body.left(-1)
	var stars_ok := digit.is_valid_int() and digit.to_int() >= HouseFloor.STARS_LEAST \
			and digit.to_int() <= HouseFloor.STARS_MOST
	return stars_ok and (name == Message.NO_PUZZLE or _is_puzzle_id(name))


## One reward's text, as a lot lists it and a save keeps it.
static func is_reward(entry: String) -> bool:
	return entry == Message.REWARD_CUP or entry == Message.REWARD_CAR or _is_statue(entry)


static func _is_statue(entry: String) -> bool:
	var start := Message.REWARD_STATUE + Message.PUZZLE_MARK
	if not entry.begins_with(start):
		return false
	return _is_puzzle_id(entry.substr(start.length()))


static func _is_puzzle_id(id: String) -> bool:
	return id.length() <= PUZZLE_MAX_CHARS and Values.is_made_of(id, maxi(id.length(), 1), PUZZLE_LETTERS)


## A name in its wire form, checked with every rule of names.
static func _is_name(value: Variant) -> bool:
	if typeof(value) != TYPE_STRING:
		return false
	var wire: String = value
	return Names.from_wire(wire) != ""
