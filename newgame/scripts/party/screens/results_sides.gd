## Under the title of a Shape Race between teams: a half for each side with its word, its count and its players, the
## winning half on the chosen fill; one team has one half. It writes only when it is shown a result.
extends Control

const Style := preload("res://scripts/style.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Row := preload("res://scripts/party/screens/results_row.gd")
const Party := preload("res://scripts/party/party.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Result := preload("res://scripts/party/party_result.gd")
const SideResult := preload("res://scripts/party/party_side_result.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")

const SIDE_WORDS: Array[String] = ["Left", "Right"]
const SIDE_WINS: Array[String] = ["Left wins!", "Right wins!"]
const DRAW_WORDS := "Draw!"
const DID_WORDS := "You did it!"
## A half keeps room for this many rows, so that one player's row is no larger than four.
const ROWS_LEAST := 4
## As shares of the safe height: the line with the side's word and count, their text, and the room inside a half.
const HEAD_HIGH := 0.09
const WORD_TEXT := 0.05
const COUNT_TEXT := 0.07
const PAD := 0.01

## Changes made to what is on screen.
var writes: int:
	get:
		var sum := _writes
		for half in _rows:
			for row: Row in half:
				sum += row.writes
		return sum

var _writes := 0
var _halves: Array[Panel] = []
var _words: Array[Label] = []
var _counts: Array[Label] = []
## The rows of each half, made as they are first needed.
var _rows: Array[Array] = []
## Halves shown, and the rows of the fuller one.
var _shown := 0
var _filled := 0
var _winner := Result.DRAW


func _init() -> void:
	name = "Sides"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for i in SIDE_WORDS.size():
		var half := Panel.new()
		half.name = "Half%d" % i
		half.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(half)
		_halves.append(half)
		_words.append(_line(half, "SideWord%d" % i))
		_counts.append(_line(half, "Count%d" % i))
		_rows.append([])


## The line over the halves; "" for one team that did not finish.
static func title_of(result: Result) -> String:
	if result.teams == Result.Teams.TOGETHER:
		return DID_WORDS if result.finished else ""
	return DRAW_WORDS if result.winner == Result.DRAW else SIDE_WINS[result.winner]


func show_result(result: Result, party: Party) -> void:
	visible = true
	_shown = mini(result.sides.size(), _halves.size())
	_filled = 0
	_winner = result.winner if result.teams == Result.Teams.SIDES else Result.DRAW
	var counted := result as SideResult
	for i in _halves.size():
		_halves[i].visible = i < _shown
		if i >= _shown:
			continue
		_write(_words[i], SIDE_WORDS[i] if result.teams == Result.Teams.SIDES else "")
		var count := ""
		if counted != null and counted.pieces > 0 and i < counted.placed.size():
			count = "%d/%d" % [counted.placed[i], counted.pieces]
		_write(_counts[i], count)
		_show_players(i, result.sides[i], party)


## The letters of every line that can stand over the halves.
static func words_of_all() -> String:
	return "".join(SIDE_WINS) + DRAW_WORDS + DID_WORDS


## A row of a half `wide`, with `room_high` for the half at most and `filled` rows in the fuller one.
static func row_size(wide: float, room_high: float, high: float, filled: int) -> Vector2:
	var pad := high * PAD
	return Vector2(wide - pad * 2.0, (room_high - high * HEAD_HIGH - pad) / maxi(ROWS_LEAST, filled))


## Lays the halves out, each `wide` and with `room_high` for them at most, and returns the size they take.
func lay_out(wide: float, room_high: float, high: float) -> Vector2:
	var pad := high * PAD
	var head := high * HEAD_HIGH
	var row := row_size(wide, room_high, high, _filled)
	var half := Vector2(wide, head + row.y * _filled + pad)
	for i in _shown:
		_halves[i].position = Vector2((wide + pad) * i, 0.0)
		_halves[i].size = half
		var won := i == _winner
		_halves[i].add_theme_stylebox_override("panel",
			Parts.box(Parts.CHOSEN_FILL if won else Style.CARD, Style.INK, Parts.edge_px(high), high))
		_lay_head(i, Vector2(wide, head), high)
		for at in _rows[i].size():
			var line: Row = _rows[i][at]
			line.position = Vector2(pad, head + row.y * at)
			line.lay_out(row, high)
	size = Vector2(wide * _shown + pad * (_shown - 1), half.y)
	return size


func settle() -> void:
	for half in _rows:
		for row: Row in half:
			row.settle()


# A side's word at the left and its count at the right; one team's count stands in the middle.
func _lay_head(at: int, head: Vector2, high: float) -> void:
	var word := _words[at]
	var count := _counts[at]
	var both := word.text != ""
	var wide := head.x / 2.0 if both else head.x
	for line: Label in [word, count]:
		var px := int(high * (WORD_TEXT if line == word else COUNT_TEXT))
		line.add_theme_font_size_override("font_size", px)
		var tall := ceilf(line.get_theme_font("font").get_height(px))
		line.position = Vector2(head.x - wide if line == count else 0.0, floorf((head.y - tall) / 2.0))
		line.size = Vector2(wide, tall)


func _show_players(at: int, side: PackedInt32Array, party: Party) -> void:
	var rows := _rows[at]
	var used := 0
	for number in side:
		var player: Player = party.player(number)
		# Who has left the party has no row.
		if player == null:
			continue
		if used == rows.size():
			var made := Row.new("%d_%d" % [at, used], false)
			_halves[at].add_child(made)
			rows.append(made)
		var line: Row = rows[used]
		var gain := "+%d" % party.gains[number] if party.gains.has(number) else ""
		line.show_row("", Heads.for_look(player.look), player.name, gain)
		used += 1
	_filled = maxi(_filled, used)


func _line(half: Panel, node_name: String) -> Label:
	var line := Parts.line(node_name, "")
	line.visible = false
	half.add_child(line)
	return line


func _write(line: Label, words: String) -> void:
	if line.text == words:
		return
	line.text = words
	line.visible = words != ""
	_writes += 1
