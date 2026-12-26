## The six hats a player picks from, each drawn on the 3D driver and on the small flat head, and the crown, which is
## only the sign for being in the lead.
extends "res://tests/case.gd"

const Head := preload("res://tests/flat_head.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const SpeedCars := preload("res://scripts/speed_cars.gd")
const Kit := preload("res://scripts/speed_kit.gd")

## The hats the 3D driver wears; "ears" is the bear's, which the flat heads draw as the animal and not as a hat.
const HATS: Array[String] = ["ears", "antenna", "bow", "cap", "tuft", "party"]
const FLAT_HATS: Array[String] = ["antenna", "bow", "cap", "tuft", "party"]
const TEAL := Color("#1aa59a")
## Pixels of the 128 x 128 head that must differ: a patch of 20 x 20. A ranking row shows the head at about 48 px,
## where that patch is still 7 x 7, which a child of six can see.
const SEEN_PX := 400
## A channel must differ by this much to count, so that smoothing at an edge does not.
const APART := 0.1
## The top of the driver's head: its middle 1.25 over the neck plus its half height 0.95.
const HEAD_TOP_Y := 2.2
## A pointed hat stands at least this far over the head; the cap, which lies on it, stands under 0.2.
const POINT_RISE := 0.7
## The pompom takes this much at the top of the party hat.
const POMPOM_HIGH := 0.48


func _flat(hat: String) -> Image:
	return Head.of(TEAL, 0, hat).get_image()


func _apart_px(a: Image, b: Image) -> int:
	var count := 0
	for y in a.get_height():
		for x in a.get_width():
			var one := a.get_pixel(x, y)
			var two := b.get_pixel(x, y)
			if absf(one.r - two.r) > APART or absf(one.g - two.g) > APART or absf(one.b - two.b) > APART \
					or absf(one.a - two.a) > APART:
				count += 1
	return count


func _driver(hat: String) -> ArrayMesh:
	return SpeedCars.new(Kit.new()).driver_mesh(TEAL, hat)


func _points(mesh: ArrayMesh) -> PackedVector3Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func test_the_leader_sign_stays_a_crown_that_nobody_picks() -> void:
	eq(CarParts.LEADER_SIGN, "crown", "sign")
	check(not CarParts.PICKABLE_HATS.has(CarParts.LEADER_SIGN), "the crown can be picked")


func test_five_flat_hats_are_five_pictures_and_none_is_bare() -> void:
	var bare := _flat("")
	for i in FLAT_HATS.size():
		var head := _flat(FLAT_HATS[i])
		var from_bare := _apart_px(head, bare)
		check(from_bare >= SEEN_PX, "%s: %d px from a bare head, want %d" % [FLAT_HATS[i], from_bare, SEEN_PX])
		for j in i:
			var from_other := _apart_px(head, _flat(FLAT_HATS[j]))
			check(from_other >= SEEN_PX,
				"%s and %s: %d px apart, want %d" % [FLAT_HATS[i], FLAT_HATS[j], from_other, SEEN_PX])


func test_every_pickable_hat_is_drawn_on_the_driver() -> void:
	var bare_points := _points(_driver("")).size()
	# The names as drawn: the 3D driver with no hat is drawn with one of these until it is an animal.
	for hat in HATS:
		# As picked, and as the race wears it.
		for worn: String in [hat, CarParts.worn(hat)]:
			check(_points(_driver(worn)).size() > bare_points, "no 3D drawing of " + worn)


func test_the_party_hat_stands_over_the_head_to_a_point() -> void:
	var bare := _driver("").get_aabb().end.y
	check(absf(bare - HEAD_TOP_Y) < 0.01, "bare head: top %.3f, want %.3f" % [bare, HEAD_TOP_Y])
	var top := _driver("party").get_aabb().end.y
	check(top >= HEAD_TOP_Y + POINT_RISE, "top %.3f, want at least %.3f" % [top, HEAD_TOP_Y + POINT_RISE])


## Stripes: over the head and under the white pompom, going up, the hat changes between white and the car's deep
## color at least three times.
func test_the_party_hat_is_striped() -> void:
	var mesh := _driver("party")
	var under_pompom := mesh.get_aabb().end.y - POMPOM_HIGH
	var points := _points(mesh)
	var colors: PackedColorArray = mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	var deep := TEAL.darkened(0.2)
	var bands: Array[Array] = []
	# Each band's triangles have one color, so a triangle's middle height places it.
	for i in range(0, points.size(), 3):
		var middle := (points[i] + points[i + 1] + points[i + 2]) / 3.0
		var white := colors[i].is_equal_approx(Kit.WHITE)
		var dark := absf(colors[i].r - deep.r) < 0.01 and absf(colors[i].g - deep.g) < 0.01 \
			and absf(colors[i].b - deep.b) < 0.01
		if middle.y > HEAD_TOP_Y and middle.y < under_pompom and (white or dark):
			bands.append([middle.y, white])
	bands.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var changes := 0
	for i in range(1, bands.size()):
		changes += 1 if bands[i][1] != bands[i - 1][1] else 0
	check(changes >= 3, "color changes going up: %d, want at least 3" % changes)
