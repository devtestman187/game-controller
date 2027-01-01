## Who has which look: no two players of a party have one color; the same animal, face and hat are fine. Rules only, on the players given.
extends RefCounted

const Player := preload("res://scripts/party/party_player.gd")
const Limits := preload("res://scripts/limits.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## What "holder" says of a color nobody has: players count from 1.
const NO_HOLDER := 0


## The number of the player who has this color, or NO_HOLDER.
static func holder(players: Array[Player], color: int) -> int:
	for player in players:
		if player.look.color == color:
			return player.number
	return NO_HOLDER


## The first color none of these players has, with that color's toy. There are as many colors as seats.
static func give(player: Player, players: Array[Player]) -> void:
	for color in Limits.PLAYER_COLORS:
		if holder(players, color) == NO_HOLDER:
			player.look.color = color
			player.look.dress(PlayerLook.of_color(color))
			return


## False, and nothing changed, for a look nobody can have or a color another player has. A `remembered` look is not a
## pick made now but what a phone brings back: with its color taken the player still keeps its hat, animal and face.
static func wish(players: Array[Player], player: Player, picked: PlayerLook, remembered := false) -> bool:
	if not picked.is_pickable():
		return false
	var owner := holder(players, picked.color)
	if owner != NO_HOLDER and owner != player.number:
		if remembered:
			player.look.dress(picked)
		return false
	player.look.color = picked.color
	player.look.dress(picked)
	return true


## Message's "heads": for each color its holder's hat as its place in the pickable hats, or that nobody has it.
static func heads(players: Array[Player]) -> String:
	return _by_color(players, func(look: PlayerLook) -> int: return CarParts.PICKABLE_HATS.find(look.hat))


## Whether these heads are still these players'. It builds nothing, since it is asked in every picture.
static func says(heads_said: String, players: Array[Player]) -> bool:
	if heads_said.count(Message.HEAD_FREE) != Limits.PLAYER_COLORS - players.size():
		return false
	for player in players:
		var mark := "0".unicode_at(0) + CarParts.PICKABLE_HATS.find(player.look.hat)
		if heads_said.unicode_at(player.look.color) != mark:
			return false
	return true


## The holders' animals and faces as their places in the lists, as heads() has their hats.
static func animals(players: Array[Player]) -> String:
	return _by_color(players, func(look: PlayerLook) -> int: return PlayerLook.ANIMALS.find(look.animal))


static func faces(players: Array[Player]) -> String:
	return _by_color(players, func(look: PlayerLook) -> int: return PlayerLook.FACES.find(look.face))


# One mark for each color: what `place_of` says of its holder's look, or that nobody has it.
static func _by_color(players: Array[Player], place_of: Callable) -> String:
	var marks := PackedStringArray()
	marks.resize(Limits.PLAYER_COLORS)
	marks.fill(Message.HEAD_FREE)
	for player in players:
		marks[player.look.color] = str(place_of.call(player.look))
	return "".join(marks)


## Whether these animals and faces are still these players'. It builds nothing, as says().
static func says_toys(animals_said: String, faces_said: String, players: Array[Player]) -> bool:
	if animals_said.length() != Limits.PLAYER_COLORS or faces_said.length() != Limits.PLAYER_COLORS:
		return false
	for player in players:
		var zero := "0".unicode_at(0)
		if animals_said.unicode_at(player.look.color) != zero + PlayerLook.ANIMALS.find(player.look.animal) \
				or faces_said.unicode_at(player.look.color) != zero + PlayerLook.FACES.find(player.look.face):
			return false
	return true


## Message's "picks": for each color what its holder picked (`pick_of`, by player number, 0 to 3), or that there is
## no pick.
static func picks(players: Array[Player], pick_of: Dictionary[int, int]) -> String:
	var marks := PackedStringArray()
	marks.resize(Limits.PLAYER_COLORS)
	marks.fill(Message.PICK_NONE)
	for player in players:
		if pick_of.has(player.number):
			marks[player.look.color] = str(pick_of[player.number])
	return "".join(marks)


## Whether these picks are still these players'. It builds nothing, since it is asked in every picture.
static func says_picks(picks_said: String, players: Array[Player], pick_of: Dictionary[int, int]) -> bool:
	if picks_said.length() != Limits.PLAYER_COLORS:
		return false
	var picked := 0
	for player in players:
		if not pick_of.has(player.number):
			continue
		picked += 1
		if picks_said.unicode_at(player.look.color) != "0".unicode_at(0) + pick_of[player.number]:
			return false
	return picks_said.count(Message.PICK_NONE) == Limits.PLAYER_COLORS - picked


## For players read from a file, which may give two of them one color: the earlier seat keeps it.
static func settle(players: Array[Player]) -> void:
	var by_seat := players.duplicate()
	by_seat.sort_custom(func(a: Player, b: Player) -> bool: return a.seat < b.seat)
	var kept: Array[Player] = []
	for player: Player in by_seat:
		if holder(kept, player.look.color) != NO_HOLDER:
			give(player, players)
		kept.append(player)
