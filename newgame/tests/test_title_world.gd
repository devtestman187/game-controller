## The title's world (scripts/title/title_world.gd): built in steps, then moved by one clock, and framed between the
## name and the buttons on every screen with the cars under the prizes.
extends "res://tests/title_case.gd"

const Sizes := preload("res://scripts/house/house_sizes.gd")
const TitleCars := preload("res://scripts/title/title_cars.gd")
const TitleStreet := preload("res://scripts/title/title_street.gd")
const TitleActs := preload("res://scripts/title/title_acts.gd")


func test_the_world_is_seen_only_after_its_last_step() -> void:
	var world := TitleWorld.new()
	await mount(world, SCREENS[0])
	var steps := world.steps()
	check(steps.size() > 10, "%d steps" % steps.size())
	for i in steps.size():
		check(not world.is_built() and not world.visible, "built or seen before step %d" % i)
		if not steps.is_empty():
			steps[i].run.call()
	check(world.is_built() and world.visible, "not built and seen after the last step")
	unmount()


## The toys' code is read on a thread while the street is built; running a step that needs it before it is in would
## stop the picture.
func test_no_toy_or_driver_is_made_before_the_step_that_waits_for_their_code() -> void:
	# Toys kept from an earlier test would need no steps.
	preload("res://scripts/town/town_toy.gd")._built.clear()
	var world := TitleWorld.new()
	await mount(world, SCREENS[0])
	var kinds: Array[String] = []
	var gates: Array[int] = []
	for step in world.steps():
		if step.waits_for.is_valid():
			gates.append(kinds.size())
		kinds.append(step.kind)
	eq(gates.size(), 1, "steps that wait")
	for needs: String in ["toy head", "toy body", "toy", "title_driver"]:
		check(not gates.is_empty() and kinds.find(needs) > gates[0], "%s at %d, the wait at %s" % [needs,
			kinds.find(needs), gates])
	# Nothing of the street itself waits.
	check(not gates.is_empty() and kinds.find("ground") < gates[0], "the street waits for the toys' code")
	unmount()


func test_without_a_show_it_is_calm_at_once_with_every_floor_there() -> void:
	var world := await built(SCREENS[0])
	eq(world.time_s, 8.5, "clock")
	eq(world.is_show_over(), true, "show over")
	eq(world.is_calm(), true, "calm")
	for i in 4:
		var newest := world.find_child("Tower%d" % i, true, false)
		check(newest != null, "tower %d" % i)
		if newest != null and newest.get_node("Newest").get("mesh") != null:
			check((newest.get_node("Newest") as Node3D).visible, "the new floor is not in")
	unmount()


func test_the_new_floor_is_not_there_until_the_prize_has_landed() -> void:
	var world := await built(SCREENS[0], true)
	world.advance(5.0)
	var tower := world.find_child("Tower2", true, false)
	check(tower != null and not (tower.get_node("Newest") as Node3D).visible, "the floor is there at 5 s")
	world.advance(2.5)
	check(tower != null and (tower.get_node("Newest") as Node3D).visible, "no floor at 7.5 s")
	unmount()


func test_the_show_is_over_once_for_each_show() -> void:
	var world := await built(SCREENS[0], true)
	var said := [0]
	world.show_over.connect(func() -> void: said[0] += 1)
	for i in 100:
		world.advance(0.1)
	eq(said[0], 1, "after one show")
	world.begin(false)
	for i in 100:
		world.advance(0.1)
	eq(said[0], 1, "after a calm begin")
	world.begin(true)
	world.advance(9.0)
	eq(said[0], 2, "after the next show")
	unmount()


func test_resting_the_clock_stands() -> void:
	var world := await built(SCREENS[0], true)
	world.advance(1.0)
	world.resting = true
	world.advance(3.0)
	eq(world.time_s, 1.0, "clock while resting")
	world.resting = false
	world.advance(0.5)
	eq(world.time_s, 1.5, "clock after")
	unmount()


func test_moving_to_another_parent_changes_nothing_in_the_picture() -> void:
	var world := await built(SCREENS[0], true)
	world.resting = true
	world.resting = false
	world.advance(6.0)
	world.resting = true
	var before := _picture(world)
	var holder := Node3D.new()
	world.get_parent().add_child(holder)
	world.reparent(holder)
	await settle()
	eq(_picture(world), before, "nodes after the move")
	check(not before.is_empty(), "nothing to see")
	var camera := world.find_child("Camera", true, false) as Camera3D
	check(camera != null and camera.current, "the camera is no longer the one")
	unmount()


## The towers' toys are the town's toys, and an angel's halo over one reaches 4.19 over its roof (measured for the
## trophy houses, house_layout.gd); a cheering one hops 0.55 more. None of that reaches over the name's foot.
func test_the_framing_keeps_room_for_ears_and_a_halo() -> void:
	for size in SCREENS:
		var world := await built(size)
		var camera := world.find_child("Camera", true, false) as Camera3D
		var street := world.find_child("Street", true, false) as TitleStreet
		check(camera != null and street != null, "no camera or street")
		if camera == null or street == null:
			return
		var winner := TitleActs.winner(world.turn)
		for i in 4:
			var high := 4.74 if i == winner else 4.19
			var roof := Vector3((i - 1.5) * 8.0, street.top_of(i), 0.4)
			var y := camera.unproject_position(roof + Vector3(0, high, 0)).y
			check(y >= size.y * NAME_FOOT - 0.5, "%s: tower %d reaches %.0f px, the name ends at %.0f" % [size, i, y,
				size.y * NAME_FOOT])
		unmount()


func test_the_cars_never_cover_the_lowest_floors_prize() -> void:
	for size in SCREENS:
		var world := await built(size)
		var camera := world.find_child("Camera", true, false) as Camera3D
		check(camera != null, "no camera")
		if camera == null:
			return
		var cars := world.find_child("Cars", true, false) as TitleCars
		var closest := INF
		for time: float in [0.0, 10.0]:
			world.advance(time)
			for z: float in TitleCars.LANES:
				# The highest drivers' tops along a lane are a straight line on the screen.
				var from := camera.unproject_position(Vector3(-20, cars.top_y(), z))
				var to := camera.unproject_position(Vector3(20, cars.top_y(), z))
				for i in 4:
					for x: float in [-1.8, 1.8]:
						var foot := camera.unproject_position(Vector3((i - 1.5) * 8.0 + x,
							Sizes.BASE_HIGH + Sizes.LEDGE, Sizes.DEEP * 0.5))
						var top := lerpf(from.y, to.y, inverse_lerp(from.x, to.x, foot.x))
						closest = minf(closest, top - foot.y)
		check(closest > 2.0, "%s: a car's top %.0f px under a prize's foot" % [size, closest])
		unmount()


func test_the_street_stands_between_the_name_and_the_buttons() -> void:
	for size in SCREENS:
		var world := await built(size, true)
		var camera := world.find_child("Camera", true, false) as Camera3D
		check(camera != null, "no camera")
		if camera == null:
			return
		var seen := Rect2()
		var cars := Rect2()
		# The clock at 0.1, then 3.1 (the cars) and 7.4 s (the cheer).
		for delta: float in [0.1, 3.0, 4.3]:
			world.advance(delta)
			for node: Node in _solid(world):
				var each := _on_screen(camera, node as MeshInstance3D)
				# Cars come in from one side and leave by the other: only their height counts.
				if str(node.get_path()).contains("/Cars/"):
					cars = each if cars.size == Vector2.ZERO else cars.merge(each)
				else:
					seen = each if seen.size == Vector2.ZERO else seen.merge(each)
		check(cars.size != Vector2.ZERO, "%s: no cars seen" % size)
		check(cars.end.y <= size.y * BUTTONS_TOP + 1.0, "%s: cars under the buttons at %.0f" % [size, cars.end.y])
		check(seen.position.y >= size.y * NAME_FOOT - 1.0, "%s: over the name at %.0f" % [size, seen.position.y])
		check(seen.end.y <= size.y * BUTTONS_TOP + 1.0, "%s: under the buttons at %.0f" % [size, seen.end.y])
		check(seen.position.x >= 0.0 and seen.end.x <= size.x, "%s: past the sides: %s" % [size, seen])
		seen = seen.merge(cars.intersection(Rect2(Vector2.ZERO, size)))
		# For a 6-year-old the street is large: from the toys' heads to the road, most of the band.
		var band := size.y * (BUTTONS_TOP - NAME_FOOT)
		check(seen.size.y > band * 0.75 or seen.size.x > size.x * 0.85, "%s: small in its band: %s" % [size, seen])
		unmount()


func test_the_own_toys_color_is_on_the_waving_toy() -> void:
	var plain := await built(SCREENS[2])
	var was := _body(plain)
	unmount()
	var world := TitleWorld.new()
	world.own_look = PlayerLook.new(4, "cap")
	await mount(world, SCREENS[2])
	for step in world.steps():
		step.run.call()
	check(_body(world) != null and _body(world) != was, "the first toy looks as before")
	unmount()


func test_the_name_is_moved_by_the_worlds_clock() -> void:
	var world := await built(SCREENS[0], true)
	var sign := preload("res://scripts/title/title_name.gd").new()
	world.name_sign = sign
	world.get_parent().add_child(sign)
	sign.lay_out(Rect2(100, 10, 1000, 200))
	world.advance(0.05)
	eq(sign.shown_pieces(), 0, "pieces at the start")
	world.advance(3.0)
	check(sign.shown_pieces() > 17, "%d pieces at 3 s" % sign.shown_pieces())
	unmount()


func test_the_daylight_is_the_towns() -> void:
	var town := preload("res://scripts/house/house_light.gd")
	var world := await built(SCREENS[0], false)
	var suns := world.find_children("*", "DirectionalLight3D", true, false)
	var airs := world.find_children("*", "WorldEnvironment", true, false)
	eq([suns.size(), airs.size()], [1, 1], "a sun and the air")
	if suns.size() == 1 and airs.size() == 1:
		var sun := suns[0] as DirectionalLight3D
		var air := (airs[0] as WorldEnvironment).environment
		eq(sun.light_color, town.SUN_COLOR, "the sun's color")
		check(is_equal_approx(sun.light_energy, town.SUN_ENERGY), "the sun's strength: %f" % sun.light_energy)
		eq(air.ambient_light_color, town.AIR_COLOR, "the air's color")
		check(is_equal_approx(air.ambient_light_energy, town.AIR_ENERGY), "the air's: %f" % air.ambient_light_energy)
	unmount()


func _body(world: TitleWorld) -> Mesh:
	var toy := world.find_child("Toy0", true, false)
	return null if toy == null else (toy.get_node("Body") as MeshInstance3D).mesh


func _picture(world: TitleWorld) -> Array[String]:
	var out: Array[String] = []
	for node in world.find_children("*", "Node3D", true, false):
		var one := node as Node3D
		out.append("%s %s %s" % [one.name, one.global_transform, one.is_visible_in_tree()])
	return out


# The towers, the toys and the cars: what must stay between the name and the buttons.
func _solid(world: TitleWorld) -> Array[Node]:
	var out: Array[Node] = []
	for owner_name: String in ["Tower0", "Tower1", "Tower2", "Tower3", "Toys", "Cars"]:
		var owner := world.find_child(owner_name, true, false)
		if owner == null:
			continue
		for node in owner.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			# The road runs past both sides, under the buttons too.
			if mesh.name != "Road" and mesh.mesh != null and mesh.is_visible_in_tree():
				out.append(mesh)
	return out


func _on_screen(camera: Camera3D, node: MeshInstance3D) -> Rect2:
	var box := node.global_transform * node.mesh.get_aabb()
	var out := Rect2(camera.unproject_position(box.get_endpoint(0)), Vector2.ZERO)
	for i in 8:
		out = out.expand(camera.unproject_position(box.get_endpoint(i)))
	return out


## Test pages (and Settings) stand in the top corners; the crown hangs between the name and the right one.
func test_the_crown_hangs_clear_of_the_name_and_the_corner_button() -> void:
	const Title := preload("res://scripts/party/screens/title_page.gd")
	const Parts := preload("res://scripts/party/screens/party_parts.gd")
	for screen in SCREENS:
		var world := await built(screen)
		var area := Rect2(Vector2.ZERO, screen)
		var sign := TitleWorld.TitleName.new()
		world.add_sibling(sign)
		sign.lay_out(Title.name_rect(area))
		world.name_sign = sign
		world.lay_out(area, Title.name_rect(area).end.y, Title.buttons_top(area))
		var crown := world.find_child("Crown", true, false) as Node3D
		var camera := world.get_viewport().get_camera_3d()
		check(crown != null, "no crown")
		if crown != null:
			var box := _solid_box(crown, camera)
			check(box.position.x >= sign.ink_rect().end.x - 0.02 * area.size.y, "%s: %s over the name" % [screen, box])
			check(box.end.x <= Parts.corner_rect(area).position.x, "%s: %s under the corner button" % [screen, box])
			check(box.position.y >= 0.0, "%s: %s cut off at the top" % [screen, box])
		sign.free()
		unmount()


## Where the solid parts of `of` are on the screen; its light rays may go anywhere.
func _solid_box(of: Node3D, camera: Camera3D) -> Rect2:
	var out := Rect2()
	for mesh: MeshInstance3D in of.find_children("*", "MeshInstance3D", true, false) + ([of] if of is MeshInstance3D else []):
		if mesh.name == "Light":
			continue
		for i in 8:
			var at := camera.unproject_position(mesh.global_transform * mesh.get_aabb().get_endpoint(i))
			out = Rect2(at, Vector2.ZERO) if out == Rect2() else out.expand(at)
	return out
