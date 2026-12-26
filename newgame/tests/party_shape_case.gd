## Base of the host's Shape Race tests: the game by itself, with a server that only notes the hands it is told, and
## phones that are numbers at seats of the same number. A picture here is 100 ms, six steps of the match.
extends "res://tests/case.gd"

const ShapeGame := preload("res://scripts/party/party_shape_game.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Points := preload("res://scripts/party/party_points.gd")
const Rewards := preload("res://scripts/party/party_rewards.gd")
const Result := preload("res://scripts/party/party_result.gd")
const SideResult := preload("res://scripts/party/party_side_result.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const SetupFile := preload("res://scripts/party/party_setup_file.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")
const HostServer := preload("res://scripts/join/host_server.gd")
const Message := preload("res://scripts/join/message.gd")
const HandInput := preload("res://scripts/join/hand_input.gd")

const PICTURE_MS := 100
## Far past what a search takes, so that one that hangs fails.
const MOST_WAITS := 2000
## Pictures of the 3-2-1 of 3 s.
const COUNT_PICTURES := 30
## More pictures than the longest ending takes.
const END_PICTURES := 70


## Notes the hands instead of sending them.
class Recorder extends HostServer:
	var hands: Dictionary[int, Message] = {}

	func send_hand(seat: int, message: Message) -> bool:
		var copy := Message.hand()
		copy.phase = message.phase
		copy.holding = message.holding
		copy.side = message.side
		copy.rgb = message.rgb
		copy.heavy = message.heavy
		hands[seat] = copy
		return true


var server: Recorder
var game: ShapeGame
var players: Array[Player] = []
var _seq := 0


func unmount() -> void:
	if game != null:
		game.stop()
		game.drop_ahead()
	if server != null:
		server.free()
	super()


## A game with `count` players at seats 1, 2, 3 on these sides, not yet started.
func make(count: int, sides: Array[int] = []) -> void:
	server = Recorder.new()
	game = ShapeGame.new()
	game.open(server)
	players.clear()
	for i in count:
		var player := Player.new()
		player.number = i + 1
		player.seat = i + 1
		player.here = true
		players.append(player)
		game.came(i + 1, i + 1)
	game.sides = PackedInt32Array(sides)


## Starts and waits for the search, so that the match is there with its whole count still to run.
func start_and_wait(game_seed := 5) -> Match:
	if not game.start(players, game_seed):
		check(false, "started")
		return null
	for i in MOST_WAITS:
		if game.game_match != null:
			break
		OS.delay_msec(5)
		game.step(0, 0.0)
	check(game.game_match != null, "the match is there")
	return game.game_match


## Past the 3-2-1, so that the clock runs.
func play(game_seed := 5) -> Match:
	var out := start_and_wait(game_seed)
	pictures(COUNT_PICTURES)
	return out


func pictures(count: int) -> void:
	for i in count:
		game.step(PICTURE_MS, PICTURE_MS / 1000.0)


## One message of a phone's hand: the stick, the held buttons and the count of taps.
func say(seat: int, x := 0.0, y := 0.0, held := 0, taps := 0) -> void:
	_seq += 1
	game.input(seat, Message.input(_seq, x, y, HandInput.pack(held, taps)))


## The first `count` pieces of a side sit in their targets.
func fill(of_match: Match, side: int, count: int) -> void:
	var board := of_match.boards[side]
	for i in count:
		board.lies[i].state = Lie.State.LOCKED
		board.lies[i].slot = i
		board.lies[i].pos = board.target_at(i)
