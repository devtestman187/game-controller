## The Shape Race screen: it runs one round and connects the parts that show it (shape_view, shape_marks,
## shape_clock) with the controls (shape_pad), all placed by shape_layout.
extends Node3D

## The start page's contract (scripts/start.gd). The play loop will send them.
@warning_ignore("unused_signal")
signal finished
@warning_ignore("unused_signal")
signal back_requested

const Flags := preload("res://scripts/flags.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Pad := preload("res://scripts/shape/shape_pad.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const Clock := preload("res://scripts/shape/shape_clock.gd")

var flags: Flags
## Replaces the safe area (safe_area.gd) in tests.
var safe: Variant = null
## The scene's own time, for what moves on the screen.
var time_s := 0.0
var game: Round
var view := View.new()
var marks := Marks.new()
var clock := Clock.new()
var pad := Pad.new()


func _ready() -> void:
	add_child(view)
	add_child(marks)
	add_child(clock)
	add_child(pad)
	_layout()
	start(Loader.new().load_puzzle(Loader.PUZZLE_IDS[0]))


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_layout)


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_layout)


func start(puzzle: Puzzle) -> void:
	game = Round.new(puzzle, RandomNumberGenerator.new())
	view.show_puzzle(puzzle)
	show_state()


func _process(delta: float) -> void:
	time_s += delta
	game.step(delta, pad.read(delta))
	show_state()


func show_state() -> void:
	view.show_lies(game.board)
	marks.show_round(game, time_s)
	clock.show_time(game.time_left_s, game.warning(), time_s)
	pad.show_state(game.board.held >= 0)


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	var layout := Layout.of(size, SafeArea.of(get_viewport(), safe))
	view.fit(size, layout)
	clock.place(layout.clock)
	pad.place(layout)
