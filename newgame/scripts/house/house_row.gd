## The lots a town was asked for, in street order, as a row of houses: how many places it has, where each house stands
## and how high they are. Numbers only.
extends RefCounted

const HousePale := preload("res://scripts/house/house_pale.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

var lots: Array[ViewLot] = []


func _init(asked: Array[ViewLot] = []) -> void:
	lots = asked


## The places the row is laid out for: every lot while a free one is shown (the lobby), else only the taken ones.
func houses() -> int:
	return clampi(lots.size() if _shows_free() else _taken_before(lots.size()), 1, Layout.HOUSES_MOST)


## Where the lot's house stands; a free lot's is not read once the party has played.
func spot_of(index: int) -> Vector3:
	var at := index if _shows_free() else mini(_taken_before(index), houses() - 1)
	return Layout.places(houses())[at]


## HouseSizes.height of the tallest house with its pale floors; a bare foundation and roof when there is none.
func tallest() -> float:
	var out := Sizes.height([] as Array[HouseFloor])
	for lot in lots:
		if not lot.free:
			out = maxf(out, Sizes.height(Entry.floors(lot.entries)) + lot.pale * HousePale.high_of(lot.pale_golden))
	return out


## The height to build up to, where a page asks for one; else 0.
func crown_at() -> float:
	var out := 0.0
	for lot in lots:
		out = maxf(out, lot.crown_at)
	return out


func _shows_free() -> bool:
	return lots.any(func(lot: ViewLot) -> bool: return lot.free and lot.unplayed)


func _taken_before(index: int) -> int:
	return lots.slice(0, index).filter(func(lot: ViewLot) -> bool: return not lot.free).size()
