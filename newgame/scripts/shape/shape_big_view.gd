## The big screen's picture of a match: one camera, light and sky, and one or two board nodes at the places and scale
## of the big layout, with each player's hand and each board's signs on them. It reads the match and never changes it.
## One unit of the world is one field unit, and a screen point is its world point times the layout's scale.
extends Node3D

const Match := preload("res://scripts/shape/shape_match.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const HandLook := preload("res://scripts/shape/shape_hand_look.gd")
const HandMarks := preload("res://scripts/shape/shape_hand_marks.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const PieceModels := preload("res://scripts/shape/shape_models.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Light := preload("res://scripts/speed_view.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Step := preload("res://scripts/town/town_step.gd")

var camera: Camera3D
var boards: Array[BoardNode] = []
## By player.
var hands: Array[HandLook] = []
## By board.
var marks: Array[HandMarks] = []

var _light := Light.new()
var _kit := Kit.new()
var _flat := HandLook.unlit(_kit)


func _init(shadows: bool = true) -> void:
	camera = View.stand_light(_light, self, shadows)


func _ready() -> void:
	camera.make_current()


## The steps that build the picture of this match, so that a page can spread them; the nodes are there at once, their
## meshes with the steps. Without a layout each board is as playing alone, in its half of the screen.
func plan(game_match: Match, layout: Big, view_size: Vector2, looks: Array[PlayerLook]) -> Array[Step]:
	_clear()
	_place(game_match, layout, view_size)
	for side in boards.size():
		var colors: Array[Color] = []
		for player in looks.size():
			if game_match.board_of(player) == game_match.boards[side]:
				colors.append(looks[player].ink())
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
		look.height = BoardNode.held_height(first.lies.size()) + PieceModels.PIECE_HEIGHT + Marks.POINTER_OVER
		boards[game_match.boards.find(game_match.board_of(player))].add_child(look)
		hands.append(look)
		out.append_array(look.steps(looks[player]))
	return out


func build(game_match: Match, layout: Big, view_size: Vector2, looks: Array[PlayerLook]) -> void:
	for step in plan(game_match, layout, view_size, looks):
		step.run.call()


## Once each picture, after the steps have run.
func show_match(game_match: Match, delta_s: float) -> void:
	var playing := game_match.phase == Match.Phase.PLAYING
	for side in boards.size():
		boards[side].show_lies(game_match.boards[side])
		marks[side].show_board(game_match.boards[side], delta_s, playing)
	for player in hands.size():
		var hand := game_match.hand_of(player)
		var look := hands[player]
		look.visible = playing
		var held := hand.held
		look.pose(hand, null if held < 0 else game_match.board_of(player).puzzle.pieces[held].outline, delta_s)


func _clear() -> void:
	for node in boards:
		remove_child(node)
		node.queue_free()
	boards.clear()
	hands.clear()
	marks.clear()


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
