## The Shape Race's numbers per human player, read from each player's hand at each picture: nothing is heard from the
## rules, so a hosted match and the round of "Play here" are counted alike. What is counted, and from where:
## picked: the hand holds a piece it did not hold, or something happened to a piece that was never seen in the hand.
## placed, wrong: a new happening of the hand, PLACED or WRONG. A piece the game puts down (leave, time up) is DROPPED.
## wrongDist, wrongDeg (mean and largest): the wrong piece against the nearest free target it fits, the distance as a
## share of twice its radius. Left out for a piece picked up and dropped between two pictures.
## placeS (median and longest): the round's time from the picture that found the piece in hand to the one that found
## it placed. Left out for a piece picked up and placed between two pictures.
## emptyGrabs: the hand's own count, as a tap can be over before a picture.
## idleMaxS: the longest stretch of the round's time with no piece placed, from the start to the end. A player who is
## away starts anew.
## hints: each time the hand's hint comes on.
## The round: leftS, the round's time left; placedBySide, each board's placed pieces.
extends "res://scripts/stats/round_count.gd"

const PartyAlone := preload("res://scripts/party/party_alone.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")


## One player's hand, and what was seen of it at the last picture.
class Seen extends RefCounted:
	var number: int
	var board: Board
	var hand: Hand
	var held := -1
	var happenings := 0
	var empty_seen := 0
	var hinted := false
	var picked_s := 0.0
	## Since when no piece was placed.
	var since_s := 0.0
	var idle_s := 0.0
	var picked := 0
	var placed := 0
	var wrong := 0
	var empty := 0
	var hints := 0
	var place_s: Array[float] = []
	var wrong_dist: Array[float] = []
	var wrong_deg: Array[float] = []


## The match of a hosted party, or the round of "Play here"; kept, so that both can be read after they are over.
var _match: Match
var _round: Round
var _seen: Array[Seen] = []
var _left_s := 0.0


func step(host: PartyHost, _delta_ms: int) -> void:
	var game_match: Match = host.shape.game_match if host.shape != null else null
	if game_match != null:
		if game_match != _match:
			_watch_match(host, game_match)
	elif host is PartyAlone:
		var round := _round_of(host as PartyAlone)
		if round != null and round != _round:
			_watch_round(host, round)
	_read()


func finish(_host: PartyHost) -> void:
	if _match == null and _round == null:
		return
	_read()
	for seen in _seen:
		each[seen.number] = _values(seen)
	var placed: Array[int] = []
	var boards: Array[Board] = []
	if _match != null:
		boards = _match.boards
	else:
		boards.append(_round.board)
	for board in boards:
		placed.append(board.placed_count())
	round_values = {"leftS": snappedf(_left_s, 0.01), "placedBySide": placed}


## Null while no Shape Race of "Play here" is on the screen.
func _round_of(host: PartyAlone) -> Round:
	if not is_instance_valid(host.shape_scene):
		return null
	var game: Variant = host.shape_scene.get("game")
	if game is Round:
		return game
	return null


# The match's players are the party's, in its order.
func _watch_match(host: PartyHost, game_match: Match) -> void:
	_match = game_match
	_seen.clear()
	var players := host.party.players
	for i in mini(players.size(), game_match.player_count()):
		_watch(players[i].number, game_match.board_of(i), game_match.hand_of(i))


func _watch_round(host: PartyHost, round: Round) -> void:
	_round = round
	_seen.clear()
	_watch(host.party.players[0].number, round.board, round.board.hands[0])


func _watch(number: int, board: Board, hand: Hand) -> void:
	var seen := Seen.new()
	seen.number = number
	seen.board = board
	seen.hand = hand
	seen.happenings = hand.happenings
	seen.empty_seen = hand.empty_grabs
	_seen.append(seen)


# Every picture: a few comparisons for each hand, and a number added when something happened.
func _read() -> void:
	if _match == null and _round == null:
		return
	var now := _match.elapsed_s if _match != null else _round.elapsed_s
	_left_s = _match.time_left_s if _match != null else _round.time_left_s
	for seen in _seen:
		_read_hand(seen, now)


func _read_hand(seen: Seen, now: float) -> void:
	var hand := seen.hand
	seen.idle_s = maxf(seen.idle_s, now - seen.since_s)
	if hand.away:
		seen.since_s = now
	if hand.happenings != seen.happenings:
		seen.happenings = hand.happenings
		_happened(seen, now)
	if hand.held >= 0 and hand.held != seen.held:
		seen.picked += 1
		seen.picked_s = now
	seen.held = hand.held
	seen.empty += hand.empty_grabs - seen.empty_seen
	seen.empty_seen = hand.empty_grabs
	var hinted := hand.hint_slot >= 0
	if hinted and not seen.hinted:
		seen.hints += 1
	seen.hinted = hinted


# The piece that was in the hand is out of it. One never seen there was picked up since the last picture.
func _happened(seen: Seen, now: float) -> void:
	var piece := seen.held
	seen.held = -1
	if piece < 0:
		seen.picked += 1
	if seen.hand.last == Hand.Happening.PLACED:
		seen.placed += 1
		seen.since_s = now
		if piece >= 0:
			seen.place_s.append(now - seen.picked_s)
	elif seen.hand.last == Hand.Happening.WRONG:
		seen.wrong += 1
		if piece >= 0:
			_measure(seen, piece)


func _measure(seen: Seen, piece: int) -> void:
	var board := seen.board
	var slot := board.nearest_free_slot(piece)
	if slot < 0:
		return
	var outline := board.puzzle.pieces[piece].outline
	var lie := board.lies[piece]
	seen.wrong_dist.append(lie.pos.distance_to(board.target_at(slot)) / (2.0 * outline.radius))
	seen.wrong_deg.append(
		Outline.angle_error_deg(lie.angle_deg, board.twins.angle(piece, slot), outline.symmetry_deg()))


func _values(seen: Seen) -> Dictionary:
	var out := {
		"picked": seen.picked, "placed": seen.placed, "wrong": seen.wrong, "emptyGrabs": seen.empty,
		"idleMaxS": snappedf(seen.idle_s, 0.01), "hints": seen.hints,
	}
	if not seen.wrong_dist.is_empty():
		out["wrongDist"] = snappedf(_mean(seen.wrong_dist), 0.01)
		out["wrongDistMax"] = snappedf(seen.wrong_dist.max(), 0.01)
		out["wrongDeg"] = snappedf(_mean(seen.wrong_deg), 0.1)
		out["wrongDegMax"] = snappedf(seen.wrong_deg.max(), 0.1)
	if not seen.place_s.is_empty():
		out["placeS"] = snappedf(_median(seen.place_s), 0.01)
		out["placeMaxS"] = snappedf(seen.place_s.max(), 0.01)
	return out


static func _mean(values: Array[float]) -> float:
	var sum := 0.0
	for value in values:
		sum += value
	return sum / values.size()


static func _median(values: Array[float]) -> float:
	var sorted := values.duplicate()
	sorted.sort()
	var middle := sorted.size() >> 1
	return sorted[middle] if sorted.size() % 2 == 1 else (sorted[middle - 1] + sorted[middle]) / 2.0
