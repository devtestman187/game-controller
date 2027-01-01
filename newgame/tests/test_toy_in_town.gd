## The town's toy and the trophies' little drivers show the player's picked animal, face and hat.
extends "res://tests/case.gd"

const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const Cup := preload("res://scripts/town/town_cup.gd")
const Cups := preload("res://scripts/house/house_cups.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Angel := preload("res://scripts/toys/angel.gd")

## The head's middle is 2.1 over the feet (neck 0.85, head 1.25 over it) and its radius 0.95, so its top is 3.05.
## The bunny's ears end 1.3 + 0.65 over the middle: 4.05. The bear's end 0.76 + 0.41 over it: 3.27.
const BUNNY_ABOVE := 3.9
const BEAR_BELOW := 3.4
## A dog's ears hang: with no hat nothing of it stands far over the head's top.
const DOG_BELOW := 3.2
## The crown's tips end 0.8 + 0.13 over the head's top.
const CROWN_TOP := 3.98
## The room the trophy houses' cameras leave for a toy over its roof.
const TOY_ROOM := 4.2
const FROG_CROWN_FRONT := 0.5
## No crown reaches down over the eyes, whose tops are at 2.37.
const CROWN_FOOT := 2.6
## The elephant's ears reach 0.98 + 0.48 to each side, the bear's 0.78 + 0.34.
const ELEPHANT_HALF := 1.4
const BEAR_HALF := 1.2
## The toy's body is at most this far from its middle line.
const BODY_RADIUS := 0.78
## The light cup's and a house prize's triangles (test_town_reward.gd, test_house_cups.gd).
const LIGHT_MOST := 1000
const HOUSE_MOST := 500


func _points(mesh: Mesh) -> PackedVector3Array:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]


func _colors(mesh: Mesh) -> PackedColorArray:
	return mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]


func _body(look: PlayerLook, arms_up := false, away := false) -> Mesh:
	var toy := Toy.new(Kit.new()).make(look, arms_up, away)
	var out := (toy.get_node("Body") as MeshInstance3D).mesh
	toy.free()
	return out


func _reach(points: PackedVector3Array) -> Vector2:
	var out := Vector2.ZERO
	for p in points:
		out = out.max(Vector2(absf(p.x), p.y))
	return out


func _look(animal: String, hat := "none", face := "smile") -> PlayerLook:
	return PlayerLook.new(0, hat, animal, face)


func test_the_town_toy_has_the_animals_shape() -> void:
	for away: bool in [false, true]:
		var bunny := _reach(_points(_body(_look("bunny"), false, away)))
		var bear := _reach(_points(_body(_look("bear"), false, away)))
		var elephant := _reach(_points(_body(_look("elephant"), false, away)))
		check(bunny.y > BUNNY_ABOVE, "away %s: a bunny's ears end at %.2f" % [away, bunny.y])
		check(bear.y < BEAR_BELOW, "away %s: a bear ends at %.2f" % [away, bear.y])
		check(elephant.x > ELEPHANT_HALF, "away %s: an elephant reaches %.2f" % [away, elephant.x])
		check(bear.x < BEAR_HALF, "away %s: a bear reaches %.2f" % [away, bear.x])


func test_no_hat_is_no_hat() -> void:
	var dog := _reach(_points(_body(_look("dog"))))
	check(dog.y < DOG_BELOW, "a bare dog ends at %.2f" % dog.y)


func test_each_face_is_another_town_toy_at_rest() -> void:
	var seen: Array[PackedVector3Array] = []
	for face in PlayerLook.FACES:
		var points := _points(_body(_look("cat", "none", face)))
		check(not seen.has(points), "%s is a face of its own" % face)
		seen.append(points)


## As Shape Race: the cheering face takes over, but glasses, star eyes and the halo stay.
func test_a_cheering_toy_keeps_glasses_star_eyes_and_halo_only() -> void:
	var smiling := _points(_body(_look("cat", "none", "smile"), true))
	for face: String in ["wink", "tongue", "teeth", "googly"]:
		check(_points(_body(_look("cat", "none", face), true)) == smiling, face + ": cheers as anyone does")
	for face: String in ["cool", "star", "angel"]:
		check(_points(_body(_look("cat", "none", face), true)) != smiling, face + ": keeps its thing")


func test_a_cheering_toy_does_not_keep_its_resting_face() -> void:
	for face: String in ["smile", "cool"]:
		check(_points(_body(_look("dog", "none", face), false)) != _points(_body(_look("dog", "none", face), true)),
			face + ": another face in the air")


func test_under_the_crown_the_halo_shows_over_its_tips_and_stays_in_the_toys_room() -> void:
	for animal: String in ["bear", "bunny"]:
		var toy := Toy.new(Kit.new()).make(_look(animal, "none", "angel"), false, false, true)
		var crown := Crown.put_on(toy, Kit.new().material)
		crown.visible = true
		await mount(toy, Vector2i(640, 360))
		var mesh := (toy.get_node("Body") as MeshInstance3D).mesh
		var points := _points(mesh)
		var colors := _colors(mesh)
		var high := 0.0
		for i in points.size():
			if colors[i].to_html(false) == Angel.GOLD.to_html(false):
				high = maxf(high, points[i].y)
		check(high > CROWN_TOP and high <= TOY_ROOM, "%s: the halo ends at %.2f" % [animal, high])
		unmount()


## A frog's eyes stand up on its head, their middles 0.4 toward the face and their fronts 0.76: its crown is small and
## sits behind them. Every other toy's crown reaches 0.9 forward.
func test_a_frogs_crown_leaves_its_eyes_free() -> void:
	for animal: String in ["bear", "frog"]:
		var toy := Toy.new(Kit.new()).make(_look(animal), false, false, true)
		var crown := Crown.put_on(toy, Kit.new().material)
		var box := crown.transform * crown.mesh.get_aabb()
		if animal == "frog":
			check(box.end.z <= FROG_CROWN_FRONT, "the frog's crown reaches %.2f forward" % box.end.z)
		else:
			check(box.end.z > FROG_CROWN_FRONT, "the bear's crown reaches %.2f forward" % box.end.z)
		check(box.end.y <= TOY_ROOM and box.position.y >= CROWN_FOOT, "%s: the crown is from %.2f to %.2f" % [animal,
			box.position.y, box.end.y])
		toy.free()


func test_a_lions_wings_come_to_its_body() -> void:
	var mesh := _body(_look("lion", "none", "angel"))
	var points := _points(mesh)
	var colors := _colors(mesh)
	var nearest := INF
	for i in points.size():
		if points[i].z < -0.2 and points[i].y < 2.0 and colors[i].to_html(false) == Kit.WHITE.to_html(false):
			nearest = minf(nearest, Vector2(points[i].x, points[i].z).length())
	check(nearest <= BODY_RADIUS, "the nearest of the wings is %.2f from the middle" % nearest)


func _prizes(look: PlayerLook) -> Dictionary[String, PackedVector3Array]:
	var cups := Cup.new(Kit.new())
	var house: PackedVector3Array = Cups.car(look).arrays[Mesh.ARRAY_VERTEX]
	return {"the cup's car": _points(cups.car(look)), "the light cup": _points(cups.light(look)), "a house's car": house}


func test_each_face_is_another_prize() -> void:
	var seen := {}
	for face in PlayerLook.FACES:
		var prizes := _prizes(_look("bear", "none", face))
		for prize in prizes:
			var before: Array = seen.get_or_add(prize, [])
			check(not before.has(prizes[prize]), "%s: %s is a face of its own" % [prize, face])
			before.append(prizes[prize])


func test_each_animal_is_another_prize() -> void:
	var seen := {}
	for animal in PlayerLook.ANIMALS:
		var prizes := _prizes(_look(animal))
		for prize in prizes:
			var before: Array = seen.get_or_add(prize, [])
			check(not before.has(prizes[prize]), "%s: the %s has its own shape" % [prize, animal])
			before.append(prizes[prize])


func test_the_small_prizes_stay_small_for_every_animal_face_and_hat() -> void:
	var cups := Cup.new(Kit.new())
	var light := 0
	var house := 0
	for animal in PlayerLook.ANIMALS:
		for hat: String in ["none", "party", "antenna", "bow", "cap", "tuft"]:
			for face in PlayerLook.FACES:
				var look := _look(animal, hat, face)
				light = maxi(light, _points(cups.light(look)).size() / 3)
				var points: PackedVector3Array = Cups.car(look).arrays[Mesh.ARRAY_VERTEX]
				house = maxi(house, points.size() / 3)
	check(light <= LIGHT_MOST, "the largest light cup: %d" % light)
	check(house <= HOUSE_MOST, "the largest house car: %d" % house)
