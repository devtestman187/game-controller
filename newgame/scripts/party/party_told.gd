## What one player's phone is told, read from the party field by field: no message is made to find out whether
## anything changed. `who` is the plain name here; party_phones puts it into its wire form. Rules only.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Message := preload("res://scripts/join/message.gd")

## With sides or one team, "place" says on the results how the game went for this player, by these, all above the 1
## that is the only place of a Shape Race alone. A phone tells them from a Rally's places by the kind.
const THEY_WON := 2
const DRAWN := 3
const YOU_WON := 4
const DID_IT := 5
## The line each phone has for them.
const OUTCOME_WORDS: Dictionary[int, String] = {
	THEY_WON: "They won", DRAWN: "Draw!", YOU_WON: "You won!", DID_IT: "You did it!",
}


## The value of one field of a party message (Codec.FIELDS) for this player.
static func value(field: String, party: Party, player: Player) -> Variant:
	match field:
		"turn":
			return party.turn
		"phase":
			return Message.PARTY_PHASES[party.phase]
		"paused":
			return party.paused
		"lead":
			return party.leader() == player.number
		"ready":
			# The party keeps it after Start; a phone shows it in the lobby and where sides are picked only.
			return party.phase in [Party.Phase.LOBBY, Party.Phase.TEAMS] and player.ready
		"can_start":
			return Asks.allowed(party, player.number, Asks.What.START)
		"game":
			return _game(party)
		"games":
			return party.length
		"kind":
			return _kind(party)
		"place":
			return _place(party, player)
		"points":
			return player.points
		"gain":
			return party.gains.get(player.number, 0) if party.phase == Party.Phase.RESULTS else 0
		"who":
			return _name_of(party, _who(party))
		"wc":
			var named := party.player(_who(party))
			return Message.NO_COLOR if named == null else named.look.color
		"ws":
			var named := party.player(_who(party))
			return 0 if named == null else named.seat
	return null


## The number of the coming or running game where sides are picked, on the card and in the game, else of the last one
## played.
static func _game(party: Party) -> int:
	match party.phase:
		Party.Phase.LOBBY, Party.Phase.GOAL:
			return 0
		Party.Phase.TEAMS, Party.Phase.CARD, Party.Phase.GAME:
			return party.games_played + 1
	return party.games_played


## The kind on the card or being played, just played on the results and the reward, next on the goal and the board.
static func _kind(party: Party) -> String:
	if party.phase == Party.Phase.LOBBY or party.phase == Party.Phase.END:
		return ""
	var kind := party.kind()
	if party.phase == Party.Phase.RESULTS or party.phase == Party.Phase.REWARD:
		kind = party.kinds[(party.games_played - 1) % party.kinds.size()]
	# KINDS starts with the empty word, and then follows Result.Game.
	return Message.KINDS[kind + 1]


static func _place(party: Party, player: Player) -> int:
	if party.phase == Party.Phase.RESULTS:
		var result := party.last_result
		if result != null and result.teams != Result.Teams.NONE:
			return _outcome(result, player.number)
		return _place_in_game(result, player.number)
	# Place 1 means "the reward is yours".
	if party.phase == Party.Phase.REWARD:
		return 1 if party.rewarded.has(player.number) else 0
	if party.phase != Party.Phase.BOARD and party.phase != Party.Phase.END:
		return 0
	# At the end place 1 puts the crown on the phone's toy, so with no crown on the big screen nobody has it.
	if party.phase == Party.Phase.END and party.crowned().is_empty():
		return 0
	# Equal points share the better place.
	var place := 1
	for other in party.players:
		if other.points > player.points:
			place += 1
	return place


## How a game with sides or one team went for a player; 0, no line, for who was away or on no side, and for one team
## that did not finish.
static func _outcome(result: Result, number: int) -> int:
	var side := -1
	for i in result.sides.size():
		if result.sides[i].has(number):
			side = i
	if side < 0 or result.away.has(number):
		return 0
	if result.teams == Result.Teams.TOGETHER:
		return DID_IT if result.finished else 0
	if result.winner == Result.DRAW:
		return DRAWN
	return YOU_WON if side == result.winner else THEY_WON


## Which entries of the result's places hold a place, first to last: who was away has none, and whoever came after them
## moves up. Counted as the points are. The big screen's results list by this too.
static func finisher_indexes(result: Result) -> Array[int]:
	var out: Array[int] = []
	if result == null:
		return out
	for i in result.places.size():
		if not result.away.has(result.places[i]):
			out.append(i)
	return out


## Every entry of the result's places in the order the big screen shows them: who holds a place, first to last, then
## who was away. The results page and the Rally's podium both go by this.
static func listed_indexes(result: Result) -> Array[int]:
	var out := finisher_indexes(result)
	for i in result.places.size():
		if not out.has(i):
			out.append(i)
	return out


## 0 for no place.
static func _place_in_game(result: Result, number: int) -> int:
	var placed := finisher_indexes(result)
	for place in placed.size():
		if result.places[placed[place]] == number:
			return place + 1
	return 0


## The number of the one player the message names; a number that is no player for nobody.
static func _who(party: Party) -> int:
	if party.paused:
		return party.paused_by
	if party.phase == Party.Phase.RESULTS:
		return _winner(party)
	if party.phase == Party.Phase.REWARD:
		return party.rewarded[0] if party.rewarded.size() == 1 else Player.COMPUTER
	if party.phase != Party.Phase.END:
		return Player.COMPUTER
	var champions := party.champions()
	return champions[0] if champions.size() == 1 else Player.COMPUTER


static func _winner(party: Party) -> int:
	var placed := finisher_indexes(party.last_result)
	return Player.COMPUTER if placed.is_empty() else party.last_result.places[placed[0]]


## "" for a number that is no player: a computer car, the big screen or nobody.
static func _name_of(party: Party, number: int) -> String:
	var player := party.player(number)
	return "" if player == null else player.name
