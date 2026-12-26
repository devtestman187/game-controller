## Who has which look: no two players of a party have one color; the same hat is fine. Rules only, on the players given.
extends RefCounted

const Player := preload("res://scripts/party/party_player.gd")
const Limits := preload("res://scripts/limits.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Message := preload("res://scripts/join/message.gd")

## What "holder" says of a color nobody has: players count from 1.
const NO_HOLDER := 0


## The number of the player who has this color, or NO_HOLDER.
static func holder(players: Array[Player], color: int) -> int:
	for player in players:
		if player.look.color == color:
			return player.number
	return NO_HOLDER


## The first color none of these players has, with that color's hat. There are as many colors as seats.
static func give(player: Player, players: Array[Player]) -> void:
	for color in Limits.PLAYER_COLORS:
		if holder(players, color) == NO_HOLDER:
			player.look.color = color
			player.look.hat = CarParts.DEFAULT_HAT_BY_COLOR[color]
			return


## False, and nothing changed (the hat neither), for a color or hat that cannot be or a color another player has. A
## `remembered` look is not a pick made now but what a phone brings back: with its color taken it still keeps its hat.
static func wish(players: Array[Player], player: Player, color: int, hat: String, remembered := false) -> bool:
	if color < 0 or color >= Limits.PLAYER_COLORS or not CarParts.PICKABLE_HATS.has(hat):
		return false
	var owner := holder(players, color)
	if owner != NO_HOLDER and owner != player.number:
		if remembered:
			player.look.hat = hat
		return false
	player.look.color = color
	player.look.hat = hat
	return true


## Message's "heads": for each color the holder's hat as its place in the pickable hats, or that it is free.
static func heads(players: Array[Player]) -> String:
	var marks := PackedStringArray()
	marks.resize(Limits.PLAYER_COLORS)
	marks.fill(Message.HEAD_FREE)
	for player in players:
		marks[player.look.color] = str(CarParts.PICKABLE_HATS.find(player.look.hat))
	return "".join(marks)


## Whether these heads are still these players'. It builds nothing, since it is asked in every picture.
static func says(heads_said: String, players: Array[Player]) -> bool:
	if heads_said.count(Message.HEAD_FREE) != Limits.PLAYER_COLORS - players.size():
		return false
	for player in players:
		var mark := "0".unicode_at(0) + CarParts.PICKABLE_HATS.find(player.look.hat)
		if heads_said.unicode_at(player.look.color) != mark:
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
