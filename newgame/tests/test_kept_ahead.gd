## With the limits on, what is built ahead of a race is what is really kept: a look that was dropped is built again
## ahead, never at the race's start, and what waits for a look nobody wears any more is dropped.
extends "res://tests/case.gd"

const Race := preload("res://tests/test_party_looks_race.gd")
const Page := preload("res://scripts/party/screens/party_page.gd")
const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const Player := preload("res://scripts/party/party_player.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Limits := preload("res://scripts/limits.gd")

const PLAYERS := 8
const CHANGES := 100


# Eight players, each in their own color: the others are taken, so only animal, face and hat can change.
func _random_look(random: RandomNumberGenerator, color: int) -> PlayerLook:
	return PlayerLook.new(color, CarParts.PICKABLE_HATS[random.randi_range(0, 5)],
		PlayerLook.ANIMALS[random.randi_range(0, 7)], PlayerLook.FACES[random.randi_range(0, 7)])


func _build_ahead(run: Race) -> void:
	var ahead: RaceAhead = run.page.ahead
	ahead.follow(run._party().players)
	while ahead.left() > 0:
		ahead.step()


func test_after_100_changes_the_race_builds_nothing_at_its_start() -> void:
	var run := Race.new()
	run.tree = tree
	await run._open(Page.Kind.BIG, Race.BIG)
	for i in PLAYERS:
		run._party().join(i + 1, i + 1)
	var first: Array[PlayerLook] = []
	for player in run._party().players:
		first.append(player.look.copy())
	_build_ahead(run)
	var random := RandomNumberGenerator.new()
	random.seed = 11
	for change in CHANGES:
		var number := random.randi_range(1, PLAYERS)
		run._party().wish(number, _random_look(random, run._party().player(number).look.color))
		_build_ahead(run)
	# Everybody goes back to the look they came with, long dropped by now.
	for i in PLAYERS:
		run._party().wish(i + 1, first[i])
	_build_ahead(run)
	# Four of them are in the Rally, which takes no more; the other four watch.
	run._party().players.resize(Limits.RACE_CARS)
	_build_ahead(run)
	var built := [DriverMesh.builds, Poses.builds, HeadPicture.painted]
	run.page.lobby.refresh()
	(run.page.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await run.settle()
	(run.page.setup.find_child("Start", true, false) as Button).pressed.emit()
	run.past_goal(run._party())
	for i in 300:
		if run.page.rally != null:
			break
		run.page.host.picture(Race.FRAME_MS)
	await run.settle()
	check(run.page.rally != null, "the race is up")
	eq([DriverMesh.builds, Poses.builds, HeadPicture.painted], built, "drivers, outlines and heads built at the start")
	checks += run.checks
	failures.append_array(run.failures)
	run.unmount()


func _players(animal: String) -> Array[Player]:
	var player := Player.new()
	player.number = 1
	player.seat = 1
	player.look.animal = animal
	return [player] as Array[Player]


func test_what_waits_for_a_look_nobody_wears_is_dropped() -> void:
	DriverMesh.forget()
	HeadPicture.forget()
	Poses.forget()
	var fresh := RaceAhead.new(true, false, _players("frog")).left()
	DriverMesh.forget()
	HeadPicture.forget()
	Poses.forget()
	var ahead := RaceAhead.new(true, false, _players("lion"))
	ahead.follow(_players("frog"))
	eq(ahead.left(), fresh, "pieces waiting after the change")
