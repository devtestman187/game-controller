## Base of the big screen's picture tests: a match of four players, two a side (0 and 2 on the left, 1 and 3 on the
## right), laid out as a TV lays out the puzzle, and the helpers that read what the picture shows.
extends "res://tests/case.gd"

const BigView := preload("res://scripts/shape/shape_big_view.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Controls := preload("res://scripts/shape/shape_controls.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

const TV := Vector2(1920, 1080)
const NEAR := 0.05

var _views: Array[BigView] = []


func unmount() -> void:
	for view in _views:
		view.free()
	_views.clear()
	super()


func layout_for(screen: Vector2, sides: int, id := "house") -> Big:
	return Big.of(Loader.new().load_puzzle(id), screen, Rect2(Vector2.ZERO, screen), sides, false)


## A match on the layout's frames; "sides" gives each player's side.
func new_match(layout: Big, sides: Array[int] = [0, 1, 0, 1], id := "house") -> Match:
	return Match.new(Loader.new().load_puzzle(id), 5, PackedInt32Array(sides), null,
		null if layout == null else layout.frames)


func looks(count: int) -> Array[PlayerLook]:
	var out: Array[PlayerLook] = []
	for i in count:
		out.append(PlayerLook.of_color(i))
	return out


## The whole board and tray in each half, for a match on whole frames (no layout of its own).
func _whole(sides: int, screen: Vector2) -> Big:
	var field := Frames.new().field
	var half := Vector2(screen.x / sides, screen.y)
	var big := Big.new(screen, Rect2(Vector2.ZERO, screen), field, sides)
	big.px_per_unit = minf(half.x / field.size.x, half.y / field.size.y)
	for side in sides:
		var corner := Vector2(side * half.x, 0) + (half - field.size * big.px_per_unit) / 2.0
		big.origins.append(corner - field.position * big.px_per_unit)
	return big


## A built view, not in the tree.
func view_of(game: Match, layout: Big, screen := TV) -> BigView:
	var view := BigView.new()
	_views.append(view)
	var placed := _whole(game.boards.size(), screen) if layout == null else layout
	view.build(game, placed, screen, looks(game.boards[0].hands.size() + (
		game.boards[1].hands.size() if game.boards.size() > 1 else 0)))
	return view


## Puts the piece into the player's hand, as a grab would, with the pointer on its middle.
func give(game: Match, player: int, piece: int) -> void:
	var board := game.board_of(player)
	var hand := game.hand_of(player)
	board.lies[piece].state = Lie.State.HELD
	hand.held = piece
	hand.grip = Vector2.ZERO
	hand.pointer = board.lies[piece].pos


## The piece and its hand stand where the piece's target is, turned as the target is.
func on_target(game: Match, player: int, piece: int) -> void:
	var board := game.board_of(player)
	board.lies[piece].pos = board.target_at(piece)
	board.lies[piece].angle_deg = board.puzzle.pieces[piece].target_angle_deg
	game.hand_of(player).pointer = board.lies[piece].pos


## Whether a vertex of the mesh has this color (a vertex color is kept in 8 bits).
func has_color(mesh: Mesh, color: Color) -> bool:
	if mesh == null or mesh.get_surface_count() == 0:
		return false
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for got in colors:
		if absf(got.r - color.r) < 0.01 and absf(got.g - color.g) < 0.01 and absf(got.b - color.b) < 0.01:
			return true
	return false


## Whether the node and everything above it up to the view is shown.
func seen(node: Node3D, view: BigView) -> bool:
	var at: Node = node
	while at != null and at != view:
		if at is Node3D and not (at as Node3D).visible:
			return false
		at = at.get_parent()
	return true


func flat_xz(at: Vector3) -> Vector2:
	return Vector2(at.x, at.z)
