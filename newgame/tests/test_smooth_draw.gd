## What is drawn between two rule steps: each car, and the race for one's camera, stand between the car's last two
## steps by the time not used yet. The start straight runs up the board (toward -z), a tile is 3.2 units, and a car holds
## 1.4 tiles a second there at speed 1, so it covers 4.48 units a second, and twice that at speed 2.
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Steer := preload("res://scripts/rally/steer.gd")

const SIZE := Vector2i(956, 440)
const UNITS_PER_S := 4.48
const STEP_S := 1.0 / 60.0
const SPEEDS: Array[float] = [1.0, 2.0]
## The drawing is exact to float rounding; this is 1.3 percent of a step's move at speed 1, and a smaller share above.
const CLOSE := 0.001


func _world() -> RaceWorld:
	var world := RaceWorld.new()
	await mount(world, SIZE)
	return world


# A race for one just past Go, the player holding nothing, so their car runs straight up the start straight. It is on
# loop_a, whose straight is long enough for that; loop_b's bend is 0.4 tiles past its line.
func _off(world: RaceWorld, speed: float) -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_a"
	options.car_speed = speed
	var session := RaceSession.new(options, 1)
	while session.countdown_left_s() > 0.0:
		session.advance(STEP_S, Steer.Kind.NONE)
	_send_the_others_away(session)
	for i in 3:
		session.advance(STEP_S, Steer.Kind.NONE)
		world.update(session)
	return session


# Puts the computer's cars half a loop on, so that none can touch the player's and push it off its steady run.
func _send_the_others_away(session: RaceSession) -> void:
	var track := session.sim.track
	var you: RallyCar = session.sim.cars["you"]
	var across := track.nearest_progress(you.x, you.y) + track.length() / 2.0
	for id: String in session.sim.cars:
		if id != "you":
			var at := track.point_beside(across, 0.0)
			session.sim.cars[id].x = at.x
			session.sim.cars[id].y = at.y
			across += 1.0


# The point of the road the camera goes by, up the board: it stands 12 units behind that point, the way it looks, however
# far it has turned toward the bend ahead.
func _camera_spot(world: RaceWorld) -> float:
	var way := -world.camera.basis.z
	return world.camera.position.z + 12.0 * Vector2(way.x, way.z).normalized().y


# Draws one picture of `passed_s` and returns how far up the board the car and the camera's spot moved.
func _picture(world: RaceWorld, session: RaceSession, passed_s: float) -> Vector2:
	var car_z := world.cars["you"].position.z
	var camera_z := _camera_spot(world)
	session.advance(passed_s, Steer.Kind.NONE)
	world.update(session)
	return Vector2(car_z - world.cars["you"].position.z, camera_z - _camera_spot(world))


func test_uneven_pictures_move_the_car_and_camera_by_the_time_passed() -> void:
	for speed in SPEEDS:
		var world := await _world()
		var session := _off(world, speed)
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var worst := Vector2.ZERO
		# 40 pictures at speed 1 end short of the line, where the road's middle is no longer straight under the car's
		# path. A faster car covers that road in as many times fewer: 20 pictures at speed 2.
		for i in roundi(40.0 / speed):
			var passed := STEP_S + rng.randfn(0.0, 0.001)
			var move := _picture(world, session, passed)
			worst = worst.max((move - Vector2.ONE * UNITS_PER_S * speed * passed).abs())
			check(world.shadows["you"].position.z == world.cars["you"].position.z, "shadow left behind")
		check(worst.x <= CLOSE, "car at speed %.0f: off by %.4f units at worst" % [speed, worst.x])
		check(worst.y <= CLOSE, "camera at speed %.0f: off by %.4f units at worst" % [speed, worst.y])


func test_at_120_pictures_a_second_the_car_moves_in_every_picture() -> void:
	for speed in SPEEDS:
		var world := await _world()
		var session := _off(world, speed)
		var worst := 0.0
		# 60 pictures at speed 1; the same road takes 30 at speed 2.
		for i in roundi(60.0 / speed):
			var move := _picture(world, session, STEP_S / 2.0)
			# Half a step: 4.48 / 120 = 0.0373 units at speed 1.
			worst = maxf(worst, absf(move.x - UNITS_PER_S * speed / 120.0))
		check(worst <= CLOSE, "at speed %.0f: off by %.4f units at worst" % [speed, worst])


func test_after_a_stall_the_car_is_drawn_no_further_back() -> void:
	for speed in SPEEDS:
		var world := await _world()
		var session := _off(world, speed)
		_picture(world, session, STEP_S * 1.5)
		var move := _picture(world, session, 0.5)
		# Six steps are made up (0.1 s); the picture was half a step behind the last one and is now a whole one: 5.5 steps,
		# 0.4107 units at speed 1.
		var want := 5.5 * UNITS_PER_S * speed * STEP_S
		check(absf(move.x - want) < CLOSE, "at speed %.0f: moved %.4f units, want %.4f" % [speed, move.x, want])


# Stands for one rule step that takes the player's car from one state to another, drawn half way through.
func _half_way(world: RaceWorld, session: RaceSession, change: Callable) -> void:
	session.blend.before_step(session.sim)
	change.call(session.sim.cars["you"])
	session.blend.after_step(session.sim)
	session.run_for(STEP_S / 2.0)
	world.update(session)


func test_a_heading_is_drawn_the_short_way_round() -> void:
	var world := await _world()
	var session := RaceSession.new(Options.new(), 1)
	var car: RallyCar = session.sim.cars["you"]
	car.heading = PI - 0.1
	_half_way(world, session, func(c: RallyCar) -> void: c.heading = 0.1 - PI)
	var nose := -world.cars["you"].basis.z.normalized()
	check(nose.distance_to(Vector3(-1, 0, 0)) < 0.01, "nose got %s, want (-1, 0, 0)" % nose)


func test_a_takeoff_is_drawn_between_the_ramp_and_the_air() -> void:
	# The world is the lone race's, which draws the default track; the takeoff is at that track's first ramp.
	var world := await _world()
	var session := RaceSession.new(Options.new(), 1)
	var car: RallyCar = session.sim.cars["you"]
	var ramp := session.sim.track.ramps[0]
	# 0.2 tiles short of the first lip the slope is 1.6 * (1 - 0.2 / 0.9375) = 1.259 units high.
	var lip := session.sim.track.point_beside(ramp.lip_progress - 0.2, 0.5 * ramp.side)
	car.x = lip.x
	car.y = lip.y
	# Half way through a jump the height is 1.6 * 0.5 + 4 * 2.2 * 0.25 = 3.0 units.
	_half_way(world, session, func(c: RallyCar) -> void: c.take_off(1.0, 0.5))
	var height := world.cars["you"].position.y
	check(absf(height - 2.13) < 0.02, "height got %.3f, want 2.13" % height)
	# The shadow goes from the slope, 1.26, to the ground, 0: 0.63, and lies 0.11 over it.
	var shade := world.shadows["you"].position.y
	check(absf(shade - 0.74) < 0.02, "shadow got %.3f, want 0.74" % shade)


func test_drawing_changes_nothing_in_the_race() -> void:
	var world := await _world()
	var drawn := RaceSession.new(Options.new(), 4)
	var bare := RaceSession.new(Options.new(), 4)
	for session: RaceSession in [drawn, bare]:
		session.set_away("you", true)
	for i in 600:
		var passed := STEP_S * (0.5 + (i % 3) * 0.5)
		drawn.run_for(passed)
		world.update(drawn)
		bare.run_for(passed)
	for id: String in bare.sim.cars:
		var a: RallyCar = drawn.sim.cars[id]
		var b: RallyCar = bare.sim.cars[id]
		eq([a.x, a.y, a.heading], [b.x, b.y, b.heading], id)


func test_a_finished_race_comes_to_rest_where_the_cars_are() -> void:
	var world := await _world()
	var options := Options.new()
	options.laps = 1
	options.car_speed = 5.0
	var session := RaceSession.new(options, 1)
	session.set_away("you", true)
	for i in 3000:
		if session.race_over():
			break
		session.run_for(STEP_S * 1.3)
	check(session.race_over(), "the race did not end")
	for i in 2:
		session.run_for(STEP_S)
		world.update(session)
	var car: RallyCar = session.sim.cars["you"]
	var at := world.cars["you"].position
	# The middle of loop_b's board is at tile (9, 6).
	var rest := Vector2((car.x - 9.0) * 3.2, (car.y - 6.0) * 3.2)
	check(Vector2(at.x, at.z).distance_to(rest) < CLOSE, "drawn %s, car at %s" % [at, rest])
