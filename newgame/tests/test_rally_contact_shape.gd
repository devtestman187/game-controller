## Cars bump by their drawn shape (H24): a turned capsule, 0.553 tiles wide and 1.193 long. Sideways overlap goes at once,
## lengthwise only softly, nobody is taken back, and walls hold the car's side.
extends "res://tests/rally/rally_car_case.gd"

const Field := preload("res://tests/rally/contact_field.gd")
const Bump := preload("res://scripts/rally/rally_bump.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const RallySettings := preload("res://scripts/rally/rally_settings.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceCars := preload("res://scripts/race/race_cars.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")

## The bottom of the left straight of loop_b, where the hedge is on the left (-) and grass on the right.
const SHIFT := Vector2(1.55, 1.8)
## The hedge's face is 1.29 - 0.18 / 3.2 = 1.234 tiles from the middle. A wheel's outer face is 0.97 + 0.225 = 1.195
## units from a car's middle, on the big screen 1.195 x 1.035 / 3.2 = 0.387 tiles: the middle may reach 0.847.
const WALL_MIDDLE_TILES := 0.847


func _bump(track: RallyTrack) -> Bump:
	var rules := RallySettings.new()
	rules.bump = true
	return Bump.new(track, rules)


func _on(track: RallyTrack, id: String, progress: float, lateral: float) -> RallyCar:
	var at := track.point_beside(progress, lateral)
	var along := track.tangent_at(progress)
	return RallyCar.new(id, at.x, at.y, atan2(along.y, along.x))


func _b() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


func _left_straight() -> float:
	return _b().nearest_progress(SHIFT.x, 4.2 + SHIFT.y)


func test_cars_side_by_side_are_apart_within_two_steps() -> void:
	# 0.25 apart, 0.553 wide: 0.303 in each other. Nose to nose along the way, so this is all sideways.
	var cars: Array[RallyCar] = [RallyCar.new("a", 5.0, 2.0, 0.0), RallyCar.new("b", 5.2, 2.25, 0.0)]
	var bump := _bump(wide())
	bump.step(DT, cars)
	bump.step(DT, cars)
	check(Field.depth(cars[0], cars[1]) <= 0.005, "still %s deep" % Field.depth(cars[0], cars[1]))
	check(cars[1].y - cars[0].y >= 0.55, "side by side, %s apart" % (cars[1].y - cars[0].y))


# Two cars on loop_b's left straight, the front one `lateral` right of the middle and 1.3 ahead, the rear one faster and
# dead behind. Both drive straight on for a second; returns how far the rear one ever went back and the front one's gain.
func _run_into(lateral: float) -> Array:
	var from := _left_straight()
	var rear := _on(_b(), "rear", from, lateral)
	var front := _on(_b(), "front", from + 1.3, lateral)
	rear.speed = 2.4
	var bump := _bump(_b())
	var cars: Array[RallyCar] = [rear, front]
	var back := 0.0
	var gained := 0.0
	var deepest := 0.0
	for i in 60:
		for car in cars:
			car.x += cos(car.heading) * car.speed * DT
			car.y += sin(car.heading) * car.speed * DT
		var was: Array[Vector2] = [Vector2(rear.x, rear.y), Vector2(front.x, front.y)]
		bump.step(DT, cars)
		back = maxf(back, -(Vector2(rear.x, rear.y) - was[0]).dot(Vector2.from_angle(rear.heading)))
		gained += (Vector2(front.x, front.y) - was[1]).dot(Vector2.from_angle(front.heading))
		deepest = maxf(deepest, Field.depth(rear, front))
	return [back, gained, deepest, _b().lateral_offset(rear.x, rear.y) - _b().lateral_offset(front.x, front.y)]


func test_the_car_behind_slides_past_to_the_freer_side_and_never_loses_way() -> void:
	for lateral: float in [0.3, -0.3]:
		var got := _run_into(lateral)
		check(got[0] <= 1e-6, "rear set back %s" % got[0])
		check(got[1] <= 0.0501, "front gained %s, cap 0.05" % got[1])
		check(got[2] <= 0.12, "%s deep at the deepest" % got[2])
		# Right of the middle the free side is the left, and the other way round.
		check(got[3] * signf(lateral) <= -0.45,"rear went %s from the front car at %s" % [got[3], lateral])


# The middle car is pushed by both neighbors, one pair after the other: parting one pair must not leave it in the other.
func test_three_cars_squeezed_side_by_side_are_all_apart_within_two_steps() -> void:
	# 0.45 apart, 0.553 wide: the middle car is 0.103 in each neighbor.
	var cars: Array[RallyCar] = [RallyCar.new("a", 5.0, 2.0, 0.0), RallyCar.new("b", 5.0, 2.45, 0.0),
		RallyCar.new("c", 5.0, 2.9, 0.0)]
	var bump := _bump(wide())
	bump.step(DT, cars)
	bump.step(DT, cars)
	for pair: Vector2i in [Vector2i(0, 1), Vector2i(1, 2)]:
		var deep := Field.depth(cars[pair.x], cars[pair.y])
		check(deep <= 0.005, "cars %d and %d still %s deep" % [pair.x, pair.y, deep])


func test_between_a_car_and_the_hedge_the_other_car_takes_the_push() -> void:
	var at := _left_straight()
	var cars: Array[RallyCar] = [_on(_b(), "a", at, -0.82), _on(_b(), "b", at, -0.55)]
	var bump := _bump(_b())
	for i in 12:
		bump.step(DT, cars)
	var a_out := -_b().lateral_offset(cars[0].x, cars[0].y)
	check(a_out <= WALL_MIDDLE_TILES + 0.002, "a's side in the hedge, middle %s out" % a_out)
	check(Field.depth(cars[0], cars[1]) <= 0.005, "still %s deep" % Field.depth(cars[0], cars[1]))


func test_the_hedge_holds_a_cars_side_not_its_middle() -> void:
	var car := _on(_b(), "a", _left_straight(), -0.4)
	var most := 0.0
	for i in 60:
		car.step(DT, Steer.Kind.LEFT if i < 40 else Steer.Kind.NONE, _b())
		most = maxf(most, -_b().lateral_offset(car.x, car.y))
	check(car.edges.wall_hits > 0, "never met the hedge")
	check(most <= WALL_MIDDLE_TILES + 0.002, "middle %s out, its wheel in the hedge" % most)
	check(most >= WALL_MIDDLE_TILES - 0.03, "held %s out, far short of the hedge" % most)


func test_the_touching_shape_is_nine_tenths_of_the_car_drawn_on_the_big_screen() -> void:
	# Today's car body, the measure the shape was made from.
	var body := Meshes.body_mesh("", Color.BLUE).get_aabb()
	var drawn := Vector2(body.size.x, body.size.z) * PartyView.CAR_SCALE / 3.2
	near(PartyView.CAR_SCALE, 1.035, 1e-6, "big screen, a tenth under 1.15")
	near(2.0 * Rules.CAR_CONTACT_HALF_WIDE_TILES, 0.9 * drawn.x, 0.006, "wide")
	near(2.0 * Rules.CAR_CONTACT_HALF_LONG_TILES, 0.9 * drawn.y, 0.006, "long")


# Each vehicle with its wheels. Today's whole car is 2.48 by 4.11 and the shape 1.71 by 3.6 of its units: 0.69 of the
# width and 0.88 of the length. No vehicle is larger than that car, and none so small that the shape sticks out far.
func test_the_touching_shape_against_all_eight_vehicles() -> void:
	for animal: String in PlayerLook.ANIMALS:
		var box := Meshes.body_mesh(animal, Color.BLUE).get_aabb()
		for at in Table.of(animal).wheels:
			box = box.merge(at * RaceCars.wheel_mesh().get_aabb())
		var drawn := Vector2(box.size.x, box.size.z) * PartyView.CAR_SCALE / 3.2
		var wide := 2.0 * Rules.CAR_CONTACT_HALF_WIDE_TILES / drawn.x
		var long := 2.0 * Rules.CAR_CONTACT_HALF_LONG_TILES / drawn.y
		print("CONTACT %s wide %.2f long %.2f" % [animal, wide, long])
		check(wide >= 0.66 and wide <= 0.76, "%s: the shape is %.2f of its width" % [animal, wide])
		check(long >= 0.86 and long <= 0.95,"%s: the shape is %.2f of its length" % [animal, long])


func test_the_race_for_one_draws_its_cars_a_tenth_smaller_too() -> void:
	var session := RaceSession.new(RaceSession.Options.new(), 1)
	var world := RaceWorld.new(1.0)
	world.update(session)
	var car := world.get_node(RaceSession.PLAYER_ID) as Node3D
	near(car.transform.basis.get_scale().x, 0.9, 1e-5, "alone")
	world.free()


func test_no_car_waits_in_another_on_the_start_grid() -> void:
	# The game's track (loop_a's pairs of rows are the old game's, held by its traces).
	var cars: Array[RallyCar] = []
	cars.assign(RaceSession.new(RaceSession.Options.new(), 3).sim.cars.values())
	for i in cars.size():
		for j in range(i + 1, cars.size()):
			check(Field.depth(cars[i], cars[j]) <= 0.0, "cars %d and %d" % [i, j])


# The numbers set before building. Today's cars, measured the same way: overlap seen 37% of the time, for up to 2.6 s,
# and the slowest car kept 0.944 of its own pace alone; at most 3% worse than that is 0.916. At most 40 bumps a race.
func test_four_cars_get_on_with_each_other() -> void:
	var got := Field.run(6)
	check(got.steps > 6 * 1000, "races cut short: %d steps" % got.steps)
	check(got.share() <= 0.03, "overlap seen %.4f of the time" % got.share())
	check(got.longest_s <= 0.3, "an overlap lasted %.3f s" % got.longest_s)
	check(got.stuck == 0, "%d times stuck over 1 s" % got.stuck)
	check(got.bumps_most <= 40, "%d bumps in a race" % got.bumps_most)
	check(got.worst_pace >= 0.916, "slowest car at %.4f of its own pace" % got.worst_pace)
