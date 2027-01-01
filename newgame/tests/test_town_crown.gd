## The crown a toy wears: a part on the head over any hat, which is worn another way under it while it is seen.
extends "res://tests/case.gd"

const Crown := preload("res://scripts/town/town_crown.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SCREEN := Vector2i(1280, 800)
## The neck 0.85 over the feet, the head's middle 1.25 over that, and 0.95 up to its top.
const HEAD_TOP := 3.05
## A made-up party hat: a cone from just under the head's top to high over it.
const CONE_FOOT := 2.95
const CONE_TOP := 4.6
const CONE_RADIUS := 0.6
## The crown's upper edge, 0.3 over the head's top. In front of the face is below it and farther forward than FRONT:
## the ears and the antenna reach 0.22.
const RIM_HIGH := 3.35
const FRONT := 0.25
## The room for a pointed hat in the middle of the head: this wide at the foot, running to nothing at the top.
const POINTED_FOOT := 2.9
const POINTED_TOP := 4.2
const POINTED_RADIUS := 0.65


func _corners(node: MeshInstance3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for point in node.mesh.get_faces():
		out.append(node.transform * point)
	return out


func test_the_crown_sits_on_the_head_over_every_hat() -> void:
	var kit := Kit.new()
	var toys := Toy.new(kit)
	for hat in CarParts.PICKABLE_HATS:
		var toy := toys.make(PlayerLook.new(0, hat), false, false, true)
		var crown := Crown.put_on(toy, kit.material)
		check(crown.get_parent() == toy and String(crown.name) == "Crown", hat + ": a child of the toy")
		var box := crown.transform * crown.mesh.get_aabb()
		# Down to the head's top at least, and not as low as the eyes, whose top is at 2.37.
		check(box.position.y <= HEAD_TOP and box.position.y >= 2.6, "%s: its foot at %.2f" % [hat, box.position.y])
		check(box.end.y >= 3.7 and box.end.y <= 4.2, "%s: its top at %.2f" % [hat, box.end.y])
		# The head is 2 wide: a crown to see from the sofa is most of that.
		check(box.size.x >= 1.6 and box.size.x <= 2.2, "%s: %.2f wide" % [hat, box.size.x])
		toy.free()


func test_a_tall_pointed_hat_goes_up_through_the_crown() -> void:
	var toy := Node3D.new()
	var crown := Crown.put_on(toy, Kit.new().material)
	var inside := 0
	var corners := _corners(crown)
	for at in corners:
		var share := clampf((CONE_TOP - at.y) / (CONE_TOP - CONE_FOOT), 0.0, 1.0)
		if Vector2(at.x, at.z).length() < CONE_RADIUS * share:
			inside += 1
	check(corners.size() > 300, "a carved crown, not a block: %d corners" % corners.size())
	eq(inside, 0, "corners inside the hat")
	toy.free()


# A toy that wears the crown, in the tree as in the town; the crown is put on and shown before the toy is, as the
# champion's on a phone is.
func _crowned(hat: String, cheers := false, away := false) -> Node3D:
	var kit := Kit.new()
	var toy := Toy.new(kit).make(PlayerLook.new(0, hat), cheers, away, true)
	Crown.put_on(toy, kit.material).visible = true
	await mount(toy, SCREEN)
	return toy


func _body(toy: Node3D) -> ArrayMesh:
	return (toy.get_node("Body") as MeshInstance3D).mesh as ArrayMesh


# The hat's corners: what the body has and a bare toy's has not.
func _hat_corners(toy: Node3D, cheers := false) -> PackedVector3Array:
	var bare := Toy.new(Kit.new()).make(PlayerLook.new(0, ""), cheers)
	var before := {}
	for at in _body(bare).get_faces():
		before[at] = before.get(at, 0) + 1
	bare.free()
	var out := PackedVector3Array()
	for at in _body(toy).get_faces():
		if before.get(at, 0) > 0:
			before[at] -= 1
		else:
			out.append(at)
	check(before.values().max() == 0, "all of the bare toy is still there")
	return out


func test_with_the_crown_no_hat_lies_on_the_front_of_the_face() -> void:
	for hat in CarParts.PICKABLE_HATS:
		for cheers: bool in [false, true]:
			var toy := await _crowned(hat, cheers)
			var front := 0
			for at in _hat_corners(toy, cheers):
				# A pointed hat round the head's middle goes up inside the crown: that is not on the face.
				var share := clampf((POINTED_TOP - at.y) / (POINTED_TOP - POINTED_FOOT), 0.0, 1.0)
				var pointed := Vector2(at.x, at.z).length() <= POINTED_RADIUS * share
				if at.y < RIM_HIGH and at.z > FRONT and not pointed:
					front += 1
			eq(front, 0, "%s, cheering %s: corners on the front of the face" % [hat, cheers])


func test_under_the_crown_the_bow_sits_over_one_ear() -> void:
	var toy := await _crowned("bow")
	var corners := _hat_corners(toy)
	check(not corners.is_empty(), "the bow is still worn")
	var least := INF
	for at in corners:
		least = minf(least, at.x)
	# The eyes are 0.34 from the middle: all of it is farther to one side than that.
	check(least > 0.45, "its nearest corner to the middle is at %.2f" % least)


func test_without_the_crown_a_hat_is_as_it_was_and_comes_back() -> void:
	for hat in CarParts.PICKABLE_HATS:
		var plain := Toy.new(Kit.new()).make(PlayerLook.new(0, hat))
		var toy := await _crowned(hat)
		var crown := toy.get_node("Crown") as Node3D
		var moved := _body(toy) != _body(plain)
		eq(moved, hat in ["bow", "cap", "party"], hat + ": worn another way under the crown")
		crown.visible = false
		check(_body(toy) == _body(plain), hat + ": the crown gone, the hat as ever")
		crown.visible = true
		eq(_body(toy) != _body(plain), moved, hat + ": and under it again")
		plain.free()


func test_a_crowned_toy_in_a_new_pose_wears_that_pose_s_hats() -> void:
	var toy := await _crowned("bow")
	var crown := toy.get_node("Crown") as Node3D
	var look := PlayerLook.new(0, "bow")
	var maker := Toy.new(Kit.new())
	maker.pose(toy, look, true, false)
	var plain := maker.make(look, true)
	check(_body(toy) != _body(plain), "the bow stays under the crown")
	crown.visible = false
	check(_body(toy) == _body(plain), "the crown gone: cheering, the bow as ever")
	crown.visible = true
	check(_body(toy) != _body(plain), "and under it again")
	plain.free()


## Collects what is warned of.
class Warnings extends Logger:
	var said: Array[String] = []

	func _log_error(...what: Array) -> void:
		var kind: int = what[6]
		if kind == ERROR_TYPE_WARNING:
			said.append(str(what[3]) + str(what[4]))


func test_a_crown_on_a_toy_not_made_for_one_is_warned_of() -> void:
	for crowned: bool in [true, false]:
		var toy := Toy.new(Kit.new()).make(PlayerLook.new(0, "bow"), false, false, crowned)
		var heard := Warnings.new()
		OS.add_logger(heard)
		Crown.put_on(toy, Kit.new().material)
		OS.remove_logger(heard)
		eq(heard.said.size(), 0 if crowned else 1, "warnings, made for a crown %s" % crowned)
		toy.free()


func test_a_toy_posed_before_its_crown_is_put_on_keeps_both_bodies() -> void:
	var look := PlayerLook.new(0, "bow")
	var maker := Toy.new(Kit.new())
	var toy := maker.make(look, false, false, true)
	maker.pose(toy, look, true, false)
	Crown.put_on(toy, maker.material()).visible = true
	await mount(toy, SCREEN)
	var plain := maker.make(look, true)
	check(_body(toy) != _body(plain), "the bow goes under the crown")
	plain.free()


func test_an_away_toys_hat_under_the_crown_is_gray() -> void:
	var toy := await _crowned("bow", false, true)
	var colored := 0
	for c: Color in _body(toy).surface_get_arrays(0)[Mesh.ARRAY_COLOR]:
		if maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)) > 0.01:
			colored += 1
	eq(colored, 0, "no color on it")
