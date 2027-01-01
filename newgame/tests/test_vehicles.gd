## Each animal's own vehicle: one of its own, inside the room of today's car, on its wheels, cheap, in the player's
## color, kept and let go like today's car.
extends "res://tests/case.gd"

const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const Vehicle := preload("res://scripts/vehicles/vehicle.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const Kept := preload("res://scripts/race/race_kept_meshes.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const SeenPaint := preload("res://tests/seen_paint.gd")

## The owner's approved list, in the animals' order (briefs/trophy/v1.md).
const OWN: Array[String] = ["Semi truck", "Electric car", "F1 car", "Car", "Outboard boat", "Tractor",
	"Motorcycle", "Jet car"]
## Today's car, worked out from its shapes: the wheels' axle places 0.97 from the middle plus half a wheel 0.27, the
## nose its lamps' 1.97 + 0.14, the tail its body's half length 2.0.
const HALF_WIDTH := 1.24
const NOSE_Z := -2.11
const TAIL_Z := 2.0
## The tractor's back wheels may stand out 3% more.
const TRACTOR_WIDER := 1.03
## 1.5 times today's body, whose block, roof, cabin, bumper and lamps make 348.
const MOST_TRIANGLES := 522
const MOST_BUILD_MS := 3.5
const ROUND_OFF := 0.005


func _body(animal: String) -> ArrayMesh:
	return Meshes.body_mesh(animal, PlayerColors.of(0))


func test_each_animal_has_its_own_vehicle() -> void:
	var shapes := {}
	for i in PlayerLook.ANIMALS.size():
		var animal: String = PlayerLook.ANIMALS[i]
		eq(Table.of(animal).label, OWN[i], animal + "'s vehicle")
		shapes[hash(_body(animal).surface_get_arrays(0)[Mesh.ARRAY_VERTEX])] = animal
	eq(shapes.size(), 8, "different bodies")


func test_an_unknown_animal_has_todays_car() -> void:
	var car := Table.of("unicorn")
	# Today's body is the one kept under the car's own name, whatever unknown animal asks.
	check(Meshes.body_mesh("unicorn", PlayerColors.of(1)) == Meshes.body_mesh("", PlayerColors.of(1)), "today's body")
	# Its box is the speed scene's car: 1.9 wide, from the lamps at -2.11 to the tail at 2.0.
	var box := Meshes.body_mesh("unicorn", PlayerColors.of(1)).get_aabb()
	check(absf(box.size.x - 1.9) < 0.01 and absf(box.size.z - 4.11) < 0.01, "today's box %s" % box.size)
	var places: Array[Vector3] = []
	for wheel in car.wheels:
		places.append(wheel.origin)
		eq(wheel.basis, Basis.IDENTITY, "today's wheel size")
	eq(places, CarParts.WHEEL_AT, "today's wheel places")
	eq(car.key_at, Cars.KEY_AT, "today's key place")
	eq(car.driver_at, CarParts.DRIVER_AT, "today's driver place")


func test_the_driver_sits_where_they_do_today() -> void:
	for animal: String in PlayerLook.ANIMALS:
		eq(Table.of(animal).driver_at, CarParts.DRIVER_AT, animal)


func near(got: float, want: float, off: float, what: String) -> void:
	check(absf(got - want) <= off, "%s: got %s, want %s" % [what, got, want])


## What the race asks of a vehicle: its two outer axles, its rear wheels, and a third axle between.
func test_a_vehicle_knows_its_axles_and_rear_wheels() -> void:
	# Today's car: axles 1.25 either side, rear wheels 0.97 out, radius 0.55.
	var today := Table.of("unicorn")
	eq([today.front_units, today.back_units], [1.25, 1.25], "today's axles")
	eq(today.rear_hubs, [Vector3(-0.97, 0.55, 1.25), Vector3(0.97, 0.55, 1.25)] as Array[Vector3], "today's rear")
	eq(today.rear_radius, 0.55, "today's radius")
	check(is_nan(today.middle_z), "today's car has two axles")
	# The truck: wheels at z -1.38, 0.55 and 1.5, each 0.86 of today's 0.55 = 0.473.
	var truck := Table.of("bear")
	near(truck.front_units, 1.38, 1e-6, "truck's front")
	near(truck.back_units, 1.5, 1e-6, "truck's back")
	near(truck.middle_z, 0.55, 1e-6, "truck's middle axle")
	near(truck.rear_radius, 0.473, 1e-6, "truck's radius")
	near(truck.rear_hubs[0].x, -0.97, 1e-6, "truck's left")
	near(truck.rear_hubs[1].z, 1.5, 1e-6, "truck's right")
	# The tractor's big back wheels: 1.75 of 0.55 = 0.9625.
	near(Table.of("elephant").rear_radius, 0.9625, 1e-6, "tractor's radius")
	# The motorcycle's one front wheel is not among its rear ones.
	var bike := Table.of("lion")
	eq(bike.rear_hubs.size(), 2, "motorcycle's rear wheels")
	near(bike.rear_hubs[0].z, 1.25, 1e-6, "motorcycle's rear")


func test_body_and_wheels_are_inside_todays_room() -> void:
	var wheel := Cars.wheel_mesh().get_aabb()
	for animal: String in PlayerLook.ANIMALS:
		var box := _body(animal).get_aabb()
		for at in Table.of(animal).wheels:
			box = box.merge(at * wheel)
		var half := HALF_WIDTH * (TRACTOR_WIDER if animal == "elephant" else 1.0)
		var wide := maxf(-box.position.x, box.end.x)
		check(wide <= half + ROUND_OFF, "%s reaches %.3f to a side, room %.3f" % [animal, wide, half])
		check(box.position.z >= NOSE_Z - ROUND_OFF, "%s nose at %.3f" % [animal, box.position.z])
		check(box.end.z <= TAIL_Z + ROUND_OFF, "%s tail at %.3f" % [animal, box.end.z])


func test_the_tractors_back_wheels_stand_out_past_todays() -> void:
	var wheel := Cars.wheel_mesh().get_aabb()
	var out := 0.0
	for at in Table.of("elephant").wheels:
		if at.origin.z > 0.0:
			out = maxf(out, (at * wheel).end.x)
	check(out > HALF_WIDTH + 0.02 and out <= HALF_WIDTH * TRACTOR_WIDER, "back wheels reach %.3f" % out)


func test_wheels_are_on_the_ground_and_nothing_is_under_it() -> void:
	var wheel := Cars.wheel_mesh().get_aabb()
	# The wheel's rim is a ring of 12 corners, one of them straight down: its radius 0.55 is its lowest point.
	for animal: String in PlayerLook.ANIMALS:
		var wheels := Table.of(animal).wheels
		check(wheels.size() >= 3 and wheels.size() <= 6, "%s has %d wheels" % [animal, wheels.size()])
		for at in wheels:
			var low := at.origin.y - CarParts.WHEEL_RADIUS * at.basis.get_scale().y
			check(absf(low) <= ROUND_OFF, "%s wheel's bottom at %.3f" % [animal, low])
			check((at * wheel).position.y >= -0.05, "%s wheel sinks" % animal)
		check(_body(animal).get_aabb().position.y >= 0.0, "%s body under the road" % animal)


func test_a_body_has_few_triangles_and_one_surface() -> void:
	for animal: String in PlayerLook.ANIMALS:
		var mesh := _body(animal)
		var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var triangles := points.size() / 3
		check(triangles <= MOST_TRIANGLES, "%s has %d triangles" % [animal, triangles])
		eq(mesh.get_surface_count(), 1, animal + " draws")


func test_half_of_what_is_seen_is_the_players_color() -> void:
	# Yellow and blue: a pale ink and a deep one. Red-green's set shows that the color is the one handed in.
	for set_number: int in [PlayerColors.EVERYONE, PlayerColors.RED_GREEN]:
		PlayerColors.use(set_number)
		for i in PlayerLook.ANIMALS.size():
			var animal: String = PlayerLook.ANIMALS[i]
			var ink := PlayerColors.of(i)
			var part := SeenPaint.share(Meshes.body_mesh(animal, ink), ink)
			check(part >= 0.5, "%s shows %.2f of its color in set %d" % [animal, part, set_number])


func test_one_body_is_built_quickly() -> void:
	var took := await smallest(func() -> Array[float]:
		var out: Array[float] = [0.0]
		for animal: String in PlayerLook.ANIMALS:
			Kept.forget()
			var from := Time.get_ticks_usec()
			_body(animal)
			out[0] = maxf(out[0], (Time.get_ticks_usec() - from) / 1000.0)
		return out, MOST_BUILD_MS)
	print("SLOWEST BODY ms %.2f" % took[0])
	check(took[0] < MOST_BUILD_MS, "the slowest body takes %.2f ms" % took[0])


func test_a_body_is_kept_and_then_let_go() -> void:
	Kept.forget()
	var held: Array[WeakRef] = []
	for animal: String in PlayerLook.ANIMALS:
		var mesh := _body(animal)
		check(mesh == _body(animal), animal + " is made once")
		held.append(weakref(mesh))
		mesh = null
	eq(Kept.builds, 8, "bodies made")
	Kept.forget()
	for ref in held:
		check(ref.get_ref() == null, "nothing holds a forgotten body")


# The nozzle's metal ends at z 1.52, and the key's post starts at height 1.38: behind the one and under the other there is
# only flame within 0.7 of the middle (the tail planes are farther out). Its yellow and orange are the pen's, #ffe03a and #ff8a1c.
func test_the_jet_flame_gives_its_own_light() -> void:
	var mesh := _body("dino")
	var material := mesh.surface_get_material(0) as StandardMaterial3D
	check(material.emission_enabled, "the jet's material gives light")
	if not material.emission_enabled:
		return
	var texels := material.emission_texture.get_image()
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var lights := {}
	var dark := 0
	for i in points.size():
		var p := points[i]
		var light := texels.get_pixel(mini(int(uvs[i].x * texels.get_width()), texels.get_width() - 1), 0)
		if p.z > 1.525 and p.y < 1.35 and absf(p.x) < 0.7:
			lights[light.to_html(false)] = true
		elif p.z < 0.0:
			dark += 0 if light == Color.BLACK else 1
	var seen: Array = lights.keys()
	seen.sort()
	eq(seen, ["ff8a1c", "ffe03a"], "the flame's light")
	eq(dark, 0, "points ahead of the middle that shine")


# The plug was 0.52 wide and 0.40 high: a third more is 0.69 by 0.53. It stays under the driver's head, whose room
# starts at height 1.5, and inside the car's length.
func test_the_electric_cars_plug_is_a_third_bigger() -> void:
	var arrays := _body("cat").surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var plug := AABB()
	var found := false
	for i in points.size():
		if points[i].z > 1.2 and absf(colors[i].r - 1.0) < 0.02 and absf(colors[i].g - 0.945) < 0.02 \
				and absf(colors[i].b - 0.839) < 0.02:
			plug = AABB(points[i], Vector3.ZERO) if not found else plug.expand(points[i])
			found = true
	check(plug.size.x >= 0.685, "plug %.3f wide" % plug.size.x)
	check(plug.size.y >= 0.53, "plug %.3f high" % plug.size.y)
	check(plug.end.y <= 1.5 + ROUND_OFF, "plug's top at %.3f" % plug.end.y)
