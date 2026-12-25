## A player's toy in the town: Rally's head and hat on a body with feet, two arms that are nodes of their own, gray when
## its player is away, meshes made once.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const TOWN_PARTS: Array[String] = ["Body", "ArmLeft", "ArmRight"]


func _toy(look: PlayerLook, arms_up := false, away := false) -> Node3D:
	return Toy.new(Kit.new()).make(look, arms_up, away)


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


func test_a_toy_casts_no_shadow() -> void:
	var toy := _toy(PlayerLook.of_seat(3))
	for name in TOWN_PARTS:
		eq(_part(toy, name).cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, name + " casts nothing")
	toy.free()
