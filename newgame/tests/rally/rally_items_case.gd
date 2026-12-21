## Base of the item and rabbit test files: the set-ups of today's rally_items_test.dart. A step there is 0.01 s with
## the car put on the item; here the car is put down and its items are updated.
extends "res://tests/rally/rally_car_case.gd"

const RallyItems := preload("res://scripts/rally/rally_items.gd")
const RallyCarItems := preload("res://scripts/rally/rally_car_items.gd")
const RallyRabbit := preload("res://scripts/rally/rally_rabbit.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")

const VISIT_DT := 0.01
const RABBIT_AT := 33.3
const NEAR := 1e-9


## Loop A's line with only these items on it.
func track_with(items: Array[ItemSpec]) -> RallyTrack:
	return RallyTrack.new("items", Data.loop_a_waypoints(), items, [], RABBIT_AT)


func one_item(kind: ItemSpec.Kind, progress: float) -> RallyTrack:
	return track_with([ItemSpec.new(kind, progress)])


## A rabbit whose first crossing starts at 1.5 + 0.5 * 12 = 7.5 s, so it stays out of the item tests.
func items_of(track: RallyTrack, car: RallyCar, size := 1.0) -> RallyCarItems:
	var rabbit: RallyRabbit = RallyRabbit.from_draw(0.5)
	return RallyCarItems.new(car, RallyItems.new(track, rabbit, size))


func put(car: RallyCar, track: RallyTrack, progress: float, lateral := 0.0) -> void:
	var p := track.point_beside(progress, lateral)
	var t := track.tangent_at(progress)
	car.x = p.x
	car.y = p.y
	car.heading = atan2(t.y, t.x)


## Puts the car on the spot and updates its items once.
func visit(items: RallyCarItems, track: RallyTrack, progress: float, lateral := 0.0) -> Array[RallyCar.Event]:
	put(items.car, track, progress, lateral)
	return items.update(VISIT_DT, 0.0, false)
