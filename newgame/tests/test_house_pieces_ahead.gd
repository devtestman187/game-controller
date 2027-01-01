## A house is made in small pieces ahead, one a picture, and nothing in them is worked out twice: a statue is made
## once, a camera's sight and a prize's fit are kept, and the step that shows a floor finds them. What comes out is the
## same mesh as putting the pieces together the old way, by reading each one back.
extends "res://tests/case.gd"

const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HouseSight := preload("res://scripts/house/house_sight.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const HouseTown := preload("res://scripts/house/house_town.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const HouseMade := preload("res://tests/house_made.gd")
const KeptState := preload("res://tests/kept_state.gd")

## The longest a house's step may take on this PC, in ms: the TV is about 8 times slower.
const STEP_MOST_MS := 2.2
## The one that reads a prize's file (1.8 on a quiet PC): the disk's time, which a second try does not make smaller.
const FILE_MOST_MS := 4.0
const HOUSES := 4
## A mesh stores a normal in two numbers of 16 bits. A normal read back and stored once more (the old way) may move by
## a step or two of them; this much is under a hundredth of a degree.
const NORMAL_STEP := 0.00015

var _kept: KeptState
## The kind of each step last timed.
var _timed: Array[String] = []


func test_no_step_of_a_new_floor_takes_long() -> void:
	_clear()
	# The files are read once: what they cost is the model step's, measured with the stores full of nothing else.
	var took := await smallest(_step_times, STEP_MOST_MS)
	# Said on a pass too, so that a log shows how near the limit is.
	print("STEPS %s %s" % [_timed, took])
	for i in took.size():
		check(took[i] <= (FILE_MOST_MS if _timed[i] == "model" else STEP_MOST_MS), "step %d (%s) takes %.2f ms" % [i, _timed[i], took[i]])
	_restore()


func test_a_statue_is_made_once() -> void:
	_clear()
	var look := PlayerLook.new(1, "cap")
	var steps := HousePrizes.ready_steps(HouseFloor.of("boat", 2), look)
	_run_until(steps, "statue")
	eq(HouseStatue._ahead.size(), 1, "statues made ahead and waiting")
	_run_until(steps, "prize")
	eq(HouseStatue._ahead.size(), 0, "the prize step takes it, none is made again")
	_restore()


func test_a_cars_driver_is_made_in_a_step_before_the_car() -> void:
	_clear()
	var look := PlayerLook.new(2, "cap")
	var whole: Array = HouseCups.car(look).arrays
	_clear()
	var steps := HousePrizes.ready_steps(HouseFloor.of("", 1), look)
	eq(steps.slice(0, 2).map(func(step: Step) -> String: return step.kind), ["head", "car"], "the first two steps")
	steps[0].run.call()
	eq(HouseCups._built.size(), 1, "the head waits for the car")
	steps[1].run.call()
	eq(HouseCups._built.size(), 1, "the car has taken it and stands alone")
	eq(HouseCups.car(look).arrays, whole, "the same car as made in one go")
	_restore()


func test_no_driver_is_made_for_a_car_that_is_kept() -> void:
	_clear()
	var look := PlayerLook.new(2, "cap")
	HouseCups.car(look)
	HouseCups.head_ahead(look)
	eq(HouseCups._built.size(), 1, "kept: the car and no head that nobody takes")
	_restore()


func test_the_step_that_shows_a_floor_finds_its_fit_and_its_sway() -> void:
	_clear()
	var house := await _house()
	var steps := house.steps([HouseFloor.of("boat", 2)] as Array[HouseFloor], PlayerLook.new(1, "cap"), HOUSES, true)
	_run_until(steps, "sway")
	eq([HousePrizes._places.size(), HousePrizes._lefts.size()], [1, 1], "fits and sways before the floor")
	_run_until(steps, "floor")
	eq([HousePrizes._places.size(), HousePrizes._lefts.size()], [1, 1], "and no more with the floor")
	_restore()


func test_what_the_camera_sees_into_one_height_is_worked_out_once() -> void:
	_clear()
	var each := HouseFloor.of("", 2)
	for color in 4:
		HouseSight.slopes(each, HOUSES, Sizes.BASE_HIGH)
	eq(HouseSight._kept.size(), 1, "sights kept for one floor at one height")
	_restore()


func test_a_prize_is_measured_in_pieces_before_it_is_fitted() -> void:
	_clear()
	var look := PlayerLook.new(1, "cap")
	var steps := HousePrizes.ready_steps(HouseFloor.of("", 3), look)
	_run_until(steps, "prize")
	var turn := HousePrizes._prize("", 3, look, false).turn
	eq(turn.is_measured(), false, "not yet after the prize's own step")
	var measures := 0
	for step in steps:
		if step.kind == "measure":
			step.run.call()
			measures += 1
	check(measures > 1, "more than one step measures a cup and a car: %d" % measures)
	eq(turn.is_measured(), true, "all corners are measured")
	eq(HousePrizes.ready_steps(HouseFloor.of("", 3), look).size(), 0, "nothing more to make")
	_restore()


func test_a_toy_is_made_in_two_pieces_and_looks_the_same() -> void:
	_clear()
	var toys := Toy.new(Kit.new())
	var look := PlayerLook.new(3, "cap")
	var whole := toys.make(look)
	var want := _arrays_of((whole.get_node("Body") as MeshInstance3D).mesh)
	whole.free()
	Toy._built.clear()
	var steps := toys.ready_steps(look, false, false)
	_run_until(steps, "toy trunk")
	eq(Toy._trunks.size(), 1, "a trunk waits for the rest of its body")
	for step in steps:
		step.run.call()
	eq(Toy._trunks.size(), 0, "and is used up")
	var made := toys.make(look)
	check(_arrays_of((made.get_node("Body") as MeshInstance3D).mesh) == want, "the same corners, normals and colors")
	made.free()
	_restore()


func test_the_writings_fonts_are_read_in_a_step_before_the_first_writing() -> void:
	_clear()
	var town := HouseTown.new()
	await mount(town, Vector2i(1920, 1080))
	var lot := ViewLot.new()
	lot.seat = 1
	lot.name = "Mia"
	lot.look = PlayerLook.new(0, "cap")
	var kinds: Array[String] = []
	for step in town.steps([lot] as Array[ViewLot], 0, 0):
		kinds.append(step.kind)
	check(kinds.has("fonts") and kinds.find("fonts") < kinds.find("sign"), "fonts first: %s" % [kinds])
	town.show_town([lot] as Array[ViewLot], 0, 0)
	lot.cheers = true
	for step in town.steps([lot] as Array[ViewLot], 0, 0):
		check(step.kind != "fonts", "no fonts step once the writing stands")
	_restore()


func test_the_house_is_the_same_mesh_as_its_pieces_read_back_and_put_together() -> void:
	_clear()
	var floors: Array[HouseFloor] = [HouseFloor.of("", 3), HouseFloor.of("dragon", 2), HouseFloor.of("boat", 1)]
	var look := PlayerLook.new(2, "party")
	var house := await _house()
	# A list thrown out half way leaves what stands, and the next one still makes the same house.
	var steps := house.steps(floors, look, HOUSES)
	for i in steps.size() / 2:
		steps[i].run.call()
	var body := house.get_node("Body") as MeshInstance3D
	eq(body.mesh == null, true, "nothing is shown half made")
	house.build(floors, look, HOUSES)
	var got := _arrays_of(body.mesh)
	var want := _arrays_of(_old_way(floors, look))
	for slot: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0]:
		check(got[slot] == want[slot], "array %d of the body, corner for corner" % slot)
	var normals: PackedVector3Array = got[Mesh.ARRAY_NORMAL]
	var old: PackedVector3Array = want[Mesh.ARRAY_NORMAL]
	eq(normals.size(), old.size(), "a normal for every corner")
	var far := 0.0
	for i in mini(normals.size(), old.size()):
		far = maxf(far, normals[i].distance_to(old[i]))
	check(far <= NORMAL_STEP, "normals are the old ones to one step of their storage: %f" % far)
	_restore()


# Each piece's mesh read back from the renderer and joined, as the house was put together before.
func _old_way(floors: Array[HouseFloor], look: PlayerLook) -> ArrayMesh:
	var whole := HouseMesh.new()
	var base := HouseMesh.new()
	base.add_base(look, HOUSES)
	whole.add_corners(_arrays_of(base.mesh(HousePaint.material())), Transform3D.IDENTITY)
	var foot := Sizes.BASE_HIGH
	for each in floors:
		var piece := HouseMade.floor_with_prize(each, look, HOUSES, HousePaint.material(), foot)
		whole.add_corners(_arrays_of(piece), Transform3D(Basis.IDENTITY, Vector3(0, foot, 0)))
		foot = HouseMesh.floor_top(each, foot)
	var roof := HouseMesh.new()
	roof.add_roof(look, HOUSES, 0.0)
	whole.add_corners(_arrays_of(roof.mesh(HousePaint.material())), Transform3D(Basis.IDENTITY, Vector3(0, foot, 0)))
	return whole.mesh(HousePaint.material())


static func _arrays_of(mesh: Mesh) -> Array:
	return mesh.surface_get_arrays(0)


# A rally floor and a statue floor of a player whose house is not made yet, each step timed.
func _step_times() -> Array[float]:
	_empty()
	var house := await _house()
	var steps := house.steps([HouseFloor.of("", 3), HouseFloor.of("dragon", 3)] as Array[HouseFloor],
		PlayerLook.new(2, "cap"), HOUSES, true)
	var out: Array[float] = []
	_timed.clear()
	for step in steps:
		_timed.append(step.kind)
		var from := Time.get_ticks_usec()
		step.run.call()
		out.append((Time.get_ticks_usec() - from) / 1000.0)
	unmount()
	return out


static func _run_until(steps: Array[Step], kind: String) -> void:
	var last := -1
	for i in steps.size():
		if steps[i].kind == kind:
			last = i
	for i in last + 1:
		steps[i].run.call()


func _house() -> House:
	var house := House.new()
	await mount(house, Vector2i(200, 200))
	return house


func _clear() -> void:
	_kept = KeptState.new()
	_empty()


static func _empty() -> void:
	HousePrizes._raw.clear()
	HousePrizes._places.clear()
	HousePrizes._lefts.clear()
	HouseSight._kept.clear()
	HouseStatue._data.clear()
	HouseStatue._ahead.clear()
	HouseCups._built.clear()
	Toy._built.clear()
	Toy._trunks.clear()


func _restore() -> void:
	_kept.restore()
	unmount()
