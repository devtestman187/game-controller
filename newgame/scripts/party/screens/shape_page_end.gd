## The end of one match on the big screen: a finished winner's board comes to life with the celebration of playing
## alone, at the moment the game's own time before the results says, so that both end together. A draw, a win by
## pieces and an unfinished board leave the boards as they are. One for each match.
extends RefCounted

const Ahead := preload("res://scripts/party/screens/shape_page_ahead.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Done := preload("res://scripts/shape/shape_done.gd")
const Frames := preload("res://scripts/shape/shape_frames.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Stance := preload("res://scripts/shape/worker_stance.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const ShapeGame := preload("res://scripts/party/party_shape_game.gd")
const Evening := preload("res://scripts/shape/shape_evening.gd")
const BigView := preload("res://scripts/shape/shape_big_view.gd")
const HandLook := preload("res://scripts/shape/shape_hand_look.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## What the day's light leaves of a paint on a face that looks up, measured in the board's pictures: a paint drawn
## without light is a little brighter than by day without it.
const BY_DAY := Color(0.975, 0.955, 0.935)
## Kept free beside a finished model, and from the middle of a shelf up for the toys that cheer there, in field units.
const EDGE := 2.0
const TOYS_HIGH := 11.0

## How often the other board and the toys were painted, for the tests.
var repaints := 0

var _told := false
## The dusk (1) or day (0) they were last painted for; -1 before the first time.
var _painted_for := -1
var _unlit := HandLook.unlit(Kit.new())


func _init() -> void:
	_unlit.albedo_color = BY_DAY


## `ink` is a color of the winning side; `left_ms` the game's time before the results.
func show(game_match: Match, ahead: Ahead, ink: Color, left_ms: int) -> void:
	if game_match.phase != Match.Phase.OVER:
		return
	if not _told:
		_told = true
		ahead.view.end(game_match.winner)
	if not celebrates(game_match):
		return
	if ahead.celebration.reveal == null:
		_begin(game_match, ahead, ink)
	var since_s := clock_s(left_ms)
	ahead.celebration.reveal.pose(since_s)
	var dusk := Evening.dark_at(since_s) > 0.0
	if int(dusk) != _painted_for:
		_painted_for = int(dusk)
		_keep_by_day(ahead.view, game_match.winner, dusk)


## The ending's own clock, with `left_ms` of the game's time before the results; the fireworks' sounds read it too.
static func clock_s(left_ms: int) -> float:
	return (ShapeGame.ALIVE_MS - left_ms) / 1000.0


## Whether a match ends in the celebration, with its fireworks.
static func celebrates(game_match: Match) -> bool:
	return game_match.phase == Match.Phase.OVER and game_match.why == Match.Why.FULL_BOARD \
		and game_match.winner != Match.NOBODY


# There is one sun and one sky, so the dusk falls on both boards. The other board and every toy are drawn without
# light while it lasts, and so stay as bright as by day.
func _keep_by_day(view: BigView, winner: int, dusk: bool) -> void:
	repaints += 1
	for side in view.boards.size():
		if side == winner:
			continue
		var node := view.boards[side]
		var meshes: Array[GeometryInstance3D] = [node.board, node.tray]
		meshes.append_array(node.shelf.parts())
		meshes.append_array(node.pieces)
		for mesh in meshes:
			mesh.material_override = _unlit if dusk else null
	for look in view.hands:
		look.toy.paint_over(_unlit if dusk else null)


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
	var words_px := (Big.MARGIN_SHARE + Big.WORDS_HEIGHT_SHARE) * screen.y
	celebration.reveal.keep_in(_room_for_model(game_match.boards[side].frames, open, words_px / lay.px_per_unit))


## Under the words, which end this far under the screen's top, in the winner's half (`open`), and off the toys: over
## them where the shelf is below the board, else beside the shelf. All in field units.
static func _room_for_model(frames: Frames, open: Rect2, words: float) -> Rect2:
	var tray := frames.tray_frame
	var least := Vector2(open.position.x + EDGE, open.position.y + words)
	if tray.position.y >= frames.board_frame.end.y - 0.01:
		# In a low shelf a toy is kept above its lower edge, and so reaches higher.
		var toys := minf(tray.get_center().y - TOYS_HIGH, tray.end.y - Stance.TALL - Stance.BELOW)
		return Rect2(least, Vector2(open.end.x - EDGE, toys) - least)
	return Rect2(least, Vector2(tray.position.x - EDGE, frames.field.end.y) - least)
