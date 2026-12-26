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
## By player: the board they are on. By board: its players, in seat order.
var _side_of := PackedInt32Array()
var _on_side: Array[PackedInt32Array] = []
## By board: its players' colors, in seat order.
var _inks: Array[PackedColorArray] = []
var _ended := false
## The pictures' time, which the shelves' pieces grow and shrink by.
var _time_s := 0.0


func _init(shadows: bool = true) -> void:
	camera = View.stand_light(_light, self, shadows)


func _ready() -> void:
	camera.make_current()


## The steps that build the picture of this match, so that a page can spread them; the nodes are there at once, their
## meshes with the steps. Without a layout each board is as playing alone, in its half of the screen.
func plan(game_match: Match, layout: Big, view_size: Vector2, looks: Array[PlayerLook]) -> Array[Step]:
	_clear()
	_place(game_match, layout, view_size)
	_seat(game_match, looks.size())
	for side in boards.size():
		var colors: Array[Color] = []
		for player in _on_side[side]:
			colors.append(looks[player].ink())
		_inks.append(PackedColorArray(colors))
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
		out.append(Step.new("toy rings", rings[side].fill.bind(_on_side[side].size())))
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
	for side in boards.size():
		boards[side].show_lies(game_match.boards[side])
	for player in hands.size():
		_show_hand(game_match, player, delta_s)
	_time_s += delta_s
	for side in boards.size():
		boards[side].show_shelf(game_match.boards[side], _inks[side][0], _time_s)
		var covered: Array[Rect2] = []
		var sizes := PackedFloat64Array()
		var toys: Array[Toy] = []
		var shown: Array[bool] = []
		for player in _on_side[side]:
			var look := hands[player]
			toys.append(look.toy)
			shown.append(look.visible)
			sizes.append(look.toy.piece_scale)
			if look.visible:
				covered.append_array(look.toy.covers())
		rings[side].follow(toys, shown)
		marks[side].show_board(game_match.boards[side], delta_s, playing, covered, sizes)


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
	look.toy.board = board.frames.board_frame
	look.toy.room = board.frames.board_frame.merge(board.frames.tray_frame)
	var others := PackedVector2Array()
	for other in _on_side[side]:
		if other != player and hands[other].visible and hands[other].toy.visible:
			others.append(hands[other].toy.spot())
	look.toy.others = others
	if not boards[side].pieces[0].visible:
		look.toy.stand_at(_tray_spot(board.frames.tray_frame, _on_side[side].find(player), _on_side[side].size()))
	var outline := PackedVector2Array()
	if hand.held >= 0:
		outline = Marks.corners_of(board, hand.held, View.HELD_SIZE)
	look.pose(hand, outline, delta_s)
	if _ended:
		look.dot.visible = false
	if hand.held >= 0:
		boards[side].lift(hand.held, look.toy.piece_scale, look.toy.shadow_offset)


## The feet of toy `index` of `count` side by side in the middle of a shelf.
static func _tray_spot(tray: Rect2, index: int, count: int) -> Vector2:
	var x := tray.position.x + tray.size.x * (index + 1) / (count + 1)
	return Vector2(x, tray.get_center().y + (Stance.TALL - Stance.BELOW) / 2.0)


func _clear() -> void:
	for node in boards:
		remove_child(node)
		node.queue_free()
	boards.clear()
	hands.clear()
	marks.clear()
	rings.clear()
	_inks.clear()
	_ended = false


func _seat(game_match: Match, players: int) -> void:
	_side_of.resize(players)
	_on_side.clear()
	for side in boards.size():
		var of_side := PackedInt32Array()
		for player in players:
			if game_match.board_of(player) == game_match.boards[side]:
				of_side.append(player)
				_side_of[player] = side
		_on_side.append(of_side)


## The boards' nodes and the camera: straight down, the screen's height in world units as the scale says.
func _place(game_match: Match, layout: Big, view_size: Vector2) -> void:
	var sides := game_match.boards.size()
	var origins: Array[Vector2] = []
	var scale_px := 0.0
	if layout != null:
		scale_px = layout.px_per_unit
		origins = layout.origins
	else:
		var field := game_match.boards[0].frames.field
		var half := Vector2(view_size.x / sides, view_size.y)
		scale_px = minf(half.x / field.size.x, half.y / field.size.y)
		for side in sides:
			var corner := Vector2(side * half.x, 0) + (half - field.size * scale_px) / 2.0
			origins.append(corner - field.position * scale_px)
	camera.size = view_size.y / scale_px
	camera.position = BoardNode.world_at(view_size / 2.0 / scale_px, View.CAMERA_HEIGHT)
	for side in sides:
		var node := BoardNode.new(_kit)
		node.position = BoardNode.world_at(origins[side] / scale_px)
		add_child(node)
		boards.append(node)
		rings.append(Rings.new())
		node.add_child(rings[side])
