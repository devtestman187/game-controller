## "Colorblind mode" changes the set of player colors while houses stand: a house built again wears the new colors on
## every corner that is its player's, the cup's, the car's and the statue's too, and the old ones again on the way back.
extends "res://tests/case.gd"

const House := preload("res://scripts/house/house.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

## Orange: its two sets are far enough apart that no shade of the one is taken for the other.
const ORANGE := 1
const HOUSES := 4
## A baked shade darkens a color to this at the least.
const SHADE_LEAST := 0.4
## One step of 8-bit color and a half.
const NEAR := 0.006


func test_a_rally_floor_gives_cup_and_car_the_new_color_and_back() -> void:
	_flips(HouseFloor.of("", 3), ["cup", "car"])


func test_a_statue_floor_takes_the_new_color_and_back() -> void:
	_flips(HouseFloor.of("castle", 3), ["statue", "statue"])


# The house has a plain floor and `top` as its newest, apart. `halves` names what stands left and right in it.
func _flips(top: HouseFloor, halves: Array[String]) -> void:
	var floors: Array[HouseFloor] = [HouseFloor.of("", 1), top]
	var look := PlayerLook.new(ORANGE)
	var old := PlayerColors.of_set(PlayerColors.EVERYONE, ORANGE)
	var new := PlayerColors.of_set(PlayerColors.RED_GREEN, ORANGE)
	var house := House.new()
	house.build(floors, look, HOUSES, true)
	var first := _prize(house, top, look)
	_wears(first, old, halves, "set 0")
	PlayerColors.use(PlayerColors.RED_GREEN)
	house.build(floors, look, HOUSES, true)
	_wears(_prize(house, top, look), new, halves, "set 1")
	for node_name: String in ["Body", "Newest", "Roof"]:
		var colors := _colors(house, node_name)
		eq(_shades(colors, old), 0, "set 1: corners of the old color in " + node_name)
		check(_shades(colors, new) > 0, "set 1: the new color in " + node_name)
	PlayerColors.use(PlayerColors.EVERYONE)
	house.build(floors, look, HOUSES, true)
	var back := _prize(house, top, look)
	eq(back[1], first[1], "set 0 again: the prize's colors")
	house.free()


# Each half of the prize has corners of `ink`.
func _wears(prize: Array, ink: Color, halves: Array[String], what: String) -> void:
	var points: PackedVector3Array = prize[0]
	var colors: PackedColorArray = prize[1]
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	for side in 2:
		var half := PackedColorArray()
		for i in points.size():
			if int(points[i].x > box.get_center().x) == side:
				half.append(colors[i])
		check(_shades(half, ink) > 0, "%s: no %s corner in the %s" % [what, ink.to_html(), halves[side]])


# [points, colors] of the newest floor's prize: what the floor's mesh has over the bare frame's corners.
func _prize(house: House, top: HouseFloor, look: PlayerLook) -> Array:
	var bare := HouseMesh.one_floor(top, look, HOUSES, StandardMaterial3D.new())
	var bare_points: PackedVector3Array = bare.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var from := bare_points.size()
	var arrays := (house.get_node("Newest") as MeshInstance3D).mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	return [points.slice(from), colors.slice(from)]


func _colors(house: House, node_name: String) -> PackedColorArray:
	return (house.get_node(node_name) as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]


# How many colors are `ink`, as it is or in a baked shade.
func _shades(colors: PackedColorArray, ink: Color) -> int:
	var sum := 0
	for c in colors:
		var k := c.r / ink.r
		if k >= SHADE_LEAST and k <= 1.0 + NEAR and absf(c.g - ink.g * k) < NEAR and absf(c.b - ink.b * k) < NEAR:
			sum += 1
	return sum
