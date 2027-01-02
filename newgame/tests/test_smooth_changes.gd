## The drawing between rule steps where something changes: a landing, a second race on the same screen, the big screen's
## cars, and a car the computer takes over and gives back.
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RecordedOptions := preload("res://tests/recorded_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const SIZE := Vector2i(956, 440)
const STEP_S := 1.0 / 60.0
const CLOSE := 0.001


func _world() -> RaceWorld:
	var world := RaceWorld.new()
	await mount(world, SIZE)
	return world


func _party() -> RaceSession:
	var players: Array[RacePlayer] = [RacePlayer.new("s0", 0), RacePlayer.new("s1", 1)]
	return RaceSession.new(RecordedOptions.make(), 1, players)


# Stands for one rule step that changes the race, drawn half way through: the caller then updates the picture.
func _half_way(session: RaceSession, change: Callable) -> void:
	session.blend.before_step(session.sim)
	change.call()
	session.blend.after_step(session.sim)
	session.run_for(STEP_S / 2.0)


func test_a_landing_is_drawn_between_the_air_and_the_ground() -> void:
	var world := await _world()
	var session := RaceSession.new(RecordedOptions.make(), 1)
	var car: RallyCar = session.sim.cars["you"]
	# Half way through a jump, on the flat grid: 1.6 * 0.5 + 4 * 2.2 * 0.25 = 3.0 units up.
	car.take_off(1.0, 0.5)
	_half_way(session, car.land)
	world.update(session)
	var height := world.cars["you"].position.y
	check(absf(height - 1.5) < 0.02, "height got %.3f, want 1.5" % height)
	# The shadow is 1 - 3.0 * 0.1 = 0.7 of its size up there and whole on the ground: 0.85 between, of a car drawn at
	# 0.9.
	var size := world.shadows["you"].basis.get_scale().x
	check(absf(size - 0.765) < 0.01, "shadow size got %.3f, want 0.765" % size)


# A race for one run on until a car has been drawn with its nose turned into a corner.
func _leave_a_drift_drawn(world: RaceWorld) -> void:
	var session := RaceSession.new(RecordedOptions.make(), 11)
	session.set_away("you", true)
	for i in 3600:
		session.run_for(STEP_S)
		world.update(session)
		var car: RallyCar = session.sim.cars["you"]
		if car.drifting() and car.drift_seconds() > 0.25:
			return
	check(false, "no drift in a minute")


func test_a_second_race_in_the_same_world_starts_as_a_first_one_does() -> void:
	var used := await _world()
	var fresh := await _world()
	_leave_a_drift_drawn(used)
	var sessions: Array[RaceSession] = [RaceSession.new(RecordedOptions.make(), 2), RaceSession.new(RecordedOptions.make(), 2)]
	for picture in 3:
		sessions[0].run_for(STEP_S / 2.0)
		sessions[1].run_for(STEP_S / 2.0)
		used.update(sessions[0])
		fresh.update(sessions[1])
		for id: String in fresh.cars:
			check(used.cars[id].transform.is_equal_approx(fresh.cars[id].transform),
				"picture %d: %s is drawn %s, in a first race %s" % [picture, id, used.cars[id].transform,
				fresh.cars[id].transform])
		check(used.camera.transform.is_equal_approx(fresh.camera.transform), "picture %d: the camera" % picture)


func test_a_second_race_on_the_big_screen_starts_as_a_first_one_does() -> void:
	var used := PartyView.new()
	var fresh := PartyView.new()
	await mount(used, SIZE)
	await mount(fresh, SIZE)
	var before := _party()
	before.set_away("s0", true)
	before.set_away("s1", true)
	used.show_session(before)
	for i in 600:
		before.run_for(STEP_S)
		used.update(STEP_S)
	var sessions: Array[RaceSession] = [_party(), _party()]
	used.show_session(sessions[0])
	fresh.show_session(sessions[1])
	for picture in 3:
		for id: String in fresh.cars:
			check(used.cars[id].transform.is_equal_approx(fresh.cars[id].transform),
				"picture %d: %s is drawn %s, in a first race %s" % [picture, id, used.cars[id].transform,
				fresh.cars[id].transform])
		sessions[0].run_for(STEP_S / 2.0)
		sessions[1].run_for(STEP_S / 2.0)
		used.update(STEP_S / 2.0)
		fresh.update(STEP_S / 2.0)


func test_the_big_screen_draws_its_cars_between_two_steps() -> void:
	var view := PartyView.new()
	await mount(view, SIZE)
	var session := _party()
	var one: RallyCar = session.sim.cars["s0"]
	var two: RallyCar = session.sim.cars["s1"]
	# Far apart, so that neither picture stands aside for the other.
	one.x = 3.0
	one.y = 3.0
	two.x = 11.0
	two.y = 11.0
	view.show_session(session)
	_half_way(session, func() -> void:
		one.x += 0.2
		two.x += 0.2)
	view.update(STEP_S / 2.0)
	# Half of 0.2 tiles on, at 3.2 units a tile from the middle of loop_b's board at tile 9: (3.1 - 9) * 3.2 and
	# (11.1 - 9) * 3.2.
	var first := view.cars["s0"].position.x
	var second := view.cars["s1"].position.x
	check(absf(first + 18.88) < CLOSE, "s0 drawn at x %.4f, want -18.88" % first)
	check(absf(second - 6.72) < CLOSE, "s1 drawn at x %.4f, want 6.72" % second)


func test_a_car_taken_over_and_given_back_is_drawn_without_a_leap() -> void:
	for speed: float in [1.0, 2.0]:
		var world := await _world()
		var options := RecordedOptions.make()
		options.car_speed = speed
		var session := RaceSession.new(options, 1)
		while session.countdown_left_s() > 0.0:
			session.run_for(STEP_S)
		for i in 3:
			session.run_for(STEP_S)
			world.update(session)
		var worst := 0.0
		var was := world.cars["you"].position
		for i in 40:
			# Every other picture runs no step; the change of driver comes before one of those and before one that does.
			if i == 10 or i == 25:
				session.set_away("you", i == 10)
			session.run_for(STEP_S / 2.0)
			world.update(session)
			var at := world.cars["you"].position
			# 1.4 tiles a second at speed 1, at 3.2 units a tile, for 1/120 s: 0.0373 units.
			var want := 1.4 * speed * 3.2 / 120.0
			worst = maxf(worst, absf(Vector2(at.x - was.x, at.z - was.z).length() - want))
			was = at
		check(worst <= CLOSE, "at speed %.0f a picture moved %.4f units more or less than it should" % [speed, worst])
