## A player's toy in the town: Rally's head and hat on a body with feet, two arms that are nodes of their own, gray when
## its player is away, meshes made once.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const TOWN_PARTS: Array[String] = ["Body", "ArmLeft", "ArmRight"]


func _toy(look: PlayerLook, arms_up := false, away := false) -> Node3D:
	return Toy.new(Kit.new()).make(look, arms_up, away)


## The meshes are kept for good: each carried the paint of whichever town made it first, so how many paints a screen
## drew with depended on who had cheered where.
func test_every_toy_has_one_paint_whoever_made_its_mesh() -> void:
	Toy._built.clear()
	var look := PlayerLook.of_color(0)
	var calm := _toy(look)
	var other := Toy.new(Kit.new())
	var cheering := other.make(look, true)
	var away := other.make(look, false, true)
	var first := _part(calm, "Body").mesh.surface_get_material(0)
	for toy: Node3D in [calm, cheering, away]:
		for name in TOWN_PARTS:
			eq(_part(toy, name).mesh.surface_get_material(0), first, "%s: %s" % [toy.name, name])
	eq(other.material(), first, "what is put on a toy is drawn with it too")
	for toy: Node3D in [calm, cheering, away]:
		toy.free()


func _part(toy: Node3D, name: String) -> MeshInstance3D:
	var node := toy.get_node_or_null(name) as MeshInstance3D
	check(node != null, "the toy has its " + name)
	if node != null:
		return node
	var none := MeshInstance3D.new()
	none.mesh = ArrayMesh.new()
	none.name = "None"
	toy.add_child(none)
	return none


func _colors(node: MeshInstance3D) -> PackedColorArray:
	var out := PackedColorArray()
	var mesh := node.mesh as ArrayMesh
	for i in mesh.get_surface_count():
		var colors: PackedColorArray = mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
		out.append_array(colors)
	return out


func _wears(node: MeshInstance3D, color: Color) -> bool:
	for c in _colors(node):
		if absf(c.r - color.r) + absf(c.g - color.g) + absf(c.b - color.b) < 0.03:
			return true
	return false


func test_the_toy_is_a_body_and_two_arms_in_the_players_color() -> void:
	var toy := _toy(PlayerLook.of_seat(1))
	for name in TOWN_PARTS:
		_part(toy, name)
	check(_wears(_part(toy, "Body"), PlayerLook.of_seat(1).ink()), "the body wears the player's color")
	toy.free()


func test_the_arms_hang_down_and_go_up_for_the_winner() -> void:
	for up: bool in [false, true]:
		var toy := _toy(PlayerLook.of_seat(1), up)
		for name: String in ["ArmLeft", "ArmRight"]:
			# An arm's mesh runs from its shoulder, its own origin, along its +Y.
			var way := _part(toy, name).transform.basis.y
			check((way.y > 0.5) if up else (way.y < -0.3), "%s points %s: %s" % [name, "up" if up else "down", way])
		# The left arm of a toy that faces +Z goes out toward +X.
		check(_part(toy, "ArmLeft").transform.basis.y.x > 0.0, "the left arm goes out to the left")
		check(_part(toy, "ArmRight").transform.basis.y.x < 0.0, "the right arm goes out to the right")
		toy.free()


func test_an_away_toy_is_gray_all_over() -> void:
	var toy := _toy(PlayerLook.of_seat(1), false, true)
	for name in TOWN_PARTS:
		var colors := _colors(_part(toy, name))
		var colored := 0
		for c in colors:
			if maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b)) > 0.01:
				colored += 1
		check(not colors.is_empty() and colored == 0, "%s is gray: %d of %d corners colored" % [name, colored,
			colors.size()])
	toy.free()


func test_the_hat_is_the_players() -> void:
	var one := _toy(PlayerLook.new(0, "party"))
	var other := _toy(PlayerLook.new(0, "ears"))
	check(_part(one, "Body").mesh.get_faces() != _part(other, "Body").mesh.get_faces(),
		"a party hat is another shape than ears")
	one.free()
	other.free()


func test_the_same_look_shares_its_meshes() -> void:
	var one := _toy(PlayerLook.of_seat(2))
	var other := _toy(PlayerLook.of_seat(2))
	for name in TOWN_PARTS:
		var mesh := _part(one, name).mesh
		check(mesh.get_surface_count() > 0 and mesh == _part(other, name).mesh, name + " is one mesh for both")
	one.free()
	other.free()


## A second body, its hat as it goes under a crown, costs as much as the toy.
func test_only_a_toy_for_a_crown_gets_a_second_body() -> void:
	var look := PlayerLook.new(0, "bow")
	var maker := Toy.new(Kit.new())
	for crowned: bool in [false, true]:
		Toy.forget()
		# The head, the trunk and the body, twice for a crown, and the two arms.
		eq(maker.ready_steps(look, false, false, crowned).size(), 8 if crowned else 5, "steps, crowned %s" % crowned)
		maker.make(look, false, false, crowned).free()
		eq(Toy._built.size(), 4 if crowned else 3, "meshes, crowned %s" % crowned)
		eq(maker.ready_steps(look, false, false, crowned).size(), 0, "nothing left, crowned %s" % crowned)
	Toy.forget()
	maker.make(look).free()
	check(maker.ready_steps(look, false, false, true).size() > 0, "a toy seen without a crown has more to make for one")


func test_a_toy_casts_no_shadow() -> void:
	var toy := _toy(PlayerLook.of_seat(3))
	for name in TOWN_PARTS:
		eq(_part(toy, name).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, name + " casts nothing")
	toy.free()
