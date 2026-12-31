## A player's stand-in driver only keeps its clock while the player is there, and takes over from the race as it is.
## Usual speed, so 1.4 tiles a second.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyDriver := preload("res://scripts/rally/rally_driver.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const SteeringHelp := preload("res://scripts/rally/steering_help.gd")

const FRAME_S := 1.0 / 60.0
## Pictures the computer drives, and then the player: 3 s and 1 s.
const AWAY_PICTURES := 180
const BACK_PICTURES := 60
## Two thirds of the 4.2 tiles a car cruises in the 3 s away.
const AWAY_GAIN_TILES := 2.8


## Counts what is asked about the road.
class CountingTrack extends "res://scripts/rally/rally_track.gd":
	var asked := 0

	func length() -> float:
		asked += 1
		return super()

	func point_at(progress: float) -> RallyVec:
		asked += 1
		return super(progress)

	func tangent_at(progress: float) -> RallyVec:
		asked += 1
		return super(progress)

	func point_beside(progress: float, lateral: float) -> RallyVec:
		asked += 1
		return super(progress, lateral)

	func nearest_progress(x: float, y: float) -> float:
		asked += 1
		return super(x, y)

	func distance_to_centerline(x: float, y: float) -> float:
		asked += 1
		return super(x, y)

	func lateral_offset(x: float, y: float) -> float:
		asked += 1
		return super(x, y)


# Drives `pictures` with a strong script at the wheel of the player's car.
func _play(session: RaceSession, script: RallyDriver, pictures: int) -> void:
	for i in pictures:
		session.advance(FRAME_S, script.steer(session.sim))


# A race 5 s past "Go", with the player on the ground in the middle of a lap and not drifting.
func _race_under_way() -> RaceSession:
	var session := RaceSession.new(Options.new(), 21)
	var script := RallyDriver.new(RaceSession.PLAYER_ID, 1.0, 99)
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	# 3600 pictures are a minute.
	for frame in 3600:
		if session.sim.race_time_s >= 5.0 and not car.drifting() and not car.airborne():
			break
		_play(session, script, 1)
	return session


func _stand_in(session: RaceSession) -> RallyDriver:
	return session._stand_ins[RaceSession.PLAYER_ID]


# What the car gets in the first step after its player left.
func _first_input(session: RaceSession) -> Steer.Kind:
	session.set_away(RaceSession.PLAYER_ID, true)
	return session._step_inputs()[RaceSession.PLAYER_ID]


func _gain(session: RaceSession) -> float:
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	var from := car.race_distance(session.sim.track)
	for i in AWAY_PICTURES:
		session.advance(FRAME_S, Steer.Kind.NONE)
	return car.race_distance(session.sim.track) - from


func test_the_stand_ins_of_present_players_ask_the_track_nothing() -> void:
	var players: Array[RacePlayer] = []
	for id: String in ["a", "b", "c", "d"]:
		players.append(RacePlayer.new(id))
	var session := RaceSession.new(Options.new(), 21, players)
	# 6 s: past the countdown, so a driver that steers would look at the road.
	for i in 360:
		session.run_for(FRAME_S)
	var road := session.sim.track
	var counting := CountingTrack.new(road.id, road.waypoints, road.items, road.corners, road.rabbit_progress)
	counting.ramps = road.ramps
	session.sim.track = counting
	session._step_inputs()
	eq(counting.asked, 0, "questions to the track with all four there")


func test_taking_over_in_the_middle_of_a_lap_starts_without_a_lapse_and_drives_on() -> void:
	var session := _race_under_way()
	_first_input(session)
	var until: float = _stand_in(session)._lapse_until_s
	check(until <= session.sim.time_s, "a lapse from the first step, until %.2f s" % until)
	var gained := _gain(session)
	check(gained >= AWAY_GAIN_TILES, "drove on %.2f tiles" % gained)


func test_taking_over_a_second_time_starts_without_a_lapse_or_an_old_steer() -> void:
	var session := _race_under_way()
	var script := RallyDriver.new(RaceSession.PLAYER_ID, 1.0, 99)
	session.set_away(RaceSession.PLAYER_ID, true)
	# Left as the computer has decided to turn, so that there is a steer to carry over; a minute at the most.
	var waiting := _stand_in(session)._queue
	for i in 3600:
		session.advance(FRAME_S, Steer.Kind.NONE)
		if i >= AWAY_PICTURES and not waiting.is_empty() and waiting.back() != Steer.Kind.NONE:
			break
	check(not waiting.is_empty() and waiting.back() != Steer.Kind.NONE, "a turn was waiting when the player came back")
	session.set_away(RaceSession.PLAYER_ID, false)
	_play(session, script, BACK_PICTURES)
	# The reaction delay: nothing is decided yet on the first step, so nothing is held.
	eq(_first_input(session), Steer.Kind.NONE, "the first steer of the second time")
	var until: float = _stand_in(session)._lapse_until_s
	check(until <= session.sim.time_s, "a lapse from the first step, until %.2f s" % until)
	var gained := _gain(session)
	check(gained >= AWAY_GAIN_TILES, "drove on %.2f tiles" % gained)


func test_a_drift_the_stand_in_began_is_gone_when_it_takes_over_again() -> void:
	var session := _race_under_way()
	session.set_away(RaceSession.PLAYER_ID, true)
	# A minute at the most for the computer to start a drift.
	for i in 3600:
		if _stand_in(session)._drift_corner != null:
			break
		session.advance(FRAME_S, Steer.Kind.NONE)
	check(_stand_in(session)._drift_corner != null, "the computer never drifted")
	session.set_away(RaceSession.PLAYER_ID, false)
	session.advance(FRAME_S, Steer.Kind.NONE)
	eq(_first_input(session), Steer.Kind.NONE, "the first steer after the drift")
	check(_stand_in(session)._drift_corner == null, "the old drift is still on")


func test_taking_over_from_a_player_in_a_drift_drives_on() -> void:
	var session := _race_under_way()
	var script := RallyDriver.new(RaceSession.PLAYER_ID, 1.0, 99)
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	for i in 3600:
		if car.drifting():
			break
		_play(session, script, 1)
	check(car.drifting(), "the player never drifted")
	_first_input(session)
	var until: float = _stand_in(session)._lapse_until_s
	check(until <= session.sim.time_s, "a lapse from the first step, until %.2f s" % until)
	var gained := _gain(session)
	check(gained >= AWAY_GAIN_TILES, "drove on %.2f tiles" % gained)


# How far the player's drifting car turns in one step, with whoever holds the wheel as the session has it.
func _drift_turn(away: bool) -> float:
	var session := _race_under_way()
	var car: RallyCar = session.sim.cars[RaceSession.PLAYER_ID]
	car._drift_dir = Steer.Kind.RIGHT
	car._held = Steer.Kind.RIGHT
	session.set_away(RaceSession.PLAYER_ID, away)
	session._step_inputs()
	var before := car.heading
	car.step(FRAME_S, Steer.Kind.RIGHT, session.sim.track, SteeringHelp.Help.OFF)
	return car.heading - before


func test_a_stand_in_drifts_as_a_computer_car_and_a_player_as_a_player() -> void:
	# The rules: a player's drifting car turns at 0.85 of the full rate, a computer car's at 0.4.
	var player := _drift_turn(false)
	var stand_in := _drift_turn(true)
	check(player > 0.0, "the player's car did not turn")
	check(absf(stand_in / player - 0.4 / 0.85) < 1e-6, "the stand-in turns %s of the player's %s" % [
		stand_in / player, player])


func test_what_the_stand_in_was_in_the_middle_of_is_dropped_while_the_player_is_there() -> void:
	var session := _race_under_way()
	var driver := _stand_in(session)
	# A player who is back for one step only: a lapse, a turn back and a stuck mark would all still count.
	driver._lapse_until_s = session.sim.time_s + 0.3
	driver._lapse_steer = Steer.Kind.RIGHT
	driver._back_turn = Steer.Kind.LEFT
	driver._stuck_from_s = 0.001
	driver._stuck_from_tiles = 1000.0
	driver._queue.append(Steer.Kind.RIGHT)
	driver._queue_s.append(0.0)
	driver._out = Steer.Kind.LEFT
	session.advance(FRAME_S, Steer.Kind.NONE)
	eq(driver._lapse_until_s, 0.0, "the lapse")
	eq(driver._back_turn, Steer.Kind.NONE, "the turn back")
	eq(driver._stuck_from_s, 0.0, "the stuck mark")
	eq(driver._queue.size(), 0, "decisions waiting")
	eq(driver._out, Steer.Kind.NONE, "the steer held")
