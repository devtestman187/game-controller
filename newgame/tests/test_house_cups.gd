## Rally's prizes on a floor of a trophy house: a gold or silver cup beside the player's car, or the car alone. Each
## cup and the car have at most 500 triangles and join into the house's one mesh like a statue.
extends "res://tests/case.gd"

const Cups := preload("res://scripts/house/house_cups.gd")
const Statue := preload("res://scripts/house/house_statue.gd")
const Look := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Vision := preload("res://tests/color_vision.gd")

## The brief's limit for each cup and for the car.
const MOST_TRIANGLES := 500
const COLORS := 8
## How much lighter gold is than silver, in CIE L* (0 to 100): a step that is plain without any hue.
const LIGHTNESS_APART := 15.0
## A mesh stores a color in 8 bits a channel.
const COLOR_NEAR := 0.01


func _points(prize: Statue) -> PackedVector3Array:
	return prize.arrays[Mesh.ARRAY_VERTEX]


func _colors(prize: Statue) -> PackedColorArray:
	return prize.arrays[Mesh.ARRAY_COLOR]


func _box(points: PackedVector3Array) -> AABB:
	if points.is_empty():
		return AABB()
	var out := AABB(points[0], Vector3.ZERO)
	for p in points:
		out = out.expand(p)
	return out


# Every cup and car the game can show: all colors, all hats.
func _all() -> Dictionary[String, Statue]:
	var out: Dictionary[String, Statue] = {}
	for color in COLORS:
		var look := Look.of_color(color)
		out["gold %d" % color] = Cups.gold(look.ink())
		out["silver %d" % color] = Cups.silver(look.ink())
		for hat in CarParts.PICKABLE_HATS:
			out["car %d %s" % [color, hat]] = Cups.car(Look.new(color, hat))
	return out


func test_each_cup_and_car_has_at_most_500_triangles() -> void:
	var all := _all()
	for name in all:
		var triangles := _points(all[name]).size() / 3
		check(triangles >= 1 and triangles <= MOST_TRIANGLES, "%s: got %d triangles, want 1 to %d" % [name,
			triangles, MOST_TRIANGLES])


func test_each_prize_joins_into_a_mesh_and_stands_on_the_ground() -> void:
	var all := _all()
	for stars: int in [1, 2, 3]:
		all["floor %d" % stars] = Cups.of(stars, Look.of_color(0))
	for name in all:
		var at := _points(all[name])
		var normals: PackedVector3Array = all[name].arrays[Mesh.ARRAY_NORMAL]
		check(at.size() > 0 and at.size() % 3 == 0, "%s: got %d corners" % [name, at.size()])
		eq(normals.size(), at.size(), "%s normals" % name)
		eq(_colors(all[name]).size(), at.size(), "%s colors" % name)
		var box := _box(at)
		check(box.is_equal_approx(all[name].bounds), "%s bounds: got %s, want %s" % [name, all[name].bounds, box])
		check(absf(box.position.y) < 0.01 and box.size.y > 1.0, "%s: foot %s, high %s" % [name, box.position.y,
			box.size.y])
		if at.size() > 0:
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all[name].arrays)
			eq(mesh.get_surface_count(), 1, "%s surfaces" % name)


func _wears(prize: Statue, color: Color) -> int:
	var out := 0
	for c in _colors(prize):
		out += int(absf(c.r - color.r) + absf(c.g - color.g) + absf(c.b - color.b) < COLOR_NEAR * 3.0)
	return out


func test_the_car_and_the_cups_wear_the_players_color() -> void:
	for color in COLORS:
		var look := Look.of_color(color)
		var car := _wears(Cups.car(look), look.ink())
		check(car >= 60, "car %d: %d corners in the player's color, want the body at least (60)" % [color, car])
		for cup: Statue in [Cups.gold(look.ink()), Cups.silver(look.ink())]:
			check(_wears(cup, look.ink()) > 0, "cup %d: no corner in the player's color" % color)


func test_every_hat_gives_the_car_its_own_shape() -> void:
	var shapes: Dictionary[String, String] = {}
	for hat in CarParts.PICKABLE_HATS:
		var shape := str(_points(Cups.car(Look.new(0, hat))))
		check(not shapes.has(shape), "hat %s looks like %s" % [hat, shapes.get(shape, "")])
		shapes[shape] = hat


static func _lightness(color: Color) -> float:
	var light := color.srgb_to_linear()
	var y := 0.2126 * light.r + 0.7152 * light.g + 0.0722 * light.b
	return 116.0 * pow(y, 1.0 / 3.0) - 16.0 if y > 0.008856 else 903.3 * y


func test_gold_is_lighter_than_silver_to_every_eye() -> void:
	var ink := Look.of_color(0).ink()
	var gold := Cups.gold(ink)
	var silver := Cups.silver(ink)
	eq(_points(gold), _points(silver), "the two cups have one shape")
	var kinds: Array[String] = [""]
	kinds.append_array(Vision.KINDS)
	for kind in kinds:
		var sums := Vector2.ZERO
		var metal := 0
		for i in mini(_colors(gold).size(), _colors(silver).size()):
			var a := _colors(gold)[i]
			var b := _colors(silver)[i]
			# The corners that differ are the metal; the stand and the star are the same on both.
			if a.is_equal_approx(b):
				continue
			if kind != "":
				a = Vision.seen(a, kind)
				b = Vision.seen(b, kind)
			sums += Vector2(_lightness(a), _lightness(b))
			metal += 1
		check(metal >= 300, "%s: %d corners of metal, want most of the cup (300)" % [kind, metal])
		var apart := (sums.x - sums.y) / maxi(metal, 1)
		check(apart >= LIGHTNESS_APART, "%s: gold is %.1f L* lighter than silver, want %.0f" % [kind, apart,
			LIGHTNESS_APART])


func test_a_floor_shows_cup_and_car_side_by_side_without_overlap() -> void:
	var look := Look.of_color(2)
	var cups: Dictionary[int, Statue] = {3: Cups.gold(look.ink()), 2: Cups.silver(look.ink())}
	for stars in cups:
		var pair := Cups.of(stars, look)
		var split := _points(cups[stars]).size()
		var at := _points(pair)
		eq(at.size(), split + _points(Cups.car(look)).size(), "%d stars: corners of cup and car" % stars)
		if split == 0 or at.size() <= split:
			check(false, "%d stars: got %d corners, cup %d" % [stars, at.size(), split])
			continue
		eq(_colors(pair).slice(0, split), _colors(cups[stars]), "%d stars: the cup's metal" % stars)
		var cup := _box(at.slice(0, split))
		var car := _box(at.slice(split))
		check(cup.end.x < car.position.x, "%d stars: cup ends at %.1f, car starts at %.1f" % [stars, cup.end.x,
			car.position.x])
		check(absf(pair.bounds.get_center().x) < 0.01, "%d stars: middle at %.2f" % [stars,
			pair.bounds.get_center().x])
		# Both read as prizes of one size: neither is under two thirds of the other's height.
		var low := minf(cup.size.y, car.size.y)
		check(low >= maxf(cup.size.y, car.size.y) * 0.66, "%d stars: cup %.1f, car %.1f high" % [stars, cup.size.y,
			car.size.y])


func test_one_star_is_the_car_alone_in_the_middle() -> void:
	var look := Look.of_color(1)
	var alone := Cups.of(1, look)
	eq(_points(alone), _points(Cups.car(look)), "1 star is the car")
	check(not _points(alone).is_empty() and absf(alone.bounds.get_center().x) < 0.01, "car's middle at %.2f"
		% alone.bounds.get_center().x)


func test_each_look_is_built_once() -> void:
	var look := Look.of_color(4)
	for stars: int in [1, 2, 3]:
		check(Cups.of(stars, look) == Cups.of(stars, Look.of_color(4)), "%d stars: built twice" % stars)
		check(Cups.of(stars, look) != Cups.of(stars, Look.of_color(5)), "%d stars: two colors, one mesh" % stars)
