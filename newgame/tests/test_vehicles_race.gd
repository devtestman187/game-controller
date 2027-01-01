## The race shows each car as its animal's vehicle: body, wheels and marks, in both views.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const World := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const SIZE := Vector2i(1920, 1080)
const STEP_S := 1.0 / 60.0
## By animal, in PlayerLook.ANIMALS' order, from V2's table: how many wheels, and the rear wheels' place (x, z).
const WHEELS: Array[int] = [6, 4, 4, 4, 4, 4, 3, 4]
const REAR: Array[Vector2] = [Vector2(0.97, 1.5), Vector2(0.97, 1.25), Vector2(0.85, 1.15), Vector2(0.97, 1.25),
	Vector2(0.97, 1.0), Vector2(0.91, 0.98), Vector2(0.76, 1.25), Vector2(0.97, 1.15)]
const WHEEL_RADIUS := 0.55
## A ramp is 3 units long and 1.6 high at its lip; a tile is 3.2 units and tile (7, 7) the middle of the world.
const RAMP_UNITS := 3.0
const RAMP_HIGH := 1.6
const TILE_UNITS := 3.2
## A round wheel on the slope stands up to r (1 / cos 28 degrees - 1) = 0.07 over it, for the tractor's big one 0.13.
const OVER_MOST := 0.15
const UNDER_MOST := 0.05


func _session(players: Array[RacePlayer], track := "loop_b") -> RaceSession:
	var options := Options.new()
	options.track_id = track
	return RaceSession.new(options, 1, players)


# A race holds four cars: four animals from `from` on, each with its own color.
func _four(from: int) -> Array[RacePlayer]:
	var out: Array[RacePlayer] = []
	for i in range(from, from + 4):
		out.append(RacePlayer.new("p%d" % i, i))
	return out


func _one(animal: String) -> Array[RacePlayer]:
	return [RacePlayer.new("you", 0, "", animal)]


func _view(players: Array[RacePlayer]) -> View:
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(_session(players))
	return view


func _wheels(picture: Node) -> MultiMesh:
	return (picture.find_child("Wheels", true, false) as MultiMeshInstance3D).multimesh


func _body(car: Node3D) -> Mesh:
	return (car as MeshInstance3D).mesh


func test_on_the_big_screen_each_animal_drives_its_vehicle() -> void:
	# Bear, cat, bunny and dog have 6 + 4 + 4 + 4 wheels; frog, elephant, lion and dino 4 + 4 + 3 + 4.
	for set_of: Vector2i in [Vector2i(0, 18), Vector2i(4, 15)]:
		var view := await _view(_four(set_of.x))
		for i in range(set_of.x, set_of.x + 4):
			var animal: String = PlayerLook.ANIMALS[i]
			check(_body(view.cars["p%d" % i]) == Meshes.body_mesh(animal, PlayerColors.of(i)), animal + "'s body")
		eq(_wheels(view).instance_count, set_of.y, "wheels")
		unmount()


func test_in_the_race_for_one_each_animal_drives_its_vehicle() -> void:
	for i in 8:
		var animal: String = PlayerLook.ANIMALS[i]
		var world := World.new(1.0, "you", _one(animal))
		await mount(world, SIZE)
		world.update(_session(_one(animal)))
		check(_body(world.cars["you"]) == Meshes.body_mesh(animal, PlayerColors.of(0)), animal + "'s body")
		# The computer cars take colors 1 to 3 and their animals: cat, bunny and dog, 4 wheels each.
		for c in 3:
			check(_body(world.cars["cpu%d" % (c + 1)]) == Meshes.body_mesh(PlayerLook.ANIMALS[c + 1],
				PlayerColors.of(c + 1)), "computer car %d" % (c + 1))
		eq(_wheels(world).instance_count, WHEELS[i] + 12, animal + "'s wheels and the others'")
		unmount()


func test_two_with_one_animal_differ_in_color() -> void:
	var players: Array[RacePlayer] = [RacePlayer.new("p0", 0, "", "dino"), RacePlayer.new("p1", 1, "", "dino")]
	var view := await _view(players)
	check(_body(view.cars["p0"]) == Meshes.body_mesh("dino", PlayerColors.of(0)), "the first's jet")
	check(_body(view.cars["p1"]) == Meshes.body_mesh("dino", PlayerColors.of(1)), "the second's jet")
	check(_body(view.cars["p0"]) != _body(view.cars["p1"]), "one mesh for two colors")


# Every wheel of car `first` onward: its lowest point over the road under its middle.
func _over_road(wheels: MultiMesh, first: int, count: int, ground: Callable) -> Array[float]:
	var out: Array[float] = []
	var buffer := wheels.buffer
	for i in range(first, first + count):
		var at := _placed(buffer, i)
		out.append(at.origin.y - WHEEL_RADIUS * at.basis.y.length() - float(ground.call(at.origin)))
	return out


func test_every_wheel_stands_on_the_flat_road() -> void:
	for set_of: Vector2i in [Vector2i(0, 18), Vector2i(4, 15)]:
		var view := await _view(_four(set_of.x))
		var bottoms := _over_road(_wheels(view), 0, set_of.y, func(_at: Vector3) -> float: return 0.0)
		for i in bottoms.size():
			check(absf(bottoms[i]) <= 0.01, "wheel %d of the cars from %d at %.3f" % [i, set_of.x, bottoms[i]])
		unmount()


# One wheel's place, read from the buffer as the race writes it: the headless renderer keeps no single instances.
static func _placed(buffer: PackedFloat32Array, i: int) -> Transform3D:
	var at := i * 12
	var rows := Basis(Vector3(buffer[at], buffer[at + 1], buffer[at + 2]),
		Vector3(buffer[at + 4], buffer[at + 5], buffer[at + 6]),
		Vector3(buffer[at + 8], buffer[at + 9], buffer[at + 10]))
	return Transform3D(rows.transposed(), Vector3(buffer[at + 3], buffer[at + 7], buffer[at + 11]))


# The height of the ramp's slope under a place in the world, on the ramp's own half of the road.
func _slope_under(at: Vector3, session: RaceSession) -> float:
	var track := session.sim.track
	var tile := Vector2(at.x, at.z) / TILE_UNITS + Vector2(7, 7)
	var ramp := track.ramps[0]
	var to_lip := fposmod(ramp.lip_progress - track.nearest_progress(tile.x, tile.y), track.length())
	var along := RAMP_UNITS - to_lip * TILE_UNITS
	if along <= 0.0 or along > RAMP_UNITS or track.lateral_offset(tile.x, tile.y) * ramp.side <= 0.0:
		return 0.0
	return RAMP_HIGH * along / RAMP_UNITS


# Stands the player's car so that its place is `middle` units up the ramp, and waits out the easing onto it.
func _on_ramp(world: World, session: RaceSession, middle: float) -> void:
	var track := session.sim.track
	var ramp := track.ramps[0]
	var progress := ramp.lip_progress - (RAMP_UNITS - middle) / TILE_UNITS
	var at: RallyVec = track.point_beside(progress, ramp.side * 0.3)
	var ahead: RallyVec = track.tangent_at(progress)
	var car: RallyCar = session.sim.cars["you"]
	car.x = at.x
	car.y = at.y
	car.heading = atan2(ahead.y, ahead.x)
	for i in 30:
		session.sim.time_s += STEP_S
		world.update(session, STEP_S)


func test_every_wheel_stands_on_the_ramp_without_sinking_or_hanging() -> void:
	for i in 8:
		var animal: String = PlayerLook.ANIMALS[i]
		var world := World.new(1.0, "you", _one(animal))
		await mount(world, SIZE)
		var session := _session(_one(animal), "loop_a")
		world.update(session)
		# The player's car is the last on the grid, so its wheels are the last.
		var count := WHEELS[i]
		var first := _wheels(world).instance_count - count
		eq(first, 12, animal + ": the three computer cars' wheels before it")
		for middle: float in [0.4, 1.2]:
			_on_ramp(world, session, middle)
			var bottoms := _over_road(_wheels(world), first, count, _slope_under.bind(session))
			for w in count:
				check(bottoms[w] >= -UNDER_MOST and bottoms[w] <= OVER_MOST,
					"%s at %.1f: wheel %d is %.3f over the road" % [animal, middle, w, bottoms[w]])
		unmount()


func test_no_wheel_goes_into_the_road_at_a_landing() -> void:
	for i in 8:
		var animal: String = PlayerLook.ANIMALS[i]
		var world := World.new(1.0, "you", _one(animal))
		await mount(world, SIZE)
		var session := _session(_one(animal), "loop_a")
		var car: RallyCar = session.sim.cars["you"]
		# Reason for the private fields: only a ramp starts a jump, and this needs its last moments.
		car._jump_length = 1.0
		for left: float in [0.4, 0.1, 0.02]:
			car._jump_left = left
			for twice in 2:
				session.sim.time_s += STEP_S
				world.update(session, STEP_S)
			var first := _wheels(world).instance_count - WHEELS[i]
			for bottom in _over_road(_wheels(world), first, WHEELS[i], func(_at: Vector3) -> float: return 0.0):
				check(bottom >= -0.02, "%s, %.2f of the jump left: a wheel at %.3f" % [animal, left, bottom])
		unmount()


func test_skid_marks_start_under_each_vehicles_own_rear_wheels() -> void:
	for from: int in [0, 4]:
		var view := await _view(_four(from))
		var session := view._session
		for id: String in session.sim.cars:
			var car: RallyCar = session.sim.cars[id]
			car._drift_dir = Steer.Kind.RIGHT
			car._drift_s = 0.1
		session.sim.time_s += STEP_S
		view.update(STEP_S)
		# Reason for the private field: where a mark begins is kept there until the car has gone far enough.
		var ends := view._drift._trail._ends
		var n := 0
		for id: String in view.cars:
			var i := int(id.substr(1))
			for wheel in 2:
				var hub := Vector3(REAR[i].x * (-1.0 if wheel == 0 else 1.0), 0.0, REAR[i].y)
				var want := view.cars[id].transform * hub
				var got := ends[n * 2 + wheel]
				check(Vector2(got.x - want.x, got.z - want.z).length() < 0.02,
					"%s: mark at %s, wheel at %s" % [PlayerLook.ANIMALS[i], got, want])
			n += 1
		unmount()


func test_three_races_leave_nothing_behind() -> void:
	var view := View.new()
	await mount(view, SIZE)
	# The first round makes what is kept for later ones. Forgetting the meshes before each round after it makes every
	# body and material anew, so that one that is held on to shows in the count.
	var objects: Array[float] = []
	for round_number in 3:
		Kept.forget()
		await _three_races(view)
		objects.append(Performance.get_monitor(Performance.OBJECT_COUNT))
	eq(objects[2], objects[1], "objects, meshes and materials among them, after a third round")


func _three_races(view: View) -> void:
	var before := 0.0
	# Two players race alone: bear and cat have 10 wheels, frog and lion 7, bunny and dino 8.
	for animals: Array in [["bear", "cat"], ["frog", "lion"], ["bunny", "dino"]]:
		var players: Array[RacePlayer] = [RacePlayer.new("p0", 0, "", animals[0]),
			RacePlayer.new("p1", 1, "", animals[1])]
		view.show_session(_session(players))
		await settle()
		eq(view.find_children("Wheels", "MultiMeshInstance3D", true, false).size(), 1, "one wheel draw")
		var own: int = WHEELS[PlayerLook.ANIMALS.find(animals[0])] + WHEELS[PlayerLook.ANIMALS.find(animals[1])]
		eq(_wheels(view).instance_count, own, "%s and %s" % [animals[0], animals[1]])
		var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		check(before == 0.0 or nodes == before, "nodes after this race %d, the one before %d" % [nodes, before])
		before = nodes
