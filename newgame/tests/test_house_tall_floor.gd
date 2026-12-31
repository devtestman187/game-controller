## The last game's double entry is one golden floor twice as high (owner, Dec 31, choice "A"): as high as the two
## floors it replaces, one prize as large as that room lets it be, its stars once and large. It still counts two.
## A part is 0.656, a floor has 2 parts and one per star, the ledge under a plain floor is 0.615.
extends "res://tests/case.gd"

const HouseFloor := preload("res://scripts/house/house_floor.gd")
const HouseMesh := preload("res://scripts/house/house_mesh.gd")
const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Last := preload("res://scripts/house/house_last.gd")
const Goal := preload("res://scripts/house/house_goal.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const NEAR := 0.01
## The dark edge of a star lies at this depth, in front of everything else of a floor.
const STAR_EDGE_Z := 1.46


static func _entries(written: Array) -> Array[Entry]:
	var out: Array[Entry] = []
	for text: String in written:
		out.append(Entry.of_text(text))
	return out


func test_a_double_entry_is_one_floor_as_high_as_two() -> void:
	var floors := Entry.floors(_entries(["-1", "-3x"]))
	eq(floors.size(), 2, "floors")
	# Two floors of 3 stars were 5 parts each.
	eq(floors[-1].parts(), 10, "parts of the golden floor")
	eq([floors[0].golden, floors[-1].golden], [false, true], "golden")
	eq(HouseFloor.parts_of(floors), 13, "the house's parts, as before")


func test_the_phones_view_counts_the_tall_floor_as_two() -> void:
	var floors := Entry.floors(_entries(["-3", "-3", "-3x"]))
	# The newest three are the tall one and one more: below them stands one floor of 5 parts, 1.19 + 3.28.
	near(Layout.shown_from(floors, 3), 4.47, "under the newest three")
	near(Layout.shown_from(Entry.floors(_entries(["-3", "-3x"])), 3), 0.0, "three counted: from the ground")


func test_the_tall_floors_room_is_more_than_twice_todays() -> void:
	# Today a golden floor of 1 star: 3 parts less ledge 0.615 and beam 0.12 = 1.233.
	var room := HouseMesh.inside(HouseFloor.of("", 1, true), 4, 0.0)
	check(room.size.y >= 2.0 * 1.233, "room %s high" % room.size.y)


func test_its_stars_are_drawn_large() -> void:
	# A plain star's edge is 0.886 high (radius 0.49, five points).
	for stars in range(1, 4):
		for houses: int in [1, 8]:
			var high := _star_high(HouseFloor.of("", stars, true), houses)
			var least := 0.886 * (1.35 if houses == 1 else 1.25)
			check(high >= least, "%d stars, %d houses: a star %s high" % [stars, houses, high])
		near(_star_high(HouseFloor.of("", stars), 1), 0.886, "a plain floor's star")


func test_its_prize_is_larger_than_the_two_it_replaces() -> void:
	for case: Array in [["", 1, 1.6], ["", 2, 1.5], ["", 3, 1.15], ["castle", 1, 1.6], ["rocket", 3, 1.2]]:
		var tall := _prize_high(HouseFloor.of(case[0], case[1], true))
		# Today's golden floor was half as high: a plain one's prize is the nearest the code still draws.
		var plain := _prize_high(HouseFloor.of(case[0], case[1]))
		check(tall >= plain * float(case[2]), "%s %d stars: %s against %s" % [case[0], case[1], tall, plain])


func test_the_floor_to_come_is_one_tall_floor_that_rises_over_two_turns() -> void:
	eq(Last.FLOORS, 1, "floors to come")
	near(Last.grown(Last.RISE_AT_S + Goal.RISE_S), 0.5, "half up after one floor's time")
	near(Last.grown(Last.RISE_AT_S + 2.0 * Goal.RISE_S), 1.0, "up after two")
	# Two floors of 3 parts: 3.936.
	near(Last.lift(100.0), 3.936, "the toys stand on it")
	var made := HouseMesh.new()
	made.add_pale_floor(4, 0.0, Color.BLUE, true)
	near(made.mesh(StandardMaterial3D.new()).get_aabb().end.y, 3.936, "as high as two")


func near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < NEAR, "%s: got %s, want %s" % [what, got, want])


static func _star_high(each: HouseFloor, houses: int) -> float:
	var mesh := HouseMesh.one_floor(each, PlayerLook.of_color(0), houses, StandardMaterial3D.new())
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var low := INF
	var high := -INF
	for point in points:
		if absf(point.z - STAR_EDGE_Z) < 0.001:
			low = minf(low, point.y)
			high = maxf(high, point.y)
	return high - low


# The prize is what a floor with it has more than the floor without: its corners come after the floor's.
static func _prize_high(each: HouseFloor) -> float:
	var look := PlayerLook.of_color(0)
	var bare := HouseMesh.one_floor(each, look, 4, StandardMaterial3D.new())
	var full := HousePrizes.floor_with_prize(each, look, 4, StandardMaterial3D.new())
	var from: PackedVector3Array = bare.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var points: PackedVector3Array = full.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := AABB(points[from.size()], Vector3.ZERO)
	for i in range(from.size(), points.size()):
		box = box.expand(points[i])
	return box.size.y
