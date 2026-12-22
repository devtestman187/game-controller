## A round starts from one of the 200 starts (seeds 0 to 199) that the puzzle checker proves, and not always the same.
extends "res://tests/case.gd"

const ShapeScene := preload("res://scripts/shape/shape_scene.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeFile := preload("res://tests/fake_graphics_file.gd")
const Deal := preload("res://scripts/shape/shape_deal.gd")
const Lie := preload("res://scripts/shape/shape_lie.gd")
const PROVEN_STARTS := 200
const PICKS := 8


func _key(lies: Array[Lie]) -> String:
	var parts: Array = []
	for lie in lies:
		parts.append([lie.angle_deg, lie.pos, lie.layer])
	return str(parts)


func test_every_dealt_start_is_a_proven_one() -> void:
	var scene := ShapeScene.new()
	scene.graphics = Graphics.new(FakeFile.new(), func() -> float: return 60.0)
	await mount(scene, Vector2i(844, 390))
	# Dragon has turned pieces, so each seed lays it out its own way.
	scene.pick("dragon")
	var puzzle := scene.game.board.puzzle
	var proven := {}
	for start in PROVEN_STARTS:
		var rng := RandomNumberGenerator.new()
		rng.seed = start
		proven[_key(Deal.deal(puzzle, rng, scene.fit.tray_frame))] = true
	var dealt := {}
	for i in PICKS:
		scene.pick("dragon")
		var key := _key(scene.game.board.lies)
		check(proven.has(key), "pick %d is not one of the %d proven starts" % [i, PROVEN_STARTS])
		dealt[key] = true
	check(dealt.size() > 1, "%d picks all gave the same start" % PICKS)
