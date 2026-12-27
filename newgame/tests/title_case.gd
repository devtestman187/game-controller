## Base of the title world's tests: a world built by its steps in a viewport of a given size.
extends "res://tests/case.gd"

const TitleWorld := preload("res://scripts/title/title_world.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## The four screens of the job: TV, tablet and two phones.
const SCREENS: Array[Vector2i] = [Vector2i(1920, 1080), Vector2i(1280, 800), Vector2i(956, 440), Vector2i(844, 390)]
## Where a title page has its name's foot and its buttons' top, as shares of the safe height: the approved pictures
## (the name in the top fifth, one row of buttons at the foot).
const NAME_FOOT := 0.22
const BUTTONS_TOP := 0.84


func built(size: Vector2i, show := false, own: PlayerLook = null) -> TitleWorld:
	var world := TitleWorld.new()
	world.own_look = own
	await mount(world, size)
	laid(world, size)
	for step in world.steps():
		step.run.call()
	world.begin(show)
	return world


func laid(world: TitleWorld, size: Vector2i) -> void:
	world.lay_out(Rect2(Vector2.ZERO, size), size.y * NAME_FOOT, size.y * BUTTONS_TOP)
