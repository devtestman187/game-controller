## The big screen's picture of a match: one camera, light and sky, and one or two board nodes at the places and scale
## of the big layout, with each player's toy and each board's signs on them. It reads the match and never changes it.
## One unit of the world is one field unit, and a screen point is its world point times the layout's scale.
extends Node3D

const Match := preload("res://scripts/shape/shape_match.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const HandLook := preload("res://scripts/shape/shape_hand_look.gd")
const HandMarks := preload("res://scripts/shape/shape_hand_marks.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Light := preload("res://scripts/speed_view.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Rings := preload("res://scripts/shape/worker_rings.gd")
const Toy := preload("res://scripts/shape/worker_toy.gd")
const Stance := preload("res://scripts/shape/worker_stance.gd")


## One board's players in seat order, and what its rings and signs are shown with: filled anew each picture.
class Team:
	var players := PackedInt32Array()
	var inks := PackedColorArray()
	## The field y no toy passes: the words' lower edge, or nothing.
	var ceiling := -INF
	var toys: Array[Toy] = []
	var shown: Array[bool] = []
	var covered: Array[Rect2] = []
	var sizes := PackedFloat64Array()


var camera: Camera3D
var boards: Array[BoardNode] = []
## By player.
var hands: Array[HandLook] = []
## By board.
var marks: Array[HandMarks] = []
var rings: Array[Rings] = []

var _light := Light.new()
var _kit := Kit.new()
var _flat := HandLook.unlit(_kit)
## By player: the board they are on.
var _side_of := PackedInt32Array()
## By board.
var _sides: Array[Team] = []
## The match whose boards the toys were last given as their room.
var _roomed: Match
var _ended := false
## The pictures' time, which the shelves' pieces grow and shrink by.
var _time_s := 0.0


func _init(shadows: bool = true) -> void:
	camera = View.stand_light(_light, self, shadows)


func _ready() -> void:
	camera.make_current()


## The steps that build the picture of this match, so that a page can spread them; the nodes are there at once, their
## meshes with the steps.
func plan(game_match: Match, layout: Big, view_size: Vector2, looks: Array[PlayerLook]) -> Array[Step]:
	_clear()
	_seat(game_match, looks.size())
	_place(game_match, layout, view_size)
	for side in boards.size():
		var colors: Array[Color] = []
		for player in _sides[side].players:
			colors.append(looks[player].ink())
		_sides[side].inks = PackedColorArray(colors)
		var signs := HandMarks.new(colors, _flat)
		boards[side].add_child(signs)
		marks.append(signs)
	var first := game_match.boards[0]
	var others: Array[BoardNode] = boards.slice(1)
	var other_marks: Array[HandMarks] = marks.slice(1)
	var out := boards[0].steps(first.puzzle, first.frames, others)
	out.append_array(marks[0].steps(first.puzzle, other_marks))
	for player in looks.size():
		var look := HandLook.new(_kit, _flat)
		boards[_side_of[player]].add_child(look)
		hands.append(look)
		out.append_array(look.steps(looks[player]))
	for side in boards.size():
		out.append(Step.new("toy rings", rings[side].fill.bind(_sides[side].players.size())))
	return out


func build(game_match: Match, layout: Big, view_size: Vector2, looks: Array[PlayerLook]) -> void:
	for step in plan(game_match, layout, view_size, looks):
		step.run.call()


## Once the match is over: the toys of the winning side cheer and the others clap; after a draw all clap.
func end(winner_side: int) -> void:
	_ended = true
	for player in hands.size():
		if _side_of[player] == winner_side:
			hands[player].toy.cheer()
		else:
			hands[player].toy.clap()


## Once each picture, after the steps have run.
func show_match(game_match: Match, delta_s: float) -> void:
	var playing := game_match.phase == Match.Phase.PLAYING
	if game_match != _roomed:
		_roomed = game_match
		_give_rooms()
	for side in boards.size():
		boards[side].show_lies(game_match.boards[side], playing)
	for player in hands.size():
		_show_hand(game_match, player, delta_s)
	_time_s += delta_s
	for side in boards.size():
		var of_side := _sides[side]
		# No inks, no frames: nobody takes a piece after the match.
		boards[side].show_shelf(game_match.boards[side], of_side.inks if playing else PackedColorArray(), _time_s)
		of_side.covered.clear()
		for seat in of_side.players.size():
			var look := hands[of_side.players[seat]]
			of_side.shown[seat] = look.visible
			of_side.sizes[seat] = look.toy.piece_scale
			if look.visible:
				look.toy.add_covers(of_side.covered)
		rings[side].follow(of_side.toys, of_side.shown)
		marks[side].show_board(game_match.boards[side], delta_s, playing, of_side.covered, of_side.sizes)


## Tells each toy, there since the steps have run, the board and shelf it has for the whole match.
func _give_rooms() -> void:
	for side in boards.size():
		var frames := _roomed.boards[side].frames
		var of_side := _sides[side]
		of_side.toys.clear()
		for player in of_side.players:
			var toy := hands[player].toy
			toy.board = frames.board_frame
			toy.room = frames.board_frame.merge(frames.tray_frame)
			toy.ceiling = of_side.ceiling
			of_side.toys.append(toy)
		of_side.shown.resize(of_side.players.size())
		of_side.sizes.resize(of_side.players.size())


## The player's toy and the piece it holds. When the celebration shows its own picture in the flat pieces' place, the
## toys of that board go on in its emptied shelf: nothing stands in front of the model.
func _show_hand(game_match: Match, player: int, delta_s: float) -> void:
	var side := _side_of[player]
	var board := game_match.boards[side]
	var hand := game_match.hand_of(player)
	var look := hands[player]
	look.visible = game_match.phase == Match.Phase.PLAYING or _ended
	if not look.visible:
		return
	var players := _sides[side].players
	var others := PackedVector2Array()
	for other in players:
		if other != player and hands[other].visible and hands[other].toy.visible:
			others.append(hands[other].toy.spot())
	look.toy.others = others
	if not boards[side].pieces[0].visible:
		look.toy.stand_at(_tray_spot(board.frames.tray_frame, look.toy.room, players.find(player), players.size()))
	var outline := PackedVector2Array()
	if hand.held >= 0:
		outline = Marks.corners_of(board, hand.held, View.HELD_SIZE)
	look.pose(hand, outline, delta_s)
	if _ended:
		look.dot.visible = false
	if hand.held >= 0:
		boards[side].lift(hand.held, look.toy.piece_scale, look.toy.shadow_offset)


## The feet of toy `index` of `count` around the middle of a shelf: side by side, or in rows where the shelf is narrow
## and high enough for them. A group wider than its shelf keeps inside the room.
static func _tray_spot(tray: Rect2, room: Rect2, index: int, count: int) -> Vector2:
	var wide := 2.0 * Stance.HALF_WIDE
	var rows_fit := maxi(floori(tray.size.y / Stance.TALL), 1)
	var across := maxi(clampi(floori(tray.size.x / wide), 1, count), ceili(count / float(rows_fit)))
	var down := ceili(count / float(across))
	var column := index % across - (across - 1) / 2.0
	var row := floori(index / float(across)) - (down - 1) / 2.0
	var step := maxf(tray.size.x / across, wide)
	var group := across * step / 2.0
	var middle := clampf(tray.get_center().x, room.position.x + group, maxf(room.position.x + group, room.end.x - group))
	return Vector2(middle + column * step, tray.get_center().y + row * Stance.TALL + (Stance.TALL - Stance.BELOW) / 2.0)


func _clear() -> void:
	for node in boards:
		remove_child(node)
		node.queue_free()
	boards.clear()
	hands.clear()
	marks.clear()
	rings.clear()
	_sides.clear()
	_roomed = null
	_ended = false


func _seat(game_match: Match, players: int) -> void:
	_side_of.resize(players)
	for side in game_match.boards.size():
		_sides.append(Team.new())
		for player in players:
			if game_match.board_of(player) == game_match.boards[side]:
				_sides[side].players.append(player)
				_side_of[player] = side


## The boards' nodes and the camera: straight down, the screen's height in world units as the scale says.
func _place(game_match: Match, layout: Big, view_size: Vector2) -> void:
	var sides := game_match.boards.size()
	var scale_px := layout.px_per_unit
	camera.size = view_size.y / scale_px
	camera.position = BoardNode.world_at(view_size / 2.0 / scale_px, View.CAMERA_HEIGHT)
	for side in sides:
		var node := BoardNode.new(_kit)
		node.position = BoardNode.world_at(layout.origins[side] / scale_px)
		add_child(node)
		boards.append(node)
		rings.append(Rings.new())
		node.add_child(rings[side])
		# The words over a board end here in its field units; a layout without words keeps the toys off none.
		if not layout.words.is_empty():
			_sides[side].ceiling = (layout.words[side].end.y - layout.origins[side].y) / scale_px
