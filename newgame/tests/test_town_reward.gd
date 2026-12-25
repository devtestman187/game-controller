## A reward on its stand: the cup, the small car, the statue of a finished puzzle, and the empty stands.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Rewards := preload("res://scripts/town/town_reward.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Message := preload("res://scripts/join/message.gd")
const Finished := preload("res://scripts/shape/shape_finished_models.gd")

const TOWN_MOST := 53000
## The scenery with 4 lots, as measured for the standing town.
const SCENERY := 25526
## Kept free for the cards' stars, "+2" signs and crowns, which are not built yet.
const SIGNS_ROOM := 2000
## The house's roof and door and sun, by data/shape/house.json.
const HOUSE_WALLS := Color("#E9A23B")


func _cup() -> Reward:
	return Reward.new(Message.REWARD_CUP)


func _make(reward: Reward, newest: bool, seat := 1) -> Node3D:
	return Rewards.new(Kit.new()).make(reward, PlayerLook.of_seat(seat), newest)


func _meshes(node: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child is MeshInstance3D:
			out.append(child as MeshInstance3D)
		out.append_array(_meshes(child))
	return out


func _triangles(node: Node) -> int:
	var total := 0
	for part in _meshes(node):
		var mesh := part.mesh as ArrayMesh
		for i in mesh.get_surface_count():
			var corners := mesh.surface_get_array_index_len(i)
			total += (corners if corners > 0 else mesh.surface_get_array_len(i)) / 3
	return total


func _wears(node: Node, color: Color) -> bool:
	for part in _meshes(node):
		var mesh := part.mesh as ArrayMesh
		for i in mesh.get_surface_count():
			var colors: PackedColorArray = mesh.surface_get_arrays(i)[Mesh.ARRAY_COLOR]
			for c in colors:
				if absf(c.r - color.r) + absf(c.g - color.g) + absf(c.b - color.b) < 0.03:
					return true
	return false


# The highest point over the reward's foot.
func _high(node: Node3D) -> float:
	var out := 0.0
	for part in _meshes(node):
		var place := part.transform
		var up := part.get_parent()
		while up != null and up != node:
			place = (up as Node3D).transform * place
			up = up.get_parent()
		out = maxf(out, (place * part.mesh.get_aabb()).end.y)
	return out


func test_an_older_cup_is_the_light_one_and_the_newest_the_full_one() -> void:
	var older := _make(_cup(), false)
	var newest := _make(_cup(), true)
	var light := _triangles(older)
	# "About 800 triangles".
	check(light >= 500 and light <= 1000, "the light cup has about 800 triangles: %d" % light)
	check(_triangles(newest) > light * 2, "the full cup has far more: %d" % _triangles(newest))
	older.free()
	newest.free()


func test_a_cup_wears_the_players_color() -> void:
	for newest: bool in [true, false]:
		var cup := _make(_cup(), newest, 4)
		check(_wears(cup, PlayerLook.of_seat(4).ink()), "newest %s wears the color" % newest)
		cup.free()


func test_the_small_car_is_clearly_less_than_a_cup() -> void:
	var car := _make(Reward.new(Message.REWARD_CAR), true)
	var cup := _make(_cup(), true)
	check(_wears(car, PlayerLook.of_seat(1).ink()), "the car is the player's")
	# Clearly less: under two thirds of the cup's height.
	check(_high(car) > 6.0 and _high(car) < _high(cup) * 0.66, "car %.1f, cup %.1f high" % [_high(car), _high(cup)])
	car.free()
	cup.free()


func test_a_statue_is_the_light_size_of_the_finished_model_in_the_winners_color() -> void:
	var statue := _make(Reward.new(Message.REWARD_STATUE, "windmill"), true, 2)
	var data := Finished.load_data("windmill")
	eq(_triangles(statue), data.light_triangles, "the light size")
	var toys := statue.find_children("Toy", "MeshInstance3D", true, false)
	eq(toys.size(), 1, "one model")
	if not toys.is_empty():
		var paint := (toys[0] as MeshInstance3D).material_override as ShaderMaterial
		var ink := PlayerLook.of_seat(2).ink()
		eq(paint.get_shader_parameter("winner"), Vector4(ink.r, ink.g, ink.b, ink.a), "the winner's color")
	statue.free()


func test_a_statue_stands_still() -> void:
	var statue := _make(Reward.new(Message.REWARD_STATUE, "windmill"), true)
	var models := statue.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool:
		return n.has_method("set_lights"))
	eq(models.size(), 1, "one model")
	for model: Node in models:
		var before: float = model.get("sail_angle")
		# The engine's own call, made by hand: the headless runner draws no frames.
		model.call("_process", 1.0)
		eq(model.get("sail_angle"), before, "the sails do not turn")
	statue.free()


func test_a_puzzle_without_a_model_is_a_picture_of_its_pieces() -> void:
	# data/shape/models has no boat; the boat's puzzle file is there. The house's walls are orange.
	var statue := _make(Reward.new(Message.REWARD_STATUE, "boat"), true)
	var stand := Rewards.new(Kit.new()).stand(PlayerLook.of_seat(1))
	check(_triangles(statue) > _triangles(stand) + 20, "pieces on the stand: %d" % _triangles(statue))
	check(_high(statue) > _high(stand) + 10.0, "the picture stands upright: %.1f" % _high(statue))
	statue.free()
	stand.free()


func test_an_unknown_puzzle_is_a_bare_stand() -> void:
	var statue := _make(Reward.new(Message.REWARD_STATUE, "no_such_puzzle"), true)
	var stand := Rewards.new(Kit.new()).stand(PlayerLook.of_seat(1))
	check(_triangles(statue) > 0, "something stands there")
	eq(_triangles(statue), _triangles(stand), "the bare stand")
	statue.free()
	stand.free()


func test_a_free_lots_stand_is_wooden_and_a_players_is_in_their_color() -> void:
	var rewards := Rewards.new(Kit.new())
	var free_lot := rewards.stand()
	var mine := rewards.stand(PlayerLook.of_seat(5))
	var ink := PlayerLook.of_seat(5).ink()
	check(_wears(mine, ink), "the player's color")
	check(_wears(free_lot, Kit.WOOD), "wood")
	check(not _wears(free_lot, ink), "no player's color")
	check(_high(mine) < 10.0, "low: %.1f" % _high(mine))
	free_lot.free()
	mine.free()


func test_the_same_reward_and_look_share_their_meshes() -> void:
	for reward: Reward in [_cup(), Reward.new(Message.REWARD_CAR), Reward.new(Message.REWARD_STATUE, "windmill"),
			Reward.new(Message.REWARD_STATUE, "boat")]:
		var one := _make(reward, true)
		var other := _make(reward, true)
		var first := _meshes(one).map(func(n: MeshInstance3D) -> Mesh: return n.mesh)
		var second := _meshes(other).map(func(n: MeshInstance3D) -> Mesh: return n.mesh)
		check(not first.is_empty() and first == second, "shared: " + reward.text())
		one.free()
		other.free()


func test_no_reward_casts_a_shadow() -> void:
	for reward: Reward in [_cup(), Reward.new(Message.REWARD_CAR), Reward.new(Message.REWARD_STATUE, "windmill"),
			Reward.new(Message.REWARD_STATUE, "boat")]:
		var made := _make(reward, true)
		var parts := _meshes(made)
		check(not parts.is_empty(), "something to see: " + reward.text())
		for part in parts:
			eq(part.cast_shadow, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, reward.text() + " casts nothing")
		made.free()


func test_four_lots_of_cups_and_their_toys_fit_the_towns_triangles() -> void:
	var total := 0
	var toys := Toy.new(Kit.new())
	for seat: int in [1, 2, 3, 4]:
		var toy := toys.make(PlayerLook.of_seat(seat), seat == 1)
		total += _triangles(toy)
		toy.free()
		for newest: bool in [true, false, false, false]:
			var cup := _make(_cup(), newest, seat)
			total += _triangles(cup)
			cup.free()
	check(total > 5000 and total <= TOWN_MOST - SCENERY - SIGNS_ROOM, "toys and cups take %d" % total)
