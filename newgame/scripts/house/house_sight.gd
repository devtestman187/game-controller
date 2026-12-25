## How the trophy house's camera sees into a floor, as three slopes: how far a line of sight moves down, up or sideways
## for each unit it goes back from the front edges. A prize fitted by them is behind no ledge, beam, roof or pillar.
## The camera looks 6 degrees down from the front, 48 units away, at the middle of the tallest house's height.
extends RefCounted

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")

const FAR := 48.0
const DOWN_DEG := 6.0
## The edge that stands furthest forward, the roof's awning (z): the front of every other edge is just behind it.
const EDGE_Z := 1.48
## The most floors a house gets (7 games, the last one counting twice), which gives the highest eye.
const FLOORS_MOST := 8
## From one house's middle to the next, up to Sizes.WIDE_MOST houses and above it: the further out a house stands,
## the more its pillars hide of one side.
const APART_WIDE := 6.5
const APART_NARROW := 4.75


## (down, up, sideways) for the floor standing at `foot` in a row of `houses`, each 0 or more. Down counts from the
## highest eye there can be; up from the lowest one, that of a row in which this house is the tallest.
static func slopes(each: HouseFloor, houses: int, foot: float) -> Vector3:
	var low := maxf(foot, Sizes.BASE_HIGH)
	var top := HouseMesh.floor_top(each, low)
	var ceiling := top - (HouseMesh.HEADER if each.golden else 0.0)
	var rise := FAR * sin(deg_to_rad(DOWN_DEG))
	var away := FAR * cos(deg_to_rad(DOWN_DEG)) - EDGE_Z
	var most_parts := FLOORS_MOST * (HouseFloor.PARTS_BARE + HouseFloor.STARS_MOST)
	var eye_high := (Sizes.BASE_HIGH + Sizes.PART * most_parts + Sizes.ROOF_HIGH) * 0.5 + rise
	var eye_low := (top + Sizes.ROOF_HIGH) * 0.5 + rise
	var across := (houses - 1) * 0.5 * (APART_WIDE if houses <= Sizes.WIDE_MOST else APART_NARROW)
	var half := HouseMesh.inside(each, houses, low).size.x * 0.5
	return Vector3(maxf(0.0, eye_high - ceiling), maxf(0.0, low + Sizes.LEDGE - eye_low),
		maxf(0.0, across - half)) / away
