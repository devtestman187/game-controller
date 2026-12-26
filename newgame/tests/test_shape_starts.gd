## A round's pieces are turned as at one of the 200 starts (seeds 0 to 199) the puzzle checker proves, and not always
## the same.
extends "res://tests/case.gd"

const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const PROVEN_STARTS := 200
const PICKS := 8


func _angles(lies: Array[Lie]) -> String:
	return str(lies.map(func(lie: Lie) -> float: return lie.angle_deg))


func test_every_dealt_start_is_a_proven_one() -> void:
	var scene := ShapeScene.new()
	scene.graphics = Graphics.new(FakeFile.new(), func() -> float: return 60.0)
	await mount(scene, Vector2i(844, 390))
	# Dragon has turned pieces, so each seed turns them its own way.
	scene.pick("dragon")
	var puzzle := scene.game.board.puzzle
	var proven := {}
	for start in PROVEN_STARTS:
		var rng := RandomNumberGenerator.new()
		rng.seed = start
		# The first drawing of a start, whatever tray it would lie in.
		proven[_angles(Deal.deal(puzzle, rng, Constants.TRAY, 1))] = true
	var dealt := {}
	for i in PICKS:
		scene.pick("dragon")
		var key := _angles(scene.game.board.lies)
		check(proven.has(key), "pick %d is not one of the %d proven starts" % [i, PROVEN_STARTS])
		dealt[key] = true
	check(dealt.size() > 1, "%d picks all gave the same start" % PICKS)
