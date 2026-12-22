## The computer takes over a player's car in the middle of a race and hands it back. Usual speed, so 1.4 tiles a second.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const FRAME_S := 1.0 / 60.0
const AWAY_PICTURES := 600
const BACK_PICTURES := 60
## Two thirds of the 14 tiles a car cruises in the 10 s away (1.4 tiles a second).
const AWAY_GAIN_TILES := 9.0

enum Moment { GROUND, DRIFT, AIR }


func _is_at(session: RaceSession, moment: Moment) -> bool:
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	match moment:
		Moment.DRIFT:
			return car.drifting()
		Moment.AIR:
			return car.airborne()
	return session.sim.race_time_s >= 5.0 and not car.drifting() and not car.airborne()


# A race driven by a strong script, stopped at the first picture the car is in that state; null if it never is.
func _race_to(moment: Moment) -> RaceSession:
	var session := RaceSession.new(Options.new(), 21)
	var script := RallyDriver.new(RaceSession.PLAYER_ID, 1.0, 99)
	# 3600 pictures are a minute.
	for frame in 3600:
		if _is_at(session, moment):
			return session
		session.advance(FRAME_S, script.steer(session.sim))
	return null


func _spot(session: RaceSession) -> Vector2:
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	return Vector2(car.x, car.y)


func _drive(session: RaceSession, held: Steer.Kind, pictures: int) -> void:
	for i in pictures:
		session.advance(FRAME_S, held)


func _take_over_and_hand_back(moment: Moment) -> void:
	var name_of := str(Moment.find_key(moment))
	var left := _race_to(moment)
	var right := _race_to(moment)
	check(left != null and right != null, "%s: the race never got there" % name_of)
	if left == null or right == null:
		return
	var car: RallyCar = left.sim.cars[RaceSession.PLAYER_ID]
	var from := car.race_distance(left.sim.track)
	left.set_away(RaceSession.PLAYER_ID, true)
	right.set_away(RaceSession.PLAYER_ID, true)
	_drive(left, Steer.Kind.LEFT, AWAY_PICTURES)
	_drive(right, Steer.Kind.RIGHT, AWAY_PICTURES)
	eq(_spot(left), _spot(right), "%s: what the away player holds changes nothing" % name_of)
	var gained := car.race_distance(left.sim.track) - from
	check(gained >= AWAY_GAIN_TILES, "%s: the computer drove on, %.2f tiles" % [name_of, gained])
	left.set_away(RaceSession.PLAYER_ID, false)
	right.set_away(RaceSession.PLAYER_ID, false)
	_drive(left, Steer.Kind.LEFT, BACK_PICTURES)
	_drive(right, Steer.Kind.RIGHT, BACK_PICTURES)
	check(_spot(left).distance_to(_spot(right)) > 0.1, "%s: back, the player steers: %s" % [name_of, _spot(left)])


func test_the_computer_takes_over_on_the_ground_and_hands_back() -> void:
	_take_over_and_hand_back(Moment.GROUND)


func test_the_computer_takes_over_in_a_drift_and_hands_back() -> void:
	_take_over_and_hand_back(Moment.DRIFT)


func test_the_computer_takes_over_in_the_air_and_hands_back() -> void:
	_take_over_and_hand_back(Moment.AIR)
