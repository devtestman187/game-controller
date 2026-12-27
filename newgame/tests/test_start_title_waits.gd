## A step of the title's street that still waits for another thread is not run, and the pictures go on.
extends "res://tests/title_front_case.gd"


class GatedWorld extends MadeWorld:
	var open := false

	func steps() -> Array[Step]:
		var out := super()
		out[1].waits_for = func() -> bool: return open
		return out


func test_a_step_that_waits_is_not_run_until_it_can() -> void:
	var gated := GatedWorld.new()
	TitleFront.make_world = func() -> TitleWorld: return gated
	TitleFront.make_reader = func() -> CodeAhead: return held
	TitleFront.make_title = func() -> Title: return MadeTitle.new()
	TitleFront.default_kind = func() -> TitleFront.Kind: return TitleFront.Kind.PHONE
	start()
	# The first step runs, the second waits: ten pictures on, nothing more has run.
	await until(func() -> bool: return gated.ran == 1)
	for i in 10:
		await tree.process_frame
	eq(gated.ran, 1, "steps run while the second waits")
	check(gated.begun.is_empty(), "the show began with a step to go")
	gated.open = true
	await until(func() -> bool: return not gated.begun.is_empty())
	eq(gated.ran, 3, "steps run once it can")
	unmount()
