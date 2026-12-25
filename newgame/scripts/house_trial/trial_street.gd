## The speed trial's street: so many trophy houses, each with its player's toy on the roof, all floors built and the
## newest one apart so that it can fall in. Every kind of prize stands somewhere, and the last game's two floors are
## golden.
extends Node3D

const House := preload("res://scripts/house/house.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## Rally (its three stars, which is which prize) and then every finished statue.
const PRIZES: Array[String] = ["", "", "", "boat", "butterfly", "car", "castle", "dinosaur", "dragon", "fish",
	"house", "lighthouse", "robot", "rocket", "snowman", "sun", "tower", "tractor", "train", "tree", "windmill"]
## How far in front of the house's middle a toy stands (HouseMesh.toy_spot).
const TOY_Z := 0.4

var houses: Array[House] = []
var toys: Array[Node3D] = []
var floors: Array[Array] = []


## Builds `count` houses of `high` floors each, all at once.
func build(count: int, high: int, kit: Kit) -> void:
	var maker := Toy.new(kit)
	var places := Layout.places(count)
	for i in count:
		var look := PlayerLook.of_color(i)
		var own := floors_of(i, high)
		var house := House.new()
		add_child(house)
		house.position = places[i]
		house.build(own, look, count, true)
		var toy := maker.make(look, i % 3 == 0)
		add_child(toy)
		houses.append(house)
		toys.append(toy)
		floors.append(own)
		drop(i, 1.0, 1.0)


## The floors of house `i`, oldest first: the prizes go round through all houses, and the last two floors, the last
## game counted twice, show one prize and are golden.
static func floors_of(i: int, high: int) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	for level in high:
		var last := level >= high - 2
		var at := (i * high + (high - 2 if last else level)) % PRIZES.size()
		# The three Rally places in the list are 3, 2 and 1 stars; a statue's stars go round.
		var stars := 3 - at if at < 3 else 1 + (i + mini(level, high - 2)) % 3
		out.append(HouseFloor.of(PRIZES[at], stars, last))
	return out


func tallest() -> float:
	var out := 0.0
	for own in floors:
		out = maxf(out, Sizes.height(_typed(own)))
	return out


## House `i` while its newest floor comes: `rise` of the way the roof has lifted to make room over where the floor
## will be, `fall` of the way the floor has dropped into it, the roof coming down on it. 1 and 1 is the house settled.
func drop(i: int, rise: float, fall: float) -> void:
	var own := _typed(floors[i])
	var high := Sizes.PART * own[-1].parts()
	var top := Sizes.height(own) - Sizes.ROOF_HIGH
	var foot := top - high
	var roof := lerpf(foot, top + high, rise) - high * fall
	var newest := houses[i].get_node("Newest") as Node3D
	newest.visible = rise >= 1.0
	newest.position.y = foot + high * (1.0 - fall)
	(houses[i].get_node("Roof") as Node3D).position.y = roof
	toys[i].position = houses[i].position + Vector3(0, roof + Sizes.ROOF_HIGH, TOY_Z)


static func _typed(own: Array) -> Array[HouseFloor]:
	var out: Array[HouseFloor] = []
	out.assign(own)
	return out
