## The hopping rabbit is drawn between two rule steps too, as the cars are: at 120 pictures a second, two to a rule
## step, it is somewhere new in every picture, on the race for one and on the big screen.
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")

const SIZE := Vector2i(956, 440)
const STEP_S := 1.0 / 60.0
## A third of a second of pictures, within the rabbit's crossing.
const PICTURES := 40


func test_the_rabbit_moves_in_every_picture_of_the_race_for_one() -> void:
	var world := RaceWorld.new()
	await mount(world, SIZE)
	var session := _crossing()
	world.update(session)
	var still := 0
	for i in PICTURES:
		var was: Vector3 = world._pieces.rabbit.position
		session.run_for(STEP_S / 2.0)
		world.update(session)
		still += 1 if world._pieces.rabbit.position == was else 0
	check(world._pieces.rabbit.visible, "the rabbit is out")
	eq(still, 0, "pictures in which the rabbit stood still")


func test_the_rabbit_moves_in_every_picture_of_the_big_screen() -> void:
	var view := PartyView.new()
	await mount(view, SIZE)
	var session := _crossing()
	view.show_session(session)
	var still := 0
	for i in PICTURES:
		var was: Vector3 = view._pieces.rabbit.position
		session.run_for(STEP_S / 2.0)
		view.update(STEP_S / 2.0)
		still += 1 if view._pieces.rabbit.position == was else 0
	check(view._pieces.rabbit.visible, "the rabbit is out")
	eq(still, 0, "pictures in which the rabbit stood still")


# A race run on to the start of the rabbit's first crossing.
func _crossing() -> RaceSession:
	var options := Options.new()
	options.laps = 100
	var session := RaceSession.new(options, 1)
	while not session.sim.world.rabbit.active_at(session.sim.time_s) and session.sim.time_s < 300.0:
		session.run_for(STEP_S)
	return session
