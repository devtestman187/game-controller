## The Shape Race's moments for the hosts: it reads the match, or a lone player's round, every picture and tells the
## player of the lines (hosts_talk.gd) what happens. It only reads, so a match is the same with and without it. It may
## be asked any number of times in one picture: nothing is told twice. Its time is the round's, which stands still in
## the count and in a pause. With one board nothing is said of Left and Right. It never says where a piece goes.
extends RefCounted

const Talk := preload("res://scripts/sound/hosts_talk.gd")
const Moment := preload("res://scripts/sound/hosts_moment.gd")
const Line := preload("res://scripts/sound/hosts_line.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Board := preload("res://scripts/shape/shape_board.gd")
const Hand := preload("res://scripts/shape/shape_hand.gd")
const Words := preload("res://scripts/party/screens/hosts_shape_words.gd")
const Sides := preload("res://scripts/party/screens/hosts_shape_sides.gd")
const Long := preload("res://scripts/party/screens/hosts_shape_long.gd")

## "It fits!" for the first piece, then for every FITS_EVERY-th, never twice within FITS_QUIET_S.
const FITS_EVERY := 4
const FITS_QUIET_S := 8.0
const NICE_EVERY_S := 20.0
const TWO_WITHIN_S := 1.0
const TEN_S := 10.0
## Nothing lesser is told this long before "Ten more seconds.", and this long after a board has one piece left, so
## that those two and the ending are on time.
const LANE_S := 3.0
const HUSH_S := 8.0
## Float slack for sums of picture times.
const SLACK_S := 0.001
const NEVER := -1000.0


## One player's hand on its board, and what of it has been read already.
class Player:
	var board: Board
	var side := 0
	var hand: Hand
	var long: Long
	var seen := 0
	var placed_s := NEVER

	func _init(talk: Talk, on: Board, its_hand: Hand, color: int) -> void:
		board = on
		hand = its_hand
		seen = hand.happenings
		long = Long.new(talk, board, hand, color)


var _talk: Talk
## The match or the lone round being read, and what of it is read each picture.
var _source: RefCounted
var _boards: Array[Board] = []
var _players: Array[Player] = []
var _sides: Sides
var _elapsed_s := 0.0
## By board: the pieces read as placed.
var _placed := PackedInt32Array()
var _since_fits := 0
var _fits_s := NEVER
var _nice_s := NEVER
var _half_said := false
var _one_left_s := NEVER
var _ten_said := false
var _ended := false


func _init(talk: Talk) -> void:
	_talk = talk


## The names of all the Shape Race's recordings but the pictures', which are asked for as their round opens.
static func slugs() -> Array[String]:
	return Words.slugs()


## One picture of a match. `colors`: the players' color numbers in the match's order.
func picture(game_match: Match, colors: Array[int]) -> void:
	if game_match != _source:
		var players: Array[Player] = []
		for i in colors.size():
			var player := Player.new(_talk, game_match.board_of(i), game_match.hand_of(i), colors[i])
			player.side = game_match.boards.find(player.board)
			players.append(player)
		_take_up(game_match, game_match.boards, players)
		_open(game_match.elapsed_s, game_match.phase == Match.Phase.OVER, game_match.time_left_s)
	_elapsed_s = game_match.elapsed_s
	if _talk.is_held():
		return
	if game_match.phase != Match.Phase.OVER:
		_follow(game_match.time_left_s)
	elif not _ended:
		_ended = true
		if game_match.why == Match.Why.FULL_BOARD:
			_tell_picture(game_match.winner)
		elif game_match.why == Match.Why.TIME_UP:
			_tell_time_up()


## One picture of the round of a player alone.
func picture_alone(round_: Round, color: int) -> void:
	if round_ != _source:
		var player := Player.new(_talk, round_.board, round_.board.hands[0], color)
		_take_up(round_, [round_.board] as Array[Board], [player] as Array[Player])
		_open(round_.elapsed_s, round_.phase != Round.Phase.PLAYING, round_.time_left_s)
	_elapsed_s = round_.elapsed_s
	if _talk.is_held():
		return
	if round_.phase == Round.Phase.PLAYING:
		_follow(round_.time_left_s)
	elif not _ended:
		_ended = true
		if round_.phase == Round.Phase.FINISHED:
			_tell_picture(0)
		else:
			_tell_time_up()


## No Shape Race is on the screen: what is still being said of it stops.
func leave() -> void:
	if _source != null:
		_source = null
		_talk.forget()


func _take_up(source: RefCounted, boards: Array[Board], players: Array[Player]) -> void:
	_talk.new_game()
	_source = source
	_boards = boards
	_players = players
	_sides = Sides.new(_talk, boards)
	_placed.resize(boards.size())
	for side in boards.size():
		_placed[side] = boards[side].placed_order.size()
	_since_fits = 0
	_fits_s = NEVER
	_nice_s = NEVER
	_half_said = false
	_one_left_s = NEVER
	_talk.load_ahead([Words.name_line(boards[0].puzzle.id)] as Array[String])


# A round come upon late has had its opening, and maybe its ten seconds and its end.
func _open(elapsed_s: float, over: bool, time_left_s: float) -> void:
	_elapsed_s = elapsed_s
	_ended = over
	_ten_said = time_left_s <= TEN_S
	if elapsed_s <= 0.0 and not over:
		_talk.say(Moment.new(Line.new(Words.READY), Moment.Rank.MUST))


# Told from the most important to the least: the first told starts at once where nobody is talking.
func _follow(time_left_s: float) -> void:
	_follow_ten(time_left_s)
	var placed_now := _follow_progress()
	var hushed := _elapsed_s - _one_left_s < HUSH_S or (time_left_s > TEN_S and time_left_s <= TEN_S + LANE_S)
	var wrong := false
	var pair := false
	for player in _players:
		if player.hand.happenings == player.seen:
			continue
		player.seen = player.hand.happenings
		if player.hand.last == Hand.Happening.WRONG:
			wrong = true
		elif player.hand.last == Hand.Happening.PLACED:
			pair = _placed_by(player) or pair
	_since_fits += placed_now
	_sides.follow(_elapsed_s, hushed)
	if hushed:
		return
	if pair:
		_tell_patient(Moment.new(Line.new(Words.TWO)))
	elif placed_now > 0:
		_tell_fits()
	if wrong:
		_tell_nice_try()
	for player in _players:
		player.long.follow()


func _follow_ten(time_left_s: float) -> void:
	if not _ten_said and time_left_s <= TEN_S:
		_ten_said = true
		_talk.say(Moment.new(Line.new(Words.TEN), Moment.Rank.MUST))


# How many pieces were placed since the last picture; half done and one to go are told here, each once.
func _follow_progress() -> int:
	var placed_now := 0
	for side in _boards.size():
		var pieces := _boards[side].lies.size()
		var count := _boards[side].placed_order.size()
		var before := _placed[side]
		_placed[side] = count
		placed_now += count - before
		if count == before or count >= pieces:
			continue
		if count == pieces - 1 and _one_left_s == NEVER:
			_one_left_s = _elapsed_s
			_half_said = true
			_tell_board(Words.ONE_LEFT, func() -> bool: return _boards[side].placed_order.size() == pieces - 1)
		elif count >= ceili(pieces / 2.0) and not _half_said:
			_half_said = true
			_tell_board(Words.HALF, _still_half)
	return placed_now


func _tell_board(words: String, still: Callable) -> void:
	var moment := Moment.new(Line.new(words), Moment.Rank.NEWS)
	moment.still = still
	_tell_patient(moment)


# Waits up to 3 s for its turn, counted from when nobody talks.
func _tell_patient(moment: Moment) -> void:
	moment.late_s = Moment.STILL_TRUE_LATE_S
	moment.patient = true
	_talk.say(moment)


# Half is news while no board has more than one piece beyond it.
func _still_half() -> bool:
	return _boards.all(func(board: Board) -> bool:
		return board.placed_order.size() <= ceili(board.lies.size() / 2.0) + 1)


# Whether another player of the same board placed a piece just before: the two are then used up.
func _placed_by(player: Player) -> bool:
	player.placed_s = _elapsed_s
	for other in _players:
		if other != player and other.side == player.side and _elapsed_s - other.placed_s <= TWO_WITHIN_S + SLACK_S:
			other.placed_s = NEVER
			player.placed_s = NEVER
			return true
	return false


func _tell_fits() -> void:
	var due := _fits_s == NEVER or _since_fits >= FITS_EVERY
	if not due or _elapsed_s - _fits_s < FITS_QUIET_S - SLACK_S:
		return
	var moment := Moment.new(Line.new(Words.FITS))
	moment.said = func() -> void:
		_fits_s = _elapsed_s
		_since_fits = 0
	_talk.say(moment)


func _tell_nice_try() -> void:
	if _elapsed_s - _nice_s < NICE_EVERY_S:
		return
	var moment := Moment.new(Line.new(Words.NICE_TRY))
	moment.said = func() -> void: _nice_s = _elapsed_s
	_talk.say(moment)


# "They did it!", what it is, and who won it. Two boards full at once name no winner.
func _tell_picture(winner: int) -> void:
	var puzzle := _boards[0].puzzle.id
	var closing := Words.WINS % Words.SIDES[winner] if _boards.size() == 2 and winner >= 0 else Words.EVERYBODY
	var moment := Moment.new(Line.new(Words.DID_IT), Moment.Rank.WIN)
	moment.reply = func() -> Line: return Line.new(Words.name_line(puzzle))
	moment.then = func() -> Line: return Line.new(closing)
	moment.late_s = Moment.ENDING_LATE_S
	_talk.say(moment)


func _tell_time_up() -> void:
	var moment := Moment.new(Line.new(Words.EVERYBODY), Moment.Rank.MUST)
	moment.late_s = Moment.ENDING_LATE_S
	_talk.say(moment)
