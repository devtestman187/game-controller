## The small car on Rally's prizes in a trophy house is the winner's own vehicle, in a light body: the same outline
## and colors, few enough triangles that a car still has at most 500 and a cup and car floor 1,100 on average.
extends "res://tests/case.gd"

const Cups := preload("res://scripts/house/house_cups.gd")
const Prizes := preload("res://scripts/house/house_prizes.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Light := preload("res://scripts/vehicles/light_bodies.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Table := preload("res://scripts/vehicles/vehicle_table.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const SeenPaint := preload("res://tests/seen_paint.gd")

## The brief's limits.
const MOST_CAR := 500
const MOST_FLOOR := 1100
## How far a face of the light car's box may be from the full one's, in the race's car units (the car is 4 long).
const OUTLINE_NEAR := 0.25
const NEAR := 0.01


func _light(animal: String, ink: Color) -> Models.Mesher:
	var m := Models.Mesher.new()
	Light.add(m, animal, ink)
	return m


func _points(mesh: ArrayMesh) -> PackedVector3Array:
	if mesh.get_surface_count() == 0:
		return PackedVector3Array()
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


# The full vehicle as the race shows it: the body and the shared wheel at each of its places.
func _full_box(animal: String, ink: Color) -> AABB:
	var box := Meshes.body_mesh(animal, ink).get_aabb()
	var wheel := SpeedCars.new(Kit.new()).wheel_mesh().get_aabb()
	for at in Table.of(animal).wheels:
		box = box.merge(at * wheel)
	return box


func test_the_light_car_has_the_full_cars_outline() -> void:
	for animal: String in PlayerLook.ANIMALS:
		var m := _light(animal, Color.RED)
		check(m.triangles() > 0, "%s: no light body" % animal)
		if m.triangles() == 0:
			continue
		var light := m.mesh(null).get_aabb()
		var full := _full_box(animal, Color.RED)
		for axis in 3:
			check(absf(light.position[axis] - full.position[axis]) <= OUTLINE_NEAR
				and absf(light.end[axis] - full.end[axis]) <= OUTLINE_NEAR,
				"%s: light %s against full %s on axis %d" % [animal, light, full, axis])


func test_the_light_body_is_mostly_the_players_color_and_lighter_than_the_full_one() -> void:
	var ink := PlayerLook.of_color(0).ink()
	for animal: String in PlayerLook.ANIMALS:
		var m := Models.Mesher.new()
		Light.body(m, animal, ink)
		var full := _points(Meshes.body_mesh(animal, ink)).size() / 3
		check(m.triangles() > 0 and m.triangles() < full, "%s: %d triangles, the full body %d" % [animal,
			m.triangles(), full])
		if m.triangles() > 0:
			var part := SeenPaint.share(m.mesh(null), ink)
			check(part >= 0.45, "%s shows %.2f of its color" % [animal, part])


func test_the_jets_light_flame_is_yellow_and_orange() -> void:
	var m := _light("dino", Color.RED)
	var found := {}
	if m.triangles() > 0:
		var colors: PackedColorArray = m.mesh(null).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for color in colors:
			found[color.to_html(false)] = true
	check(found.has("ffe03a") and found.has("ff8a1c"), "the flame's colors, got %s" % [found.keys()])


# The car is the light vehicle, turned to show its left side and front, then the head: the car's first corners are the
# light vehicle's, all moved by one and the same shift.
func test_each_animals_prize_car_is_its_vehicle() -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(Cups.CAR_TURN_DEG)).scaled(Vector3.ONE * Cups.CAR_SCALE)
	for i in PlayerLook.ANIMALS.size():
		var animal: String = PlayerLook.ANIMALS[i]
		var look := PlayerLook.new(i, "none", animal)
		var m := _light(animal, look.ink())
		var want := PackedVector3Array()
		if m.triangles() > 0:
			want = Transform3D(turn, Vector3.ZERO) * _points(m.mesh(null))
		var got: PackedVector3Array = Cups.car(look).arrays[Mesh.ARRAY_VERTEX]
		check(want.size() > 0 and got.size() > want.size(), "%s: %d corners, vehicle %d" % [animal, got.size(),
			want.size()])
		if want.is_empty() or got.size() <= want.size():
			continue
		var shift := got[0] - want[0]
		var off := 0
		for k in want.size():
			off += int(not (got[k] - want[k]).is_equal_approx(shift) and (got[k] - want[k] - shift).length() > NEAR)
		eq(off, 0, animal + ": corners not of the vehicle")


func test_the_heaviest_car_of_every_animal_has_at_most_500_triangles() -> void:
	for animal: String in PlayerLook.ANIMALS:
		for hat: String in CarParts.PICKABLE_HATS:
			var look := PlayerLook.new(0, hat, animal, "angel")
			var points: PackedVector3Array = Cups.car(look).arrays[Mesh.ARRAY_VERTEX]
			check(points.size() / 3 <= MOST_CAR, "%s %s angel: %d triangles" % [animal, hat, points.size() / 3])


func test_a_cup_and_car_floor_of_every_animal_has_at_most_1100_triangles() -> void:
	for animal: String in PlayerLook.ANIMALS:
		for hat: String in CarParts.PICKABLE_HATS:
			var look := PlayerLook.new(0, hat, animal, "angel")
			var sum := 0
			for stars in range(1, 4):
				var mesh := Prizes.floor_with_prize(HouseFloor.of("", stars), look, 4, StandardMaterial3D.new())
				sum += _points(mesh).size() / 3
			check(sum / 3 <= MOST_FLOOR, "%s %s: %d triangles a floor on average" % [animal, hat, sum / 3])
