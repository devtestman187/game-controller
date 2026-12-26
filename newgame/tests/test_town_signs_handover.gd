## A page writes on the name signs of its own town only, and only while it holds that town: two towns standing do not
## touch each other, and a page that gave its town to the next one no longer fades that town's signs.
extends "res://tests/case.gd"

const Backdrop := preload("res://scripts/party/screens/town_backdrop.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const TownState := preload("res://tests/town_state.gd")

const SCREEN := Vector2i(1280, 800)


func _lots() -> Array[ViewLot]:
	var lot := ViewLot.new()
	lot.seat = 1
	lot.name = "Ava"
	lot.look = PlayerLook.new(0)
	return [lot] as Array[ViewLot]


func _gate(root: Control) -> TownGate:
	var gate := TownGate.new()
	root.add_child(gate)
	return gate


func _page(root: Control, gate: TownGate) -> Backdrop:
	var page := Backdrop.new()
	root.add_child(page)
	page.attach(gate)
	return page


func test_two_towns_each_page_sets_only_its_own_signs() -> void:
	var root := Control.new()
	await mount(root, SCREEN)
	var first_town := _gate(root)
	var second_town := _gate(root)
	var first := _page(root, first_town)
	var second := _page(root, second_town)
	first.show_over(true)
	eq([first_town.view.signs.modulate.a, second_town.view.signs.modulate.a], [0.0, 1.0], "only the first unseen")
	second.show_over(true)
	eq([first_town.view.signs.modulate.a, second_town.view.signs.modulate.a], [0.0, 0.0], "each unseen by its page")


func test_a_page_that_gave_up_the_town_no_longer_fades_its_signs() -> void:
	var root := Control.new()
	await mount(root, SCREEN)
	var gate := _gate(root)
	var first := _page(root, gate)
	var second := _page(root, gate)
	first.show_over(true)
	first.ask(_lots(), 0.0, 0.0, Vector2.ZERO)
	# The town stands, so the first page starts to fade it in.
	TownState.run(gate.view)
	check(first.revealed, "the first page's town stood")
	# The second page has no standing town of its own yet: it keeps the signs unseen.
	second.show_over(true)
	first.show_over(false)
	await tree.create_timer(Backdrop.FADE_S * 2.0).timeout
	eq(gate.view.signs.modulate.a, 0.0, "the signs stay as the second page set them")
