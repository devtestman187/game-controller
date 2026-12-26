## Reading a piece's mesh back from the renderer is the slow part of putting a house together (about 0.7 ms a piece on a
## PC), so each piece is read in the step that makes it, and the step that shows the house reads nothing: with all read
## there, 8 floors took a whole picture. Counted, not timed.
extends "res://tests/case.gd"

const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")


func _floors(count: int) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	for i in count:
		out.append(HouseFloor.of("", 1 + i % 3))
	return out


## The reads of each step, in order.
func _run_counting(house: House, steps: Array[Step]) -> Array[int]:
	var out: Array[int] = []
	for step in steps:
		var before := house.reads
		step.run.call()
		out.append(house.reads - before)
	return out


func _house() -> House:
	var house := House.new()
	await mount(house, Vector2i(200, 200))
	return house


func test_no_step_reads_more_than_one_piece_and_the_showing_one_reads_none() -> void:
	var house := await _house()
	var reads := _run_counting(house, house.steps(_floors(8), PlayerLook.new(1, "cap"), 1, true))
	check(reads.max() <= 1, "at most one a step: %s" % [reads])
	eq(reads[-1], 0, "the showing step")
	# The foundation, 8 floors at 8 heights and the roof.
	eq(reads.reduce(func(sum: int, each: int) -> int: return sum + each), 10, "every piece once")


func test_a_floor_more_reads_only_the_new_piece() -> void:
	var house := await _house()
	house.build(_floors(3), PlayerLook.new(1, "cap"), 1, true)
	var before := house.reads
	var reads := _run_counting(house, house.add_steps(HouseFloor.of("", 2)))
	eq(house.reads - before, 1, "the new floor alone: %s" % [reads])
	eq(reads[-1], 0, "the showing step")
