## Room for the whole toy in Shape Race: with long ears, a party hat and a halo, or wide ears, it is never cut off at a
## screen edge and never stands over the words above a board, on every puzzle. No puzzle gets smaller for it: the
## layout is as before, and the toy stops lower.
extends "res://tests/case.gd"

const BigView := preload("res://scripts/shape/shape_big_view.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Library := preload("res://tools/puzzle_library.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const TV := Vector2(1920, 1080)
const SCREENS: Array[Vector2] = [TV, Vector2(1280, 800), Vector2(956, 440)]
## The last of them is a phone.
const PHONE := 2
## The toys that reach furthest: the tallest and the widest, by player.
const LOOKS: Array = [["party", "bunny", "angel"], ["party", "elephant", "angel"]]
## A picture long enough that a toy stands where it is going, its hop over.
const SETTLE_S := 1.0
## Half a screen px.
const SLACK_PX := 0.5


static func _looks() -> Array[PlayerLook]:
	var out: Array[PlayerLook] = []
	for i in 4:
		var row: Array = LOOKS[i % 2]
		out.append(PlayerLook.new(i, row[0], row[1], row[2]))
	return out


static func _puzzles() -> Array[Puzzle]:
	return Library.read("res://data/shape").puzzles


## Where the pointer goes: along the top of the field, and its two lower corners.
static func _spots(field: Rect2) -> Array[Vector2]:
	return [field.position, Vector2(field.get_center().x, field.position.y), Vector2(field.end.x, field.position.y),
		field.end, Vector2(field.position.x, field.end.y)]


func test_on_the_big_screen_the_toys_stay_on_screen_and_under_the_words() -> void:
	var puzzles := _puzzles()
	eq(puzzles.size(), 18, "puzzles")
	var faults: Array[String] = []
	var view := BigView.new()
	for screen in SCREENS.size():
		var size := SCREENS[screen]
		for puzzle in puzzles:
			for sides: int in [2, 1]:
				var big := Big.of(puzzle, size, Rect2(Vector2.ZERO, size), sides, screen == PHONE)
				var side_of := PackedInt32Array([0, sides - 1, 0, sides - 1])
				var game := Match.new(puzzle, 5, side_of, null, big.frames)
				view.build(game, big, size, _looks())
				for spot in _spots(big.frames.field):
					for player in 4:
						game.hand_of(player).pointer = spot
					view.show_match(game, SETTLE_S)
					view.show_match(game, SETTLE_S)
					for player in 4:
						var side := side_of[player]
						var box: Rect2 = view.hands[player].toy.covers()[0]
						var on := Rect2(big.at_field(side, box.position), box.size * big.px_per_unit)
						var cut := not Rect2(Vector2.ZERO, size).grow(SLACK_PX).encloses(on)
						if cut or on.position.y < big.words[side].end.y - SLACK_PX:
							faults.append("%s %d board(s) %s, player %d: %s" % [puzzle.id, sides, size, player, on])
	view.free()
	eq(faults.size(), 0, "toys cut off or over the words, first: %s" % str(faults.slice(0, 3)))


func test_alone_the_toy_stays_on_the_screen() -> void:
	var faults: Array[String] = []
	for screen in SCREENS.size():
		var size := SCREENS[screen]
		var safe := Rect2(Vector2.ZERO, size)
		for puzzle in _puzzles():
			for row in 2:
				var marks := Marks.new(_looks()[row])
				var rng := RandomNumberGenerator.new()
				var fit := Fit.of(puzzle, size, safe, screen == PHONE)
				var game := Round.new(puzzle, rng, fit)
				var time_s := 0.0
				for spot in _spots(Rect2((safe.position - fit.layout.origin) / fit.layout.px_per_unit,
						size / fit.layout.px_per_unit)):
					game.board.pointer = spot
					# A round's picture steps are capped: enough of them for a toy to get there.
					for i in 40:
						time_s += 0.05
						marks.show_round(game, time_s)
					var box: Rect2 = marks.toy.covers()[0]
					var on := Rect2(fit.layout.at_field(box.position), box.size * fit.layout.px_per_unit)
					if not safe.grow(SLACK_PX).encloses(on):
						faults.append("%s %s, %s: %s" % [puzzle.id, size, LOOKS[row][1], on])
				marks.free()
	eq(faults.size(), 0, "toys cut off, first: %s" % str(faults.slice(0, 3)))
