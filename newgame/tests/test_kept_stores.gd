## The meshes built for a look keep a limited room however many looks there are, and what eight players wear stays.
## The stores are read by their private names: what they hold is nobody else's business.
extends "res://tests/case.gd"

const Toy := preload("res://scripts/town/town_toy.gd")
const Cup := preload("res://scripts/town/town_cup.gd")
const Reward := preload("res://scripts/town/town_reward.gd")
const PartyReward := preload("res://scripts/party/party_reward.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const KeptState := preload("res://tests/kept_state.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const DollHead := preload("res://scripts/toys/doll_head.gd")
const WorkerMeshes := preload("res://scripts/shape/worker_meshes.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

const LOOKS := 100
## What each store may hold, in bytes; with the faces (2.44 MB, never more) and the wings (0.37 MB) under 47 MB.
## The house prizes had no limit and were not counted here before.
const MOST: Dictionary[String, int] = {"town toys": 10000000, "cup cars": 1600000, "cup parts": 2700000,
	"rewards": 5000000, "house cups": 2500000, "drivers": 8600000, "toy bodies": 3200000, "toy pieces": 1000000,
	"worker meshes": 300000, "doll heads": 1600000, "house prizes": 7500000}
## A full house's seven prizes: puzzle ("" is Rally), stars, and whether it is the last game's.
const FULL_HOUSE: Array[Array] = [["", 3, false], ["", 2, false], ["", 1, false], ["castle", 3, false],
	["dragon", 2, false], ["windmill", 1, false], ["", 3, true]]

var _kit := Kit.new()


func _forget() -> void:
	Toy.forget()
	Cup._cars_built.clear()
	Cup._parts.clear()
	Reward._built.clear()
	HouseCups._built.clear()
	DriverMesh.forget()
	ToyMeshes.forget()
	WorkerMeshes.forget()
	DollHead.forget()
	HousePrizes._raw.clear()


func _held() -> Dictionary[String, int]:
	return {"town toys": Toy._built.held(), "cup cars": Cup._cars_built.held(), "cup parts": Cup._parts.held(),
		"rewards": Reward._built.held(), "house cups": HouseCups._built.held(), "drivers": DriverMesh._built.held(),
		"toy bodies": ToyMeshes._built.held(), "toy pieces": ToyMeshes._pieces.held(),
		"worker meshes": WorkerMeshes._built.held(), "doll heads": DollHead._heads.held(),
		"house prizes": HousePrizes._raw.held()}


# One look through every store, as a party's screens ask.
func _wear(look: PlayerLook) -> void:
	var toy := Toy.new(_kit)
	for away: bool in [false, true]:
		for arms: bool in [false, true]:
			for step in toy.ready_steps(look, arms, away, true):
				step.run.call()
	var maker := Reward.new(_kit)
	for kind: String in ["cup", "car"]:
		for newest: bool in [true, false]:
			maker.make(PartyReward.new(kind), look, newest).free()
	maker.champion_cup_mesh(look)
	HouseCups.of(3, look)
	HousePrizes.raw("", 3, look)
	HousePrizes.raw("castle", 3, look)
	DriverMesh.new(_kit, [CarLook.of("a", look)] as Array[CarLook])
	for step in ToyMeshes.ready_steps(look):
		step.run.call()
	for step in WorkerMeshes.steps(look):
		step.run.call()


func _look(i: int) -> PlayerLook:
	# Color and animal repeat after 64 looks, and by then the hat (64 is 4 more than a multiple of 6) is another.
	return PlayerLook.new(i % 8, CarParts.PICKABLE_HATS[i % 6], PlayerLook.ANIMALS[(i / 8) % 8],
		PlayerLook.FACES[i % 7])


func test_100_looks_keep_each_store_under_its_limit() -> void:
	_forget()
	var most: Dictionary[String, int] = {}
	for i in LOOKS:
		_wear(_look(i))
		var held := _held()
		for name: String in held:
			most[name] = maxi(most.get(name, 0), held[name])
	for name: String in MOST:
		check(most[name] <= MOST[name], "%s held %d bytes, want at most %d" % [name, most[name], MOST[name]])
	var faces := Faces.kept()
	# 8 animals: 8 faces, an away face and 8 moments, 3 ways with the eyes that stay.
	check(faces <= 8 * (8 + 1 + 8 * 3), "faces kept %d" % faces)


## Eight players at their largest (angels with party hats), and the cost a mesh is counted with is what it takes.
func test_eight_players_stay_kept_in_every_store_that_draws_a_game() -> void:
	_forget()
	var looks: Array[PlayerLook] = []
	for i in 8:
		looks.append(PlayerLook.new(i, "party", PlayerLook.ANIMALS[i], "angel"))
		_wear(looks[i])
	var toys := Toy._built.size()
	var drivers := DriverMesh.kept()
	var bodies := ToyMeshes._built.size()
	for look in looks:
		check(Toy.calm_body(look, false) != null and Toy.calm_body(look, true) != null, "town toy " + look.animal)
		check(DriverMesh.holds(CarLook.of("a", look)), "drivers " + look.animal)
		check(Cup._cars_built.has("%s %s" % [look.paint_key(), look.hat]), "car " + look.animal)
	eq([toys, drivers, bodies], [8 * 16, 8 * DriverMesh.SLOTS, 8 * 2], "nothing was dropped")


func test_the_prizes_of_eight_full_houses_stay_kept() -> void:
	_forget()
	for i in 8:
		for prize: Array in FULL_HOUSE:
			var puzzle: String = prize[0]
			var stars: int = prize[1]
			var tall: bool = prize[2]
			HousePrizes.raw(puzzle, stars, PlayerLook.new(i, "party", PlayerLook.ANIMALS[i], "angel"), tall)
	print("MEASURE the prizes of eight full houses: %d bytes" % HousePrizes._raw.held())
	eq(HousePrizes._raw.size(), 8 * FULL_HOUSE.size(), "prizes kept")


## A time measurement puts the stores back before each go: a prize nobody had measured must not stay measured.
func test_a_prize_not_measured_is_so_again_when_the_stores_are_put_back() -> void:
	_forget()
	var look := _look(0)
	var each := HouseFloor.of("", 1)
	HousePrizes.raw("", 1, look)
	var stores := KeptState.new()
	# A car alone has at most 1500 corners, 800 a step.
	var measures := HousePrizes.ready_steps(each, look)
	eq(measures.size(), 2, "steps that measure it")
	for step in measures:
		step.run.call()
	eq(HousePrizes.ready_steps(each, look).size(), 0, "steps once it is measured")
	stores.restore()
	eq(HousePrizes.ready_steps(each, look).size(), 2, "steps after the stores are put back")


## The same for what a toy's and a statue's own steps leave for the next one: begun bodies, heads, hats, statues.
func test_what_a_step_leaves_for_the_next_is_gone_when_the_stores_are_put_back() -> void:
	_forget()
	Heads._kept.clear()
	HeadMesh._tops.clear()
	HouseStatue._ahead.clear()
	var stores := KeptState.new()
	var look := _look(0)
	# The head and the trunk, without the body that uses the trunk up.
	var toy := Toy.new(_kit)
	var steps := toy.ready_steps(look, false, false)
	steps[0].run.call()
	steps[1].run.call()
	HeadMesh.hat_top(Heads.of(look.animal), look.ink(), "cap")
	HouseStatue.ahead("castle", look.ink())
	eq(_left_for_the_next(), [1, 1, 1, 1] as Array[int], "trunks, heads, hats and statues after the steps")
	stores.restore()
	eq(_left_for_the_next(), [0, 0, 0, 0] as Array[int], "after the stores are put back")


func _left_for_the_next() -> Array[int]:
	return [Toy._trunks.size(), Heads._kept.size(), HeadMesh._tops.size(), HouseStatue._ahead.size()]


## For a measurement that must be a first build, whichever files ran before it in the same program.
func test_emptied_stores_hold_nothing_of_what_was_built_before() -> void:
	_forget()
	var look := _look(0)
	var each := HouseFloor.of("", 1)
	HousePrizes.raw("", 1, look)
	for step in HousePrizes.ready_steps(each, look):
		step.run.call()
	Toy.new(_kit).make(look).free()
	var stores := KeptState.new()
	stores.empty()
	for store in stores._stores:
		eq(store.size(), 0, "entries left")
	eq([HousePrizes._raw.held(), HousePrizes._raw.size()], [0, 0], "what the prizes cost, and their number")
	check(Toy.calm_body(look, false) == null, "the toy's body is gone")


func test_a_dropped_look_still_shows_what_holds_it_and_is_built_anew() -> void:
	_forget()
	var first := _look(0)
	var toy := Toy.new(_kit).make(first)
	var body := (toy.get_node("Body") as MeshInstance3D).mesh
	for i in range(1, LOOKS):
		Toy.new(_kit).make(_look(i)).free()
		Toy.new(_kit).make(_look(i), true, true).free()
	check(Toy.calm_body(first, false) == null, "the first look was dropped")
	check(body.get_surface_count() == 1, "the toy that shows it keeps it")
	var again := Toy.new(_kit).make(first)
	check((again.get_node("Body") as MeshInstance3D).mesh != body, "built anew")
	toy.free()
	again.free()
