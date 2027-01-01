## Room for the toy on a prize's light vehicle and for the title's four drivers: no part of the vehicle is inside a
## head, ears, hat or halo crown, nothing crosses a muzzle in the prize's picture, and a title mitten holds on.
extends "res://tests/case.gd"

const Light := preload("res://scripts/vehicles/light_bodies.gd")
const Cups := preload("res://scripts/house/house_cups.gd")
const SmallHead := preload("res://scripts/toys/small_head.gd")
const TitleCars := preload("res://scripts/title/title_cars.gd")
const TitleDrivers := preload("res://scripts/title/title_drivers.gd")
const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

## The side of a grid cell and the samples' spacing, in car units: nearer than a cell counts as touching.
const CELL := 0.1
const STEP := 0.08
## Under this height, in car units, is the seat's room, as in test_vehicles_room.gd.
const LOWEST := 1.5
## A title driver's head starts this far over its neck, in the driver's units.
const NECK := 0.7
## How far a mitten may be from its vehicle, in car units (the brief's number).
const FLOAT_MOST := 0.15
## The muzzle's pale disc in a small head's units (small_head.gd, _snout): middle y, half width and height, depth.
const MUZZLE := Vector4(-0.38, 0.46, 0.32, 1.1)
const SNOUTED: Array[String] = ["bear", "dog", "lion", "dino"]
## How far down the camera of the prizes' picture looks: 40 up over 300 out.
const SEEN_DOWN := 0.1326


# Sample points over triangles, three corners each.
static func _samples(points: PackedVector3Array, spacing: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for first in range(0, points.size(), 3):
		var a := points[first]
		var b := points[first + 1]
		var c := points[first + 2]
		var n := maxi(1, ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / spacing))
		for i in n + 1:
			for j in n + 1 - i:
				out.append(a + (b - a) * (float(i) / n) + (c - a) * (float(j) / n))
	return out


static func _points(mesh: ArrayMesh) -> PackedVector3Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


static func _light(animal: String) -> PackedVector3Array:
	var m := Models.Mesher.new()
	Light.add(m, animal, Color.RED)
	return _samples(_points(m.mesh(null)), STEP)


# Where a prize's toy head sits on its car, in car units: the prize turns the two apart.
static func _prize_seat() -> Transform3D:
	var turn := Basis(Vector3.UP, deg_to_rad(Cups.HEAD_TURN_DEG - Cups.CAR_TURN_DEG))
	return Transform3D(turn.scaled(Vector3.ONE * Cups.HEAD_SIZE), Cups.HEAD_AT)


# The samples of `body` that are in a cell of `head` (a mesh sat at `seat`) or deep inside its skull at `middle`.
func _met(body: PackedVector3Array, head: PackedVector3Array, seat: Transform3D, middle: Vector3) -> Array[Vector3]:
	var cells := {}
	for p in _samples(head, STEP / seat.basis.get_scale().x):
		cells[Vector3i((seat * p / CELL).floor())] = true
	var inside := seat.affine_inverse()
	var out: Array[Vector3] = []
	for p in body:
		if p.y > LOWEST and (cells.has(Vector3i((p / CELL).floor())) or (inside * p - middle).length() < 0.9):
			out.append(p)
	return out


func _prize_clear(animal: String) -> void:
	var body := _light(animal)
	for hat: String in CarParts.PICKABLE_HATS:
		for face: String in ["happy", "angel"]:
			var m := Models.Mesher.new()
			SmallHead.add(m, PlayerLook.new(0, hat, animal, face))
			var hits := _met(body, _points(m.mesh(null)), _prize_seat(), Vector3.ZERO)
			check(hits.is_empty(), "%s, %s, %s: %d met, as %s" % [animal, hat, face, hits.size(), hits.slice(0, 2)])


func test_the_prizes_of_bear_cat_bunny_and_dog_leave_the_toy_room() -> void:
	for animal: String in ["bear", "cat", "bunny", "dog"]:
		_prize_clear(animal)


func test_the_prizes_of_frog_elephant_lion_and_dino_leave_the_toy_room() -> void:
	for animal: String in ["frog", "elephant", "lion", "dino"]:
		_prize_clear(animal)


# In the prize's picture, each sample of the vehicle is followed away from the viewer to the muzzle's flat disc.
func test_nothing_of_a_prize_vehicle_crosses_a_muzzle() -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(Cups.CAR_TURN_DEG))
	var head := Basis(Vector3.UP, deg_to_rad(Cups.HEAD_TURN_DEG)).scaled(Vector3.ONE * Cups.HEAD_SIZE)
	var seat := Transform3D(head, turn * Cups.HEAD_AT)
	var back := seat.affine_inverse()
	var toward := back.basis * Vector3(0, SEEN_DOWN, 1).normalized()
	for animal in SNOUTED:
		var crossing := 0
		for p in _light(animal):
			var own := back * (turn * p)
			var far := (own.z - MUZZLE.w) / toward.z
			if far <= 0.0:
				continue
			var hit := own - toward * far
			crossing += int(Vector2(hit.x / MUZZLE.y, (hit.y - MUZZLE.x) / MUZZLE.z).length() <= 1.0)
		eq(crossing, 0, animal + ": samples in front of the muzzle")


# The title's car: where it sits its driver and what it adds for mittens are its own (no other way to get them).
func test_the_titles_drivers_have_room_in_their_vehicles() -> void:
	var cars := TitleCars.new()
	var seat: Transform3D = cars._driver()
	for color in TitleCars.COLORS:
		var body := _samples(_points(TitleDrivers.vehicle(color).mesh(Kit.new().material)), STEP)
		var high := PackedVector3Array()
		var points := _points(TitleDrivers.mesh(color, null))
		for first in range(0, points.size(), 3):
			if points[first].y > NECK and points[first + 1].y > NECK and points[first + 2].y > NECK:
				high.append_array(points.slice(first, first + 3))
		var hits := _met(body, high, seat, SpeedCars.HEAD_AT)
		var animal := PlayerLook.of_color(color).animal
		check(hits.is_empty(), "%s: %d met, as %s" % [animal, hits.size(), hits.slice(0, 2)])
	cars.free()


# The mittens are the white corners of what the car adds beside its driver.
func test_the_titles_mittens_hold_their_vehicles() -> void:
	var cars := TitleCars.new()
	var wheel := SpeedCars.new(Kit.new()).wheel_mesh()
	for i in TitleCars.COLORS.size():
		var color: int = TitleCars.COLORS[i]
		var body := TitleDrivers.vehicle(color)
		for at: Transform3D in TitleDrivers.wheels(color):
			body.add_mesh(wheel, at)
		var near := _samples(_points(body.mesh(Kit.new().material)), STEP * 0.5)
		var m := Models.Mesher.new()
		cars._dress(m, i == TitleCars.WAVES)
		var arrays := m.mesh(null).surface_get_arrays(0)
		var corners: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
		# Each side's mitten by itself, as the corners left and right of the middle.
		var gaps: Dictionary[float, float] = {}
		for k in corners.size():
			if colors[k].is_equal_approx(Kit.WHITE):
				var side := signf(corners[k].x)
				var least: float = gaps.get(side, INF)
				for p in near:
					least = minf(least, corners[k].distance_to(p))
				gaps[side] = least
		eq(gaps.size(), 1 if i == TitleCars.WAVES else 2, "mittens of car %d" % i)
		for side: float in gaps:
			check(gaps[side] <= FLOAT_MOST, "%s: mitten %d floats %.2f away" % [PlayerLook.of_color(color).animal,
				int(side), gaps[side]])
	cars.free()
