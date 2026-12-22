## The zoom search is fast because it works each thing out once. It must still give, to the last bit, what the search
## gave before (fixtures/fit_today.json, recorded from the search that dealt every start anew).
extends "res://tests/case.gd"

const Fit := preload("res://scripts/shape/shape_fit.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")

const RECORD := "res://tests/fixtures/fit_today.json"
const VIEW := Vector2(640, 356)


## An outline that notes what the search asks of it.
class Counted extends Outline:
	var symmetries := 0
	## How often each angle's box was worked out, by angle.
	var exact: Dictionary[float, int] = {}
	var plain: Dictionary[float, int] = {}

	func symmetry_deg() -> float:
		symmetries += 1
		return super()

	func exact_bounds(angle_deg: float) -> PackedFloat64Array:
		exact[angle_deg] = exact.get(angle_deg, 0) + 1
		return super(angle_deg)

	func bounds(angle_deg: float) -> Rect2:
		plain[angle_deg] = plain.get(angle_deg, 0) + 1
		return super(angle_deg)


func test_every_puzzle_keeps_its_scale_and_frames_on_every_phone() -> void:
	var record: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RECORD))
	var screens: Array = record["screens"]
	var boards: Dictionary = record["boards"]
	eq(screens.size(), 6, "screens")
	eq(boards.size(), 18, "puzzles")
	Fit._scales.clear()
	for screen: Dictionary in screens:
		_screen(screen, boards)


func _screen(screen: Dictionary, boards: Dictionary) -> void:
	var view := Vector2(screen["view"][0], screen["view"][1])
	var insets: Array = screen["insets"]
	var from := Vector2(insets[0], insets[1])
	var safe := Rect2(from, view - from - Vector2(insets[2], insets[3]))
	var fits: Dictionary = screen["fits"]
	var loader := Loader.new()
	for id: String in boards:
		var fit := Fit.of(loader.load_puzzle(id), view, safe, true)
		var tray := fit.tray_frame
		var board := fit.board_frame
		var at := "%s on %s %s" % [id, view, insets]
		eq(_exact([fit.layout.px_per_unit, tray.position.x, tray.position.y, tray.size.x, tray.size.y]),
			fits[id], "%s: scale and tray" % at)
		eq(_exact([board.position.x, board.position.y, board.size.x, board.size.y]), boards[id], "%s: board" % at)


func _exact(values: Array) -> String:
	return JSON.stringify(values, "", false, true)


## One search asks each piece for its symmetry once, and for the box at one angle once: so a start's random angles are
## drawn and measured once, however many trays are tried. The picture's frame takes one more 32-bit box at the target
## angle.
func test_a_search_works_each_piece_out_once() -> void:
	for id: String in ["house", "robot", "tower"]:
		var puzzle := Loader.new().load_puzzle(id)
		for piece in puzzle.pieces:
			piece.outline = _counted(piece.outline)
		Fit._scales.clear()
		check(Fit.of(puzzle, VIEW, Rect2(Vector2.ZERO, VIEW), true).is_zoomed(), "%s: not zoomed" % id)
		for piece in puzzle.pieces:
			var got: Counted = piece.outline
			var at := "%s/%s" % [id, piece.id]
			check(got.symmetries <= 1, "%s: symmetry worked out %d times, want 1" % [at, got.symmetries])
			_once(got.exact, INF, "%s: exact box" % at)
			_once(got.plain, piece.target_angle_deg, "%s: box" % at)
	Fit._scales.clear()


## No angle more than once, and "twice" at most two times.
func _once(times: Dictionary[float, int], twice: float, what: String) -> void:
	var worst := 0
	for angle: float in times:
		worst = maxi(worst, times[angle] - (1 if angle == fposmod(twice, 360.0) else 0))
	check(worst <= 1, "%s: worked out %d times at one angle, want 1" % [what, worst])


func _counted(from: Outline) -> Counted:
	var out := Counted.new(from.kind, from.points, from.radius)
	out._regular_radius = from._regular_radius
	return out
