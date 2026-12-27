## The title's street is built under the loading screen: as many steps in one picture as fit in about 40 ms.
extends "res://tests/title_front_case.gd"


## A street whose steps each take `step_ms` on the made clock and say in which picture they ran.
class TimedWorld extends MadeWorld:
	var step_ms := 0
	var count := 0
	var now_ms := 0
	var pictures: Array[int] = []

	func steps() -> Array[Step]:
		var out: Array[Step] = []
		for i in count:
			out.append(Step.new("part %d" % i, func() -> void:
				pictures.append(Engine.get_process_frames())
				now_ms += step_ms))
		return out


## How many steps ran in each picture, in order.
func built(count: int, step_ms: int) -> Array[int]:
	var timed := TimedWorld.new()
	timed.count = count
	timed.step_ms = step_ms
	TitleFront.make_world = func() -> TitleWorld: return timed
	TitleFront.make_reader = func() -> CodeAhead: return held
	TitleFront.make_title = func() -> Title: return MadeTitle.new()
	TitleFront.default_kind = func() -> TitleFront.Kind: return TitleFront.Kind.TV
	TitleFront.clock = func() -> int: return timed.now_ms
	start()
	await until(func() -> bool: return not timed.begun.is_empty())
	var out: Array[int] = []
	for i in timed.pictures.size():
		if i > 0 and timed.pictures[i] == timed.pictures[i - 1]:
			out[out.size() - 1] += 1
		else:
			out.append(1)
	unmount()
	return out


func test_steps_that_fit_in_the_budget_share_a_picture() -> void:
	# A step is begun while less than 40 ms are used: at 0, 15 and 30 ms, not at 45.
	eq(await built(10, 15), [3, 3, 3, 1] as Array[int], "steps per picture")


func test_a_step_that_fills_the_budget_stands_alone() -> void:
	# Exactly 40 ms used: no further step.
	eq(await built(3, 40), [1, 1, 1] as Array[int], "steps per picture")


func test_cheap_steps_are_all_in_one_picture() -> void:
	eq(await built(107, 0), [107] as Array[int], "steps per picture")
