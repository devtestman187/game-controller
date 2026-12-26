## The end of one match on the big screen: a finished winner's board comes to life with the celebration of playing
## alone, at the moment the game's own time before the results says, so that both end together. A draw, a win by
## pieces and an unfinished board leave the boards as they are. One for each match.
extends RefCounted

const Ahead := preload("res://scripts/party/screens/shape_page_ahead.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Done := preload("res://scripts/shape/shape_done.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const ShapeGame := preload("res://scripts/party/party_shape_game.gd")

var _told := false


## `ink` is a color of the winning side; `left_ms` the game's time before the results.
func show(game_match: Match, ahead: Ahead, ink: Color, left_ms: int) -> void:
	if game_match.phase != Match.Phase.OVER:
		return
	if not _told:
		_told = true
		# The picture's own cheering and clapping, where it has them.
		if ahead.view.has_method("end"):
			ahead.view.call("end", game_match.winner)
	if game_match.why != Match.Why.FULL_BOARD or game_match.winner == Match.NOBODY:
		return
	if ahead.celebration.reveal == null:
		_begin(game_match, ahead, ink)
	ahead.celebration.reveal.pose((ShapeGame.ALIVE_MS - left_ms) / 1000.0)


func _begin(game_match: Match, ahead: Ahead, ink: Color) -> void:
	var side := game_match.winner
	var view := ahead.view
	var board := view.boards[side]
	var screen := view.get_viewport().get_visible_rect().size
	var lay := Layout.new()
	lay.px_per_unit = screen.y / view.camera.size
	lay.origin = view.camera.unproject_position(board.global_position)
	# The fireworks open over the winner's half, never over the other board.
	var half := Vector2(screen.x / view.boards.size(), screen.y)
	var open := Rect2((Vector2(side * half.x, 0) - lay.origin) / lay.px_per_unit, half / lay.px_per_unit)
	var suns := view.find_children("*", "DirectionalLight3D", true, false)
	var skies := view.find_children("*", "WorldEnvironment", true, false)
	ahead.stage.stand_for(board, suns[0] as DirectionalLight3D, (skies[0] as WorldEnvironment).environment, open)
	var celebration := ahead.celebration
	celebration.frame(screen, lay)
	celebration.begin(Done.of_board(game_match.boards[side], side, ink), game_match.boards[side].puzzle, ahead.stage)
	# The reveal stands on the middle of a board at the world's (0, 0): it moves to this board, and its lights with it.
	celebration.reveal.stage.position += board.position
	celebration.frame(screen, lay)
