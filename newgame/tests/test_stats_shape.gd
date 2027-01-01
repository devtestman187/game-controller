## The Shape Race's numbers in a party's record: a real host holding a real match, and a real round of "Play here",
## both played by hand. Steps are 1/16 s, which adds up exactly. Piece 0 is a rectangle of 6 by 8, so twice its
## radius is 10; its target is at (26, 33) in the field, piece 1's at (38, 33).
extends "res://tests/party_case.gd"

const PartyHost := preload("res://scripts/party/party_host.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const RecordRound := preload("res://scripts/stats/record_round.gd")
const ShapeCount := preload("res://scripts/stats/shape_count.gd")

const STEP_S := 0.0625
const AT_0 := Vector2(26, 33)
const AT_1 := Vector2(38, 33)
## Where a piece waits to be picked up, and where the others lie out of the way.
const WAITING := Vector2(30, 70)
const ASIDE := Vector2(85, 75)
const NOWHERE := Vector2(22, 18)


## Stands in for the Shape Race's scene, of which the recorder reads the round.
class Scene extends Node:
	var game: Round


var _host: PartyHost
var _server: HostServer
var _count: ShapeCount
var _match: Match
var _round: Round


func _puzzle() -> Puzzle:
	var list := PackedStringArray()
	for i in 6:
		list.append('{"id": "p%d", "shape": {"rect": [%d, 8]}, "color": "red", "at": [%d, 20], "rotated": true}'
			% [i, 6 + 2 * i, 10 + 12 * i])
	var loader := Loader.new()
	var puzzle := loader.parse('{"id": "t", "name": "t", "level": "hard", "pieces": [%s]}' % ", ".join(list), "t")
	eq(loader.error, "", "test puzzle")
	return puzzle


func _tuning() -> Tuning:
	var tuning := Tuning.new()
	tuning.clock_s = 120.0
	return tuning


## A real host in a Shape Race party with a match of these sides, and a counter that has seen its first picture.
func _mount(side_of: Array[int]) -> void:
	_server = HostServer.new()
	_host = PartyHost.new(_server, RandomNumberGenerator.new())
	_host.save_path = run_path("stats_shape_party.json")
	_host.open_party()
	var numbers := PackedInt32Array()
	for i in side_of.size():
		_host.party.join(i + 1, i + 1)
		numbers.append(i + 1)
	_match = Match.new(_puzzle(), 7, PackedInt32Array(side_of), _tuning())
	_round = null
	_host.shape.game_match = _match
	for board in _match.boards:
		_clear(board)
	_count = ShapeCount.new()
	_count.begin(_host, numbers)
	_wait(1)


func _clear(board: Board) -> void:
	for lie in board.lies:
		lie.pos = ASIDE


func _drop_all() -> void:
	_host.free()
	_server.free()


## One step of the rules; `grabbing` is the player who has Grab down, or -1.
func _rules(grabbing: int = -1) -> void:
	if _round != null:
		var one := Controls.new()
		one.grab = grabbing == 0
		_round.step(STEP_S, one)
		return
	var controls: Array[Controls] = []
	for i in _match.player_count():
		controls.append(Controls.new())
		controls[i].grab = grabbing == i
	_match.step(STEP_S, controls)


func _wait(steps: int, grabbing: int = -1) -> void:
	for i in steps:
		_rules(grabbing)
		_count.step(_host, 63)


## A press of Grab and its release, a picture after each.
func _press(player: int) -> void:
	_wait(1, player)
	_wait(1)


func _board(player: int) -> Board:
	return _round.board if _round != null else _match.board_of(player)


func _take(player: int, piece: int) -> void:
	var board := _board(player)
	var hand := board.hands[0] if _round != null else _match.hand_of(player)
	board.lies[piece].pos = WAITING
	hand.pointer = WAITING
	_press(player)
	eq(hand.held, piece, "piece %d in hand" % piece)


## Lets the piece in hand go at this place, turned this far.
func _put(player: int, at: Vector2, angle_deg: float = 0.0) -> void:
	var board := _board(player)
	var hand := board.hands[0] if _round != null else _match.hand_of(player)
	board.lies[hand.held].pos = at
	board.lies[hand.held].angle_deg = angle_deg
	_press(player)


func _values(number: int) -> Dictionary:
	return _count.each.get(number, {})


func _check_values(number: int, want: Dictionary) -> void:
	var got := _values(number)
	for key: String in want:
		eq(got.get(key), want[key], "player %d %s" % [number, key])


func test_one_players_drops_times_and_the_round() -> void:
	_mount([0, 1])
	_match.hand_of(0).pointer = NOWHERE
	_press(0)
	_take(0, 0)
	_put(0, AT_0 + Vector2(0, 10), 30.0)
	_take(0, 0)
	_put(0, AT_0 + Vector2(0, 20), 90.0)
	_take(0, 0)
	_wait(14)
	_put(0, AT_0)
	_take(0, 1)
	_wait(30)
	_put(0, AT_1)
	_wait(40)
	_count.finish(_host)
	_check_values(1, {"picked": 4, "placed": 2, "wrong": 2, "wrongDist": 1.5, "wrongDistMax": 2.0, "wrongDeg": 60.0,
		"wrongDegMax": 90.0, "placeS": 1.5, "placeMaxS": 2.0, "emptyGrabs": 1, "idleMaxS": 2.56, "hints": 0})
	_check_values(2, {"picked": 0, "placed": 0, "wrong": 0, "emptyGrabs": 0, "idleMaxS": 6.44, "hints": 0})
	eq([_values(2).has("wrongDist"), _values(2).has("placeS")], [false, false], "nothing to take a mean of")
	eq(_count.round_values.get("leftS"), 113.56, "seconds left")
	eq(_count.round_values.get("placedBySide"), [2, 0], "placed by each side")
	_drop_all()


func test_two_on_a_side_count_their_own_hand_and_the_hint_once() -> void:
	_mount([0, 0])
	_take(0, 0)
	_take(1, 1)
	_put(0, AT_0)
	_put(1, AT_1 + Vector2(0, 30))
	_take(1, 2)
	# The hint shows after 10 s in hand, and stays.
	_wait(200)
	_count.finish(_host)
	_check_values(1, {"picked": 1, "placed": 1, "wrong": 0, "hints": 0})
	_check_values(2, {"picked": 2, "placed": 0, "wrong": 1, "hints": 1})
	eq(_count.round_values.get("placedBySide"), [1], "one board")
	_drop_all()


func test_a_piece_the_game_puts_down_is_no_wrong_drop() -> void:
	_mount([0, 1])
	_take(0, 0)
	_take(1, 0)
	var held := _match.board_of(0).lies[0]
	held.pos = AT_0 + Vector2(0, 10)
	_match.leave(0)
	_wait(1)
	eq([held.pos, _match.hand_of(0).held], [AT_0 + Vector2(0, 10), -1], "put down over the board")
	# A side that is wholly away stops the clock.
	_match.come_back(0)
	_match.board_of(1).lies[0].pos = AT_0 + Vector2(0, 10)
	_match.time_left_s = STEP_S
	_wait(2)
	eq(_match.phase, Match.Phase.OVER, "time is up")
	_count.finish(_host)
	_check_values(1, {"picked": 1, "wrong": 0, "placed": 0})
	_check_values(2, {"picked": 1, "wrong": 0, "placed": 0})
	eq(_count.round_values.get("leftS"), 0.0, "no time left")
	_drop_all()


## A host's slow picture holds several steps: a tap is down and up again before the recorder looks.
func test_taps_within_one_picture_are_not_lost() -> void:
	_mount([0])
	_match.hand_of(0).pointer = NOWHERE
	_rules(0)
	_rules()
	_count.step(_host, 125)
	_match.board_of(0).lies[0].pos = AT_0
	_match.board_of(0).lies[0].angle_deg = 0.0
	_match.hand_of(0).pointer = AT_0
	_rules(0)
	_rules()
	_rules(0)
	_count.step(_host, 188)
	_count.finish(_host)
	_check_values(1, {"emptyGrabs": 1, "picked": 1, "placed": 1})
	# Picked up and placed between two pictures: no time was seen, and none is made up.
	eq(_values(1).has("placeS"), false, "no time for it")
	_drop_all()


func test_the_recorder_holds_the_shape_races_numbers() -> void:
	_mount([0, 1])
	_host.party.set_length(3)
	_host.party.start()
	var kinds: Array[int] = [SHAPE, SHAPE, SHAPE]
	_host.party.kinds = kinds
	var round := RecordRound.new(_host, PackedInt32Array([1, 2]))
	_count = round.count as ShapeCount
	check(_count != null, "the Shape Race has its counter")
	if _count == null:
		_drop_all()
		return
	for i in 4:
		round.step(_host, 63)
	_match.board_of(1).lies[0].pos = WAITING
	_match.hand_of(1).pointer = WAITING
	_rules()
	_rules(1)
	round.step(_host, 63)
	var out := round.done(_host)
	eq(out.get("game"), "shape", "the game")
	eq(out.get("placedBySide"), [0, 0], "placed")
	eq(out.get("leftS"), 119.81, "seconds left")
	var each: Array = out.get("each", [{}, {}])
	var one: Dictionary = each[0]
	var two: Dictionary = each[1]
	eq([one.get("player"), one.get("picked"), two.get("player"), two.get("picked")], [1, 0, 2, 1], "picked")
	_drop_all()


func test_play_here_is_counted_from_the_scenes_round() -> void:
	_server = HostServer.new()
	var alone := PartyAlone.new(_server, RandomNumberGenerator.new())
	_host = alone
	alone.open_party()
	alone.party.join(1, 1)
	_match = null
	_round = Round.new(_puzzle(), RandomNumberGenerator.new(), null, _tuning())
	_clear(_round.board)
	var scene := Scene.new()
	scene.game = _round
	_count = ShapeCount.new()
	_count.begin(_host, PackedInt32Array([1]))
	# Before the puzzle is on screen there is nothing to read.
	_count.step(_host, 63)
	alone.set("shape_scene", scene)
	_wait(1)
	_take(0, 0)
	_wait(2)
	_put(0, AT_0)
	scene.free()
	# The scene is gone before the record is: what was seen stays.
	_count.step(_host, 63)
	_count.finish(_host)
	_check_values(1, {"picked": 1, "placed": 1, "wrong": 0, "placeS": 0.25})
	eq(_count.round_values.get("placedBySide"), [1], "one board")
	_drop_all()
