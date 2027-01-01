## The title's rally pack (scripts/title/title_cars.gd): four cars with drivers on a road below the trophy towers.
extends "res://tests/case.gd"

const TitleCars := preload("res://scripts/title/title_cars.gd")
const TitleRoad := preload("res://scripts/title/title_road.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Meshes := preload("res://scripts/vehicles/vehicle_meshes.gd")
const Table := preload("res://scripts/vehicles/vehicle_table.gd")

const SCRIPT := "res://scripts/title/title_cars.gd"
## The trophy house's lowest floor begins here (house_sizes.gd: the foundation's height), and its front is here
## (half of its 3.0 depth).
const FLOOR_FOOT := 1.19
const FRONT_Z := 1.5
## The sketch's camera: its eye's height, and how far it stands for a picture 24.6 units high at 30 degrees.
const EYE_Y := 6.5
const EYE_Z := 45.9
## Half the width the camera sees at the road, on a wide phone, plus half a car: farther out nothing is seen.
const OUT_X := 24.0
const CARS: Array[String] = ["Car0", "Car1", "Car2", "Car3"]
## The animals of the pack's colors 5, 6, 7 and 4; their wheels, first to last: tractor 4, motorcycle 3, jet 4, boat 4.
const ANIMALS: Array[String] = ["elephant", "lion", "dino", "frog"]
const FIRST_WHEEL: Array[int] = [0, 4, 7, 11]
const WHEELS := 15


## One mesh now shown.
class Shown:
	var node: MeshInstance3D = null
	var name := ""
	var draws := 0
	var triangles := 0


func _built() -> TitleCars:
	var out := TitleCars.new()
	tree.root.add_child(out)
	_mounted.append(out)
	for step in out.steps():
		step.run.call()
	return out


func _part(pack: TitleCars, path: String) -> Node3D:
	var out := pack.get_node_or_null(path) as Node3D
	check(out != null, "no node %s" % path)
	return out if out != null else Node3D.new()


func _shown(node: Node) -> Array[Shown]:
	var out: Array[Shown] = []
	if node is Node3D and not (node as Node3D).is_visible_in_tree():
		return out
	var mesh: Mesh = null
	var copies := 1
	if node is MeshInstance3D:
		mesh = (node as MeshInstance3D).mesh
	elif node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		mesh = many.mesh
		copies = many.instance_count
	if mesh != null:
		var triangles := 0
		for i in mesh.get_surface_count():
			var points: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			triangles += points.size() / 3
		var one := Shown.new()
		one.node = node as MeshInstance3D
		one.name = str(node.name)
		one.draws = mesh.get_surface_count()
		one.triangles = triangles * copies
		out.append(one)
	for child in node.get_children():
		out.append_array(_shown(child))
	return out


func test_the_pack_and_its_road_take_at_most_8_draws_and_10000_triangles() -> void:
	var pack := _built()
	pack.pose(1.75)
	var draws := 0
	var triangles := 0
	for one in _shown(pack):
		draws += one.draws
		triangles += one.triangles
	check(draws >= 7 and draws <= 8, "draws: %d" % draws)
	check(triangles > 4000 and triangles <= 10000, "triangles: %d" % triangles)
	print("TITLE-CARS draws=%d triangles=%d" % [draws, triangles])


## Whether a vertex of the car has this color; a vertex color is kept in 8 bits.
func _painted(pack: TitleCars, path: String, color: Color) -> bool:
	var car := _part(pack, path) as MeshInstance3D
	var colors: PackedColorArray = car.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for got in colors:
		if absf(got.r - color.r) + absf(got.g - color.g) + absf(got.b - color.b) < 0.02:
			return true
	return false


## The computer cars' animals follow their colors 5, 6, 7 and 4: elephant, lion, dino, frog. Only the elephant has a
## trunk, a shade paler than it (0.18); the lion and the dino have a snout paler still (0.72), the others none.
func test_the_drivers_are_the_animals_of_their_colors() -> void:
	var pack := _built()
	for i in 4:
		var color: Color = PlayerColors.of([5, 6, 7, 4][i])
		eq(_painted(pack, CARS[i], color.lightened(0.18)), i == 0, "a trunk on " + CARS[i])
		eq(_painted(pack, CARS[i], color.lightened(0.72)), i == 1 or i == 2, "a snout on " + CARS[i])


func test_each_car_is_one_mesh_but_for_its_wheels_and_one_waving_arm() -> void:
	var pack := _built()
	for i in 4:
		var car := _part(pack, CARS[i]) as MeshInstance3D
		if car != null:
			eq(car.mesh.get_surface_count(), 1, "surfaces of " + CARS[i])
			eq(car.get_child_count(), 1 if i == 0 else 0, "parts under " + CARS[i])
	var wheels := _part(pack, "Wheels") as MultiMeshInstance3D
	if wheels != null:
		eq(wheels.multimesh.instance_count, WHEELS, "wheels")


func test_before_and_after_the_race_only_the_road_is_seen() -> void:
	var pack := _built()
	for at: float in [-0.1, 3.6]:
		pack.pose(1.75)
		pack.pose(at)
		var names: Array[String] = []
		for one in _shown(pack):
			names.append(one.name)
		eq(names, ["Road"] as Array[String], "seen at %.1f s" % at)


func test_the_pack_comes_from_off_the_screen_and_leaves_it() -> void:
	var pack := _built()
	for at: float in [0.0, 3.5]:
		pack.pose(at)
		for path: String in CARS:
			var x := _part(pack, path).position.x
			check(absf(x) >= OUT_X, "%s at x %.1f at %.1f s" % [path, x, at])


func test_every_car_crosses_the_middle_of_the_picture_toward_the_right() -> void:
	var pack := _built()
	for path: String in CARS:
		var crossed := false
		var last := -INF
		for k in 71:
			pack.pose(k * 0.05)
			var x := _part(pack, path).position.x
			check(x > last, "%s goes back at %.2f s" % [path, k * 0.05])
			crossed = crossed or absf(x) < 3.0
			last = x
		check(crossed, "%s never in the middle" % path)


func test_each_computer_car_is_its_animals_vehicle() -> void:
	var pack := _built()
	for i in 4:
		var car := _part(pack, CARS[i]) as MeshInstance3D
		var colors := _corners(car.mesh)
		var body := _corners(Meshes.body_mesh(ANIMALS[i], PlayerColors.of([5, 6, 7, 4][i])))
		var missing := 0
		for at: Vector3i in body:
			missing += int(not colors.has(at))
		eq(missing, 0, "%s: corners of the %s missing" % [CARS[i], ANIMALS[i]])


## A vehicle's corners, in hundredths of a car unit.
func _corners(mesh: Mesh) -> Dictionary:
	var out := {}
	var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in points:
		out[Vector3i((p * 100.0).round())] = true
	return out


func test_the_jet_on_the_title_has_its_shining_flame() -> void:
	var car := _part(_built(), "Car2") as MeshInstance3D
	var material := car.mesh.surface_get_material(0) as StandardMaterial3D
	check(material != null and material.emission_enabled, "the jet's car gives no light")


func test_wheels_are_the_vehicles_own_and_stay_on_the_road_under_their_car() -> void:
	var pack := _built()
	var wheels := _part(pack, "Wheels") as MultiMeshInstance3D
	if wheels == null or wheels.multimesh.instance_count != WHEELS:
		check(false, "wheels: %s" % (0 if wheels == null else wheels.multimesh.instance_count))
		return
	pack.pose(1.0)
	for i in 4:
		var car := _part(pack, CARS[i])
		var own := Table.of(ANIMALS[i]).wheels
		for w in own.size():
			var wheel := _place(wheels.multimesh, FIRST_WHEEL[i] + w)
			var radius := own[w].basis.get_scale().y * 0.385
			# One radius (0.55 at the car's size 0.7, and the vehicle's own scale) over the road at -2.0.
			check(absf(wheel.origin.y - (-2.0 + radius)) < 0.01, "%s wheel %d at height %.3f" % [ANIMALS[i], w,
				wheel.origin.y])
			check(Vector2(wheel.origin.x - car.position.x, wheel.origin.z - car.position.z).length() < 1.6,
				"%s wheel %d at %s, its car at %s" % [ANIMALS[i], w, wheel.origin, car.position])


## The tractor's front wheel has radius 0.75 of the shared one and its back wheel 1.75: over the same road the front
## turns 1.75 / 0.75 = 2.333 times as far.
func test_a_small_wheel_turns_faster_than_a_big_one() -> void:
	var pack := _built()
	var wheels := _part(pack, "Wheels") as MultiMeshInstance3D
	if wheels.multimesh.instance_count != WHEELS:
		check(false, "wheels: %d" % wheels.multimesh.instance_count)
		return
	var turned: Array[float] = []
	for w: int in [0, 2]:
		pack.pose(1.0)
		var before := _place(wheels.multimesh, w).basis.orthonormalized()
		pack.pose(1.002)
		var after := _place(wheels.multimesh, w).basis.orthonormalized()
		turned.append(before.get_rotation_quaternion().angle_to(after.get_rotation_quaternion()))
	# The car's own slide turns both the same, and is far smaller than the spin over 2 ms.
	check(turned[1] > 0.01 and absf(turned[0] / turned[1] - 2.333) < 0.15, "front %.4f, back %.4f rad" % turned)


func test_each_car_is_built_in_one_step_of_at_most_8_ms() -> void:
	var took := await smallest(func() -> Array[float]:
		var out: Array[float] = [0.0]
		var pack := TitleCars.new()
		tree.root.add_child(pack)
		for step in pack.steps():
			var from := Time.get_ticks_usec()
			step.run.call()
			if step.kind == "title_car":
				out[0] = maxf(out[0], (Time.get_ticks_usec() - from) / 1000.0)
		pack.free()
		return out, 8.0)
	print("TITLE-CARS slowest car ms %.2f" % took[0])
	check(took[0] < 8.0, "a car takes %.2f ms" % took[0])


func test_the_springs_bob_a_little() -> void:
	var pack := _built()
	var low := INF
	var high := -INF
	for k in 60:
		pack.pose(1.0 + k * 0.02)
		var y := _part(pack, "Car1").position.y
		low = minf(low, y)
		high = maxf(high, y)
	check(high - low > 0.03 and high - low < 0.12, "bob of %.3f" % (high - low))


func test_the_first_driver_waves() -> void:
	var pack := _built()
	var arm := _part(pack, "Car0/Arm")
	pack.pose(1.0)
	var first := arm.basis
	pack.pose(1.13)
	check(not first.is_equal_approx(arm.basis), "the arm stands still")


func test_the_dust_is_one_picture_of_at_most_24_and_hangs_on_the_clock_alone() -> void:
	var pack := _built()
	var dust := _part(pack, "Dust") as MultiMeshInstance3D
	if dust == null:
		return
	var many := dust.multimesh
	check(many.instance_count > 0 and many.instance_count <= 24, "dust: %d" % many.instance_count)
	pack.pose(1.6)
	var first: Array[Transform3D] = []
	for i in many.instance_count:
		first.append(_place(many, i))
	pack.pose(2.9)
	check(_place(many, 0) != first[0], "the dust stands")
	pack.pose(1.6)
	for i in many.instance_count:
		eq(_place(many, i), first[i], "puff %d after going back" % i)


## One place of a MultiMesh, read from its numbers: the headless engine keeps those, not the places.
func _place(many: MultiMesh, number: int) -> Transform3D:
	var data := many.buffer
	var each := 16 if many.use_colors else 12
	if data.size() < (number + 1) * each:
		return Transform3D()
	var at := number * each
	return Transform3D(Vector3(data[at], data[at + 4], data[at + 8]), Vector3(data[at + 1], data[at + 5], data[at + 9]),
		Vector3(data[at + 2], data[at + 6], data[at + 10]), Vector3(data[at + 3], data[at + 7], data[at + 11]))


## The highest corner of anything in the pack, over the whole race.
func _highest(pack: TitleCars) -> float:
	var out := -INF
	for k in 176:
		pack.pose(k * 0.02)
		for one in _shown(pack):
			if one.node == null or one.name == "Road":
				continue
			var box := one.node.global_transform * one.node.mesh.get_aabb()
			out = maxf(out, box.end.y)
	return out


func test_top_y_is_the_top_of_the_tallest_driver() -> void:
	var pack := _built()
	var seen := _highest(pack)
	check(pack.top_y() >= seen - 0.001 and pack.top_y() <= seen + 0.3, "top_y %.2f, seen %.2f" % [pack.top_y(), seen])


func test_no_driver_covers_the_lowest_floor() -> void:
	var pack := _built()
	for path: String in CARS:
		pack.pose(1.75)
		var z := _part(pack, path).position.z
		# Where the eye's line over the driver's top meets the towers' front.
		var at_front := EYE_Y + (pack.top_y() - EYE_Y) * (EYE_Z - FRONT_Z) / (EYE_Z - z)
		check(pack.top_y() > -1.0, "no driver: top %.2f" % pack.top_y())
		check(at_front < FLOOR_FOOT, "%s reaches %.2f at the towers, their floor begins at %.2f" % [path, at_front,
			FLOOR_FOOT])


func test_the_road_lies_below_the_lawn_behind_a_bank() -> void:
	var pack := _built()
	check(TitleRoad.SPAN.x > 3.0 and TitleRoad.SPAN.y > TitleRoad.SPAN.x, "road %s" % TitleRoad.SPAN)
	var road := _part(pack, "Road") as MeshInstance3D
	if road == null:
		return
	var points: PackedVector3Array = road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var far := INF
	var far_y := -INF
	var on_asphalt_z := 0
	for p in points:
		far = minf(far, p.z)
		if p.z < TitleRoad.SPAN.x + 0.001:
			far_y = maxf(far_y, p.y)
		if p.y > -1.9 and p.z > 6.5 and p.z < 9.5:
			on_asphalt_z += 1
	check(absf(far - TitleRoad.SPAN.x) < 0.001, "the mesh begins at z %.2f" % far)
	check(absf(far_y) < 0.001, "it meets the lawn at y %.2f" % far_y)
	eq(on_asphalt_z, 0, "corners standing up out of the road between the lanes' edges")


func test_a_step_run_again_in_any_order_leaves_one_of_each() -> void:
	var pack := _built()
	var steps := pack.steps()
	steps.reverse()
	for step in steps:
		step.run.call()
	eq(pack.get_child_count(), 7, "road, four cars, wheels, dust")
	check(steps.size() >= 6, "steps: %d" % steps.size())


func test_the_road_shows_before_any_car_does() -> void:
	var pack := TitleCars.new()
	tree.root.add_child(pack)
	_mounted.append(pack)
	pack.pose(1.0)
	for step in pack.steps():
		step.run.call()
	var names: Array[String] = []
	for one in _shown(pack):
		names.append(one.name)
	eq(names, ["Road"] as Array[String], "seen before the first pose")


## Every script reached from `path` by preload and extends, with the one that reached it first.
func _graph(path: String) -> Dictionary[String, String]:
	var found: Dictionary[String, String] = {path: ""}
	var todo: Array[String] = [path]
	var link := RegEx.create_from_string("(?:preload\\(|extends )\"(res://[^\"]+)\"")
	while not todo.is_empty():
		var from: String = todo.pop_back()
		if not from.ends_with(".gd"):
			continue
		for hit in link.search_all(FileAccess.get_file_as_string(from)):
			var to := hit.get_string(1)
			if not found.has(to):
				found[to] = from
				todo.append(to)
	return found


func _chain(found: Dictionary[String, String], at: String) -> String:
	var out := at
	while found[at] != "":
		at = found[at]
		out = at + " -> " + out
	return out


func test_what_the_cars_load_holds_nothing_of_the_race() -> void:
	var found := _graph(SCRIPT)
	check(found.has("res://scripts/models.gd"), "the walk finds no mesher")
	var bytes := 0
	for path: String in found:
		bytes += FileAccess.get_file_as_string(path).to_utf8_buffer().size()
		# The animals' heads come in when the cars are built, not with the title's code (title_drivers.gd).
		for barred: String in ["scripts/rally/", "race_world", "shape_scene", "scripts/race/", "scripts/toys/"]:
			check(not path.contains(barred), "loads %s" % _chain(found, path))
	check(bytes < 55 * 1024, "%d KB loaded" % (bytes / 1024))
	print("TITLE-CARS graph scripts=%d kb=%.1f" % [found.size(), bytes / 1024.0])


## The mobile renderer reads a mesh back from the graphics card, which took most of the road's step.
func test_a_piece_added_many_times_is_read_back_once() -> void:
	var piece := TitleCars.Models.Mesher.new()
	piece.quad([Vector3.ZERO, Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)], Color.WHITE)
	var copy := piece.mesh(null)
	var all := TitleCars.Models.Mesher.new()
	all.add_mesh(copy, Transform3D.IDENTITY)
	# With nothing left in the mesh, a second read would find no surface.
	copy.clear_surfaces()
	all.add_mesh(copy, Transform3D.IDENTITY)
	# A quad is two triangles, added twice.
	eq(all.triangles(), 4, "triangles")
