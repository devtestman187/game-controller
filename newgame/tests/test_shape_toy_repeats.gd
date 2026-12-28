## A toy looks its face up when the moment's face changes, not once a picture: each look-up built the whole animal head
## again, a third of what a posed toy cost.
extends "res://tests/shape_big_case.gd"

const Faces := preload("res://scripts/toys/faces.gd")

const STEP_S := 1.0 / 60.0


## One match on the house, one picture drawn: player 0's toy rests with an empty hand.
func _set_up() -> Array:
	var layout := layout_for(TV, 2)
	var game := new_match(layout)
	var view := view_of(game, layout)
	view.show_match(game, STEP_S)
	return [game, view]


func test_a_face_that_stays_is_not_looked_up_again() -> void:
	var set_up := _set_up()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	var toy := view.hands[0].toy
	var shown := toy.moments.face
	var mark := BoxMesh.new()
	toy.face.mesh = mark
	view.show_match(game, STEP_S)
	eq(toy.moments.face, shown, "the face of the moment stayed")
	check(toy.face.mesh == mark, "looked up again")


## A toy that picks a piece up, or blinks, goes back and forth between faces it has worn.
func test_a_face_worn_before_is_not_looked_up_again() -> void:
	var set_up := _set_up()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	var toy := view.hands[0].toy
	var worn := toy.face.mesh
	game.hand_of(0).away = true
	view.show_match(game, STEP_S)
	# A look-up from here on would build a new mesh.
	Faces.forget()
	game.hand_of(0).away = false
	view.show_match(game, STEP_S)
	check(toy.face.mesh == worn, "looked up again")


func test_a_new_face_of_the_moment_is_shown() -> void:
	var set_up := _set_up()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	var toy := view.hands[0].toy
	view.end(0)
	view.show_match(game, STEP_S)
	var look := looks(1)[0]
	check(toy.face.mesh == Faces.moment(look.animal, look.face, toy.moments.face), "cheering")
	check(toy.face.mesh != Faces.mesh(look.animal, look.face), "not the face at rest")


func test_a_player_back_from_away_wears_the_moments_face() -> void:
	var set_up := _set_up()
	var game: Match = set_up[0]
	var view: BigView = set_up[1]
	var toy := view.hands[0].toy
	var look := looks(1)[0]
	game.hand_of(0).away = true
	view.show_match(game, STEP_S)
	check(toy.face.mesh == Faces.away(look.animal), "the calm face of one who is away")
	game.hand_of(0).away = false
	view.show_match(game, STEP_S)
	check(toy.face.mesh == Faces.moment(look.animal, look.face, toy.moments.face), "back")
