## The hit look's numbers: how a hit car leans and is pressed flat, how its sparks last, and which car gets the look.
## Expected values are worked out by hand; the smoothstep is 3x*x - 2x*x*x (x*x*(3 - 2x) for x in 0..1).
extends "res://tests/case.gd"

const HitLook := preload("res://scripts/race/race_hit_look.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallySim := preload("res://scripts/rally/rally_sim.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

## Float slack for hand-worked numbers (dimensionless).
const TOL := 1e-6
## Pictures a second the two frame rates of the test use.
const FPS_LOW := 30
const FPS_HIGH := 120


func _session() -> RaceSession:
	return RaceSession.new(Options.new(), 1)


func _bump(bumper: String, bumped: String) -> RallySimEvent:
	var event := RallySimEvent.new(bumper, RallyCar.Event.BUMP)
	event.other_id = bumped
	return event


func _near(got: float, want: float, what: String) -> void:
	check(absf(got - want) < TOL, "%s: got %s, want %s" % [what, got, want])


# Press of the car "cpu1" after a bump by "you" at time 0, drawn at `fps` pictures a second up to `at_s`.
func _press_at(fps: int, at_s: float) -> float:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [_bump("you", "cpu1")], 0.0)
	for i in roundi(at_s * float(fps)):
		look.update(sim, [], float(i + 1) / float(fps))
	return look.press_of("cpu1")


func test_away_of_leans_the_hit_car_away_from_the_side_and_the_nose_or_tail() -> void:
	# Heading 0 points along +x, so the car's right is +y. Bumper on the left (y = -1) pushes the car right.
	eq(HitLook.away_of(Vector2(0, -1), Vector2(0, 0), 0.0), Vector2(1, 0), "hit from the left leans right")
	eq(HitLook.away_of(Vector2(0, 1), Vector2(0, 0), 0.0), Vector2(-1, 0), "hit from the right leans left")
	eq(HitLook.away_of(Vector2(-1, 0), Vector2(0, 0), 0.0), Vector2(0, 1), "hit from behind nods along the length")
	eq(HitLook.away_of(Vector2(1, 0), Vector2(0, 0), 0.0), Vector2(0, -1), "hit from in front nods back")


func test_the_first_picture_is_pressed_40_percent_then_fully_at_50_ms_then_gone_at_250_ms() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [], 0.0)
	look.hit("you", "cpu1", Vector2(1, 0))
	_near(look.press_of("cpu1"), 0.4, "press at the hit")
	look.update(sim, [], 0.05)
	_near(look.press_of("cpu1"), 1.0, "press at 50 ms")
	look.update(sim, [], 0.25)
	eq(look.looks.has("cpu1"), false, "look removed at 250 ms")


func test_basis_keeps_road_contact_flat_and_lifts_the_top_by_the_press_and_tilts_it_away() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [], 0.0)
	look.hit("you", "cpu1", Vector2(1, 0))
	look.update(sim, [], 0.05)
	# Height 0.75 = 1 - 0.25 * 1 at the peak; the top moves by tan(20 deg) * 0.75 toward +x.
	var top := look.basis_of("cpu1") * Vector3(0, 1, 0)
	_near(top.y, 0.75, "top height at the peak")
	_near(top.x, tan(deg_to_rad(20.0)) * 0.75, "top leans toward +x")
	var road := look.basis_of("cpu1") * Vector3(0.5, 0, 2)
	_near(road.y, 0.0, "a point on the road stays on the road")
	eq(look.basis_of("nobody"), Basis.IDENTITY, "no look gives the identity")


func test_a_second_hit_takes_over_from_the_current_picture_without_a_jump() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [], 0.0)
	look.hit("you", "cpu1", Vector2(1, 0))
	look.update(sim, [], 0.1)
	# At 0.1 s: (0.1 - 0.05) / 0.2 = 0.25; smoothstep 0.25 * 0.25 * 2.5 = 0.15625; back = 1 - 0.15625 = 0.84375.
	var press_before := look.press_of("cpu1")
	var lean_before := look.lean_of("cpu1")
	_near(press_before, 0.84375, "press 100 ms in")
	look.hit("cpu2", "cpu1", Vector2(0, 1))
	_near(look.press_of("cpu1"), press_before, "press right after the second hit")
	check(look.lean_of("cpu1").distance_to(lean_before) < TOL, "lean right after the second hit is the same")
	look.update(sim, [], 0.15)
	_near(look.press_of("cpu1"), 1.0, "press 50 ms after the second hit")
	check(look.lean_of("cpu1").distance_to(Vector2(0, 1)) < TOL, "lean goes to the second hit's away")


func test_the_numbers_are_the_same_at_30_and_120_pictures_a_second() -> void:
	# 0.1 s: back = 0.84375 (see the second-hit test). 0.2 s: (0.2 - 0.05) / 0.2 = 0.75, smoothstep 0.84375, back 0.15625.
	_near(_press_at(FPS_LOW, 0.1), 0.84375, "30 fps at 0.1 s")
	_near(_press_at(FPS_HIGH, 0.1), 0.84375, "120 fps at 0.1 s")
	_near(_press_at(FPS_LOW, 0.2), 0.15625, "30 fps at 0.2 s")
	_near(_press_at(FPS_HIGH, 0.2), 0.15625, "120 fps at 0.2 s")


func test_a_bump_event_lights_the_hit_car_not_the_bumper_and_makes_one_burst() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [_bump("you", "cpu1")], 0.0)
	eq(look.looks.has("cpu1"), true, "the hit car has a look")
	eq(look.looks.has("you"), false, "the bumper has no look")
	eq(look.bursts.size(), 1, "one burst for one bump")
	eq(look.bursts[0].start_s, 0.0, "burst starts at the hit")


func test_a_mutual_bump_gives_two_looks_and_one_burst() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [_bump("you", "cpu1"), _bump("cpu1", "you")], 0.0)
	eq(look.looks.size(), 2, "both cars have a look")
	eq(look.bursts.size(), 1, "one burst for the pair")


func test_a_paused_picture_changes_nothing() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [_bump("you", "cpu1")], 0.0)
	look.update(sim, [_bump("you", "cpu1")], 0.0)
	look.update(sim, [], 0.0)
	eq(look.looks.size(), 1, "still one look")
	eq(look.bursts.size(), 1, "still one burst")
	_near(look.press_of("cpu1"), 0.4, "press unchanged by a paused picture")


func test_sparks_are_gone_after_0_3_s() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [_bump("you", "cpu1")], 0.0)
	look.update(sim, [], 0.29)
	eq(look.bursts.size(), 1, "sparks still fly at 0.29 s")
	look.update(sim, [], 0.3)
	eq(look.bursts.size(), 0, "sparks gone at 0.3 s")


func test_race_over_clears_looks_and_bursts() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [_bump("you", "cpu1")], 0.0)
	eq(look.looks.size(), 1, "a look exists while racing")
	sim.phase = RallySim.Phase.FINISHED
	look.update(sim, [], 0.05)
	eq(look.looks.size(), 0, "race over clears the looks")
	eq(look.bursts.size(), 0, "race over clears the bursts")


func test_four_cars_hit_at_once_give_four_looks() -> void:
	var sim := _session().sim
	var look := HitLook.new()
	look.update(sim, [_bump("cpu1", "cpu2"), _bump("cpu2", "cpu3"), _bump("cpu3", "you"), _bump("you", "cpu1")], 0.0)
	eq(look.looks.size(), 4, "four hit cars, four looks")
	eq(look.bursts.size(), 4, "four different pairs, four bursts")
