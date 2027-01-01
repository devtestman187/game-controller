## The trophy house's sizes in the town's units, one place for the house itself, the camera and the signs. A house
## stands with the middle of its foundation's foot at its own origin and its open side to +z.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")

## The height of one part (HouseFloor.parts), and of the front edge under each floor, which carries its stars.
const PART := 0.656
const LEDGE := 0.615
## The foundation, which carries the name and the star count.
const BASE_HIGH := 1.19
const ROOF_HIGH := 0.656
const DEEP := 3.0
## How far before the roof's middle the toy stands.
const TOY_Z := 0.4
## Up to this many houses are wide; more are narrow. A foundation is wider than its house by BASE_MORE, a roof by ROOF_MORE.
const WIDE_MOST := 4
const WIDE := 4.55
const NARROW := 3.08
const BASE_MORE := 0.62
const ROOF_MORE := 0.7


static func width(houses: int) -> float:
	return WIDE if houses <= WIDE_MOST else NARROW


## From the ground to the top of the roof, where the toy stands.
static func height(floors: Array[HouseFloor]) -> float:
	return BASE_HIGH + PART * HouseFloor.parts_of(floors) + ROOF_HIGH
