## The whole checker gives every issue today's checker records, all rules, for every fixture case and library. The tray rules replay the recorded start angles; layout facts come from the recording.
extends "res://tests/case.gd"

const Cases := preload("res://tests/rules_cases.gd")
const Checker := preload("res://scripts/shape/rules/checker.gd")
const Tray := preload("res://scripts/shape/rules/rules_tray.gd")
const Screen := preload("res://scripts/shape/rules/rules_screen.gd")
const Facts := preload("res://scripts/shape/rules/check_facts.gd")
const Layout := preload("res://scripts/shape/rules/screen_layout.gd")
const RuleIssue := preload("res://scripts/shape/rules/rule_issue.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Piece := preload("res://scripts/shape/shape_piece.gd")
const Outline := preload("res://scripts/shape/shape_outline.gd")
const ALL_RULES: Array[String] = ["id", "kind", "held", "board", "pair", "level", "turned", "fit", "span", "size",
	"listing"]
## The starts the fixture records places for.
const PLACED_STARTS: Array[int] = [0, 1, 13, 199]
## A place may differ by the 32-bit rounding of Godot's vectors, in board units.
const PLACE_SLACK := 0.0001


func _same(label: String, got: Array[RuleIssue], want: Array[RuleIssue]) -> void:
	eq(got.size(), want.size(), label + " issue count")
	for i in mini(got.size(), want.size()):
		eq(got[i].rule, want[i].rule, "%s issue %d rule" % [label, i])
		eq(got[i].part, want[i].part, "%s issue %d part" % [label, i])
		eq(got[i].message, want[i].message, "%s issue %d message" % [label, i])


## The recorded boards, today's narrowest phone at the recorded px per unit and split scale, the recorded angles.
func _facts(data: Dictionary, entry: Dictionary) -> Facts:
	var constants: Dictionary = data["constants"]
	var facts := Facts.new()
	var boards: Dictionary = constants["boards"]
	for name: String in boards:
		var hex: String = boards[name]
		facts.boards[name] = Color.html(hex)
	var screen: Array = constants["narrowestPhoneSafeArea"]
	var width: float = screen[0]
	var height: float = screen[1]
	var scale: float = entry["pxPerUnit"]
	var split: float = entry["splitScale"]
	facts.layouts.append(Layout.new("the narrowest phone", Vector2i(int(width), int(height)), scale, split))
	var starts: Array = entry["starts"]
	for angles: Array in starts:
		facts.starts.append(PackedFloat64Array(angles))
	return facts


func _entry(data: Dictionary, wanted: String) -> Dictionary:
	var entries: Array = data["cases"]
	for entry: Dictionary in entries:
		if str(entry.get("id", entry.get("name"))) == wanted:
			return entry
	return {}


func test_every_case_gives_the_recorded_issues() -> void:
	var cases := Cases.new()
	var data := cases.fixture()
	eq(cases.error, "", "fixture")
	var entries: Array = data["cases"]
	for entry: Dictionary in entries:
		var label := str(entry.get("id", entry.get("name")))
		var puzzle := cases.case_puzzle(entry)
		eq(cases.error, "", label + " loads")
		if puzzle != null:
			_same(label, Checker.check_puzzle(puzzle, _facts(data, entry)),
				cases.recorded(entry["issues"], ALL_RULES))


func test_every_library_gives_the_recorded_issues() -> void:
	var cases := Cases.new()
	var data := cases.fixture()
	var libraries: Array = data["libraries"]
	for library: Dictionary in libraries:
		var label: String = library["name"]
		var names: Array = library["cases"]
		var facts: Array[Facts] = []
		for wanted: String in names:
			facts.append(_facts(data, _entry(data, wanted)))
		var got := Checker.check_library(cases.puzzles_named(data, names), facts,
			cases.strings(library["index"]), cases.strings(library["files"]))
		eq(cases.error, "", label + " loads")
		_same(label, got, cases.recorded(library["issues"], ALL_RULES))


func test_the_tray_lays_the_recorded_angles_in_the_recorded_places() -> void:
	var cases := Cases.new()
	var data := cases.fixture()
	var entries: Array = data["cases"]
	var largest := 0.0
	var compared := 0
	for entry: Dictionary in entries:
		var puzzle := cases.case_puzzle(entry)
		var facts := _facts(data, entry)
		var places: Dictionary = entry["places"]
		for start in PLACED_STARTS:
			var lies := Tray.lies(puzzle, facts, start)
			var want: Array = places[str(start)]
			eq(lies.size(), want.size(), "%s start %d pieces" % [puzzle.id, start])
			for i in mini(lies.size(), want.size()):
				var x: float = want[i][0]
				var y: float = want[i][1]
				largest = maxf(largest, maxf(absf(lies[i].pos.x - x), absf(lies[i].pos.y - y)))
				compared += 1
	print("largest place difference: %.7f board units over %d places" % [largest, compared])
	check(compared > 0, "no place compared")
	check(largest < PLACE_SLACK, "largest place difference %f" % largest)


func _puzzle_of(count: int, size: Vector2) -> Puzzle:
	var puzzle := Puzzle.new()
	puzzle.id = "x"
	puzzle.level = "easy"
	for i in count:
		var piece := Piece.new()
		piece.id = "p%d" % i
		piece.outline = Outline.new(Outline.Kind.RECT, Outline.rect_corners(size.x, size.y))
		piece.target = Vector2(40, 36)
		puzzle.pieces.append(piece)
	return puzzle


## With no recording the angles are drawn, seed = start number: the same start lies the same twice.
func test_an_unrecorded_start_is_drawn_from_its_number() -> void:
	var puzzle := _puzzle_of(3, Vector2(20, 8))
	for piece: Piece in puzzle.pieces:
		piece.rotated = true
	var once := Tray.lies(puzzle, Facts.new(), 7)
	var again := Tray.lies(puzzle, Facts.new(), 7)
	var other := Tray.lies(puzzle, Facts.new(), 8)
	eq(once.size(), 3, "pieces")
	eq(again.size(), 3, "pieces again")
	eq(other.size(), 3, "pieces at start 8")
	if once.size() == 3 and again.size() == 3 and other.size() == 3:
		eq(again[0].angle_deg, once[0].angle_deg, "start 7 twice")
		check(other[0].angle_deg != once[0].angle_deg, "start 8 draws another angle than start 7")


## Tray 54 x 72. Unturned 50 x 40 boxes go in rows of one at y 15 and 57. The second would end at 97, so it is held
## at bottom 83 - 40 = 43, inside the tray; the first box covers it. So no overflow, but an overlap at start 0.
func test_a_crowded_tray_overlaps_but_stays_inside() -> void:
	var puzzle := _puzzle_of(2, Vector2(50, 40))
	eq(Tray.overflow(puzzle, Facts.new()).size(), 0, "overflow")
	var issues := Tray.starts(puzzle, Facts.new())
	eq(issues.size(), 1, "issues")
	if issues.size() == 1:
		check(issues[0].message.begins_with("x/p0: at start 0 its tray box overlaps \"p1\"'s"), issues[0].message)


## One 60 wide box in the 54 wide tray: it starts 2 from the left, so it ends 62 - 54 = 8 past.
func test_a_box_wider_than_the_tray_overflows_it() -> void:
	var puzzle := _puzzle_of(1, Vector2(60, 10))
	var issues := Tray.overflow(puzzle, Facts.new())
	eq(issues.size(), 1, "overflow issues")
	if issues.size() == 1:
		eq(issues[0].message, "x: the pieces are 8.0 units too big for the tray on one board. "
			+ "Make a piece smaller, or fewer pieces big.", "message")
	eq(Tray.starts(puzzle, Facts.new()).size(), 1, "leaves the tray")


## At 4 px per unit a piece is (2 x radius x 4) / (160 / 25.4) mm: 8.5 mm is a diameter of 13.386 units.
## A 8 x 6 piece has diameter 10: 40 px = 6.35 mm.
func test_the_size_message_names_each_layout() -> void:
	var facts := Facts.new()
	facts.layouts.append(Layout.new("the narrowest phone", Vector2i(640, 356), 4.0))
	facts.layouts.append(Layout.new("a big screen", Vector2i(1920, 1080), 8.0))
	var issues := Screen.size(_puzzle_of(1, Vector2(8, 6)), facts)
	eq(issues.size(), 1, "issues")
	if issues.size() == 1:
		eq(issues[0].message, "x/p0: 6.35 mm across on the narrowest phone (640 x 356 px), under 8.5 mm. "
			+ "Make it bigger, or the other pieces smaller.", "message")


## No split scale, no split issue; 0.85 is enough, 0.84 is not.
func test_the_split_rule_needs_85_hundredths() -> void:
	var puzzle := _puzzle_of(1, Vector2(8, 6))
	var facts := Facts.new()
	facts.layouts.append(Layout.new("none", Vector2i(640, 356), 4.0))
	facts.layouts.append(Layout.new("enough", Vector2i(640, 356), 4.0, 0.85))
	eq(Screen.split(puzzle, facts).size(), 0, "none and 0.85")
	facts.layouts.append(Layout.new("small", Vector2i(640, 356), 4.0, 0.84))
	eq(Screen.split(puzzle, facts).size(), 1, "0.84")
