## The room the trophy houses' cameras leave for the toy on the roof, against the toy itself (town_toy.gd) with every
## hat and the winner's crown, its arms hanging, thrown up, and anywhere on the way, as the toy cheers.
extends "res://tests/case.gd"

const Layout := preload("res://scripts/house/house_layout.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Crown := preload("res://scripts/town/town_crown.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")

## The places an arm is looked at on its way from hanging to thrown up, both ends with it.
const ARM_STEPS := 50
## Measured before: a toy's arm, halfway up, ends this far from its middle.
const HALF_LEAST := 2.34
const VIEWS: Array[Vector2] = [Vector2(1920, 1080), Vector2(1280, 800), Vector2(1024, 768)]


func test_the_layout_holds_the_toy_with_every_hat() -> void:
	var reach := _toy_reach()
	check(reach.x >= HALF_LEAST, "a toy reaches %.3f to the side" % reach.x)
	check(Layout.TOY_HALF >= reach.x, "half width %.3f, the toy needs %.3f" % [Layout.TOY_HALF, reach.x])
	check(Layout.TOY_HIGH >= reach.y, "height %.3f, the toy needs %.3f" % [Layout.TOY_HIGH, reach.y])


## The narrow houses' toys reach out further than their flags, so the outer ones decide whether all are in the picture.
func test_the_outer_toys_are_in_the_picture_of_a_full_street() -> void:
	var reach := _toy_reach()
	for view in VIEWS:
		for roof: float in [3.814, 29.21]:
			var eye := Layout.row(8, roof, view, Rect2(Vector2.ZERO, view))
			var far := absf(Layout.places(8)[0].x) + reach.x
			# 1.5% of the width stays free at each side: 0.97 of the half picture. Where the width decides the size of
			# 8 houses, a 1-star prize at 1.5% would be under 46 px of 1080 (45.9 on the TV, less on the tablets), so
			# the margin is 1% (0.98): low roofs on every screen, and tall ones on the 4:3 tablet. Else the height
			# decides and there is room.
			var most := 0.9801 if roof < 10.0 or view == VIEWS[2] else 0.9701
			for x: float in [-far, far]:
				var q := eye.affine_inverse() * Vector3(x, roof + reach.y * 0.5, 0)
				var across := q.x / -q.z / (tan(deg_to_rad(13.0)) * view.x / view.y)
				check(absf(across) <= most, "%s, roof %.1f: a toy at %.4f of the half width" % [view, roof, across])


# Every animal with every hat, and each with the angel, whose halo and wings go farthest.
func _looks() -> Array[PlayerLook]:
	var out: Array[PlayerLook] = []
	for animal in PlayerLook.ANIMALS:
		for hat: String in CarParts.PICKABLE_HATS:
			out.append(PlayerLook.new(0, hat, animal))
			out.append(PlayerLook.new(0, hat, animal, "angel"))
	return out


# (half width, height) of the widest and highest toy, over every look and every place of its arms.
func _toy_reach() -> Vector2:
	var toys := Toy.new(Kit.new())
	var out := Vector2.ZERO
	for look in _looks():
		for built_up: bool in [false, true]:
			var toy := toys.make(look, built_up, false, true)
			var crown := Crown.put_on(toy, toys.material())
			var body := toy.get_node("Body") as MeshInstance3D
			out = out.max(_reach(body, Transform3D.IDENTITY))
			if body.has_meta(Toy.UNDER_CROWN):
				var under := MeshInstance3D.new()
				under.mesh = body.get_meta(Toy.UNDER_CROWN)
				out = out.max(_reach(under, Transform3D.IDENTITY))
				under.free()
			out = out.max(_reach(crown, crown.transform))
			for side in 2:
				var arm := toy.get_node("ArmRight" if side == 0 else "ArmLeft") as MeshInstance3D
				for i in ARM_STEPS + 1:
					out = out.max(_reach(arm, Toy.arm_at(side, float(i) / ARM_STEPS, built_up)))
			toy.free()
	return out


func _reach(part: MeshInstance3D, place: Transform3D) -> Vector2:
	var out := Vector2.ZERO
	var points: PackedVector3Array = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for point in points:
		var p := place * point
		out = out.max(Vector2(absf(p.x), p.y))
	return out
