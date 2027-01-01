## Houses, floors and prizes as meshes of their own, for tests that measure one. The game puts them together in
## house.gd, from pieces.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")


## A finished house without prizes, in one surface.
static func whole(floors: Array[HouseFloor], look: PlayerLook, houses: int, paint: Material) -> ArrayMesh:
	var made := HouseMesh.new()
	made.add_base(look, houses)
	var foot := Sizes.BASE_HIGH
	for each in floors:
		foot = made.add_floor(each, look, houses, foot)
	made.add_roof(look, houses, foot)
	return made.mesh(paint)


## One floor without its prize, its foot at 0.
static func one_floor(each: HouseFloor, look: PlayerLook, houses: int, paint: Material) -> ArrayMesh:
	var made := HouseMesh.new()
	made.add_floor(each, look, houses, 0.0)
	return made.mesh(paint)


## One floor with its prize, its foot at 0; `foot` is where it would stand in its house.
static func floor_with_prize(each: HouseFloor, look: PlayerLook, houses: int, paint: Material,
		foot := Sizes.BASE_HIGH) -> ArrayMesh:
	return HousePrizes.made_floor(each, look, houses, foot).mesh(paint)


## The prize alone, where it stands in a floor at `foot` (the game asks for it only together with its floor).
static func add_prize(made: HouseMesh, each: HouseFloor, look: PlayerLook, houses: int, foot: float) -> void:
	HousePrizes._put(made, each, look, HousePrizes.prize_room(each, houses, foot), Vector2(houses, foot))
