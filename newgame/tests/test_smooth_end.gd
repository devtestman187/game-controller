## The race for one stops drawing on the step that ends it, so that picture has to show the cars where the rules have
## them, not part of a step short, behind the places card.
extends "res://tests/case.gd"

const RaceScene := preload("res://scripts/race/race_scene.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const SIZE := Vector2i(956, 440)
const STEP_S := 1.0 / 60.0
const CLOSE := 0.001
## One lap at three times the speed takes under a minute of race time.
const MOST_PICTURES := 6000


func _scene() -> RaceScene:
	var scene := RaceScene.new()
	var screen := func() -> float: return 120.0
	scene.graphics = Graphics.new(FakeGraphicsFile.new(), screen, Graphics.Kind.COMPUTER, FakeGpu.new())
	scene.race_file = FakeRaceFile.new()
	scene.tv = false
	await mount(scene, SIZE)
	var options := Options.new()
	options.laps = 1
	options.car_speed = 3.0
	scene.use_options(options)
	return scene


func test_the_places_card_stands_over_cars_drawn_where_the_rules_have_them() -> void:
	var scene := await _scene()
	scene.start_race()
	scene.session.set_away("you", true)
	# A quarter step first, then whole ones: every picture, the last too, is a quarter of the way through a step.
	scene.advance(STEP_S / 4.0)
	for i in MOST_PICTURES:
		scene.advance(STEP_S)
		if scene.phase == RaceScene.Phase.PLACES:
			break
	check(scene.phase == RaceScene.Phase.PLACES, "the race did not end")
	for id: String in scene.world.cars:
		var car: RallyCar = scene.session.sim.cars[id]
		var at := scene.world.cars[id].position
		# A tile is 3.2 units and the middle of loop_b's board is at tile (9, 6).
		var rest := Vector2((car.x - 9.0) * 3.2, (car.y - 6.0) * 3.2)
		var off := Vector2(at.x, at.z).distance_to(rest)
		check(off < CLOSE, "%s is drawn %.4f units from where it is" % [id, off])
