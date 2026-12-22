## Soft contact, with the cases of today's rally_contact_test.dart. Each car radius is 0.15 tiles, so the gap kept is
## 0.3 times the car size, and each step each of two cars moves a quarter of the overlap.
extends "res://tests/rally/rally_car_case.gd"

const Contact := preload("res://scripts/rally/rally_contact.gd")
const NEAR := 1e-9


## Cars pointing right (heading 0) at these places.
func _cars(spots: Array[Vector2i], unit: float) -> Array[RallyCar]:
	var out: Array[RallyCar] = []
	for spot in spots:
		out.append(RallyCar.new("c%d" % out.size(), spot.x * unit, spot.y * unit, 0.0))
	return out


func _at(car: RallyCar, x: float, y: float, what: String) -> void:
	near(car.x, x, NEAR, what + " x")
	near(car.y, y, NEAR, what + " y")


func test_half_of_the_overlap_is_removed_in_one_step() -> void:
	# 0.1 apart, overlap 0.2: each car moves 0.05 outward.
	var cars := _cars([Vector2i(550, 245), Vector2i(550, 255)], 0.01)
	Contact.separate_cars(cars)
	_at(cars[0], 5.5, 2.4, "first")
	_at(cars[1], 5.5, 2.6, "second")


func test_pairs_are_pushed_one_after_another_in_seat_order() -> void:
	# x = 0, 0.1, 0.2. Pair 0-1 moves 0.05 each: -0.05, 0.15. Pair 0-2 (0.25 apart) moves 0.0125: -0.0625, 0.2125.
	# Pair 1-2 (0.0625 apart) moves 0.059375: 0.090625, 0.271875.
	var cars := _cars([Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0)], 0.1)
	Contact.separate_cars(cars)
	_at(cars[0], -0.0625, 0.0, "first")
	_at(cars[1], 0.090625, 0.0, "second")
	_at(cars[2], 0.271875, 0.0, "third")


func test_cars_on_the_very_same_spot_split_along_the_first_cars_right() -> void:
	# Overlap 0.3, each moves 0.075. Heading 0 has its right at +y; heading a quarter turn has it at -x.
	var cars := _cars([Vector2i(5, 5), Vector2i(5, 5)], 1.0)
	Contact.separate_cars(cars)
	_at(cars[0], 5.0, 4.925, "heading 0, first")
	_at(cars[1], 5.0, 5.075, "heading 0, second")
	var turned := _cars([Vector2i(5, 5), Vector2i(5, 5)], 1.0)
	turned[0].heading = PI / 2.0
	Contact.separate_cars(turned)
	_at(turned[0], 5.075, 5.0, "quarter turn, first")
	_at(turned[1], 4.925, 5.0, "quarter turn, second")


func test_contact_moves_cars_but_never_their_heading_or_speed() -> void:
	var cars := _cars([Vector2i(0, 0), Vector2i(10, 0)], 0.01)
	cars[0].heading = 1.0
	cars[1].speed = 0.7
	Contact.separate_cars(cars)
	_at(cars[0], -0.05, 0.0, "moved")
	eq([cars[0].heading, cars[1].heading], [1.0, 0.0], "headings")
	eq([cars[0].speed, cars[1].speed], [1.4, 0.7], "speeds")


func test_cars_just_past_the_gap_are_left_alone() -> void:
	var cars := _cars([Vector2i(0, 0), Vector2i(31, 0)], 0.01)
	Contact.separate_cars(cars)
	_at(cars[0], 0.0, 0.0, "first")
	_at(cars[1], 0.31, 0.0, "second")


func test_at_car_size_half_the_gap_is_0_15() -> void:
	var apart := _cars([Vector2i(0, 0), Vector2i(2, 0)], 0.1)
	Contact.separate_cars(apart, 0.5)
	_at(apart[1], 0.2, 0.0, "0.2 apart is left alone")
	var cars := _cars([Vector2i(-2, 0), Vector2i(2, 0)], 0.01)
	Contact.separate_cars(cars, 0.5)
	# 0.04 apart, overlap 0.11: each moves 0.0275.
	_at(cars[0], -0.0475, 0.0, "one step")
	for i in 119:
		Contact.separate_cars(cars, 0.5)
	near(cars[1].x - cars[0].x, 0.15, 0.005, "settled gap")


func test_a_lone_car_and_an_empty_grid_are_left_alone() -> void:
	var cars := _cars([Vector2i(3, 4)], 1.0)
	Contact.separate_cars(cars)
	_at(cars[0], 3.0, 4.0, "lone car")
	Contact.separate_cars([] as Array[RallyCar])
