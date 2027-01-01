## The sparks where two cars touch in a bump (race_sparks.gd): their shape, how many are live, where they sit and how big,
## and that they are gone 0.3 s after the touch, on the big screen and in the race for one. The bump is put in by hand,
## as in test_race_hit_view.gd.
extends "res://tests/case.gd"

const Sparks := preload("res://scripts/race/race_sparks.gd")
const HitLook := preload("res://scripts/race/race_hit_look.gd")
const Loading := preload("res://scripts/race/race_loading.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Same := preload("res://tests/test_race_cars_same.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RaceOptions := preload("res://scripts/race/race_options.gd")
const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

## One burst is one triangle; the race world's triangle limit counts every instance, hidden or not, so the sparks
## may add at most one triangle per car in the race (four cars, race_hit_look.gd MAX_BURSTS).
const TRIANGLES_PER_BURST := 1
const TRIANGLE_BUDGET := 4
const SPARK_S := 0.3
## Sizes in car units: the radius 3.2, the growth from half at age 0, and the end size 3.2 (0.5 + 0.5 * 8/9 at age 0.2).
const START_SIZE := 1.6
const MID_SIZE := 3.2 * (0.5 + 0.5 * 8.0 / 9.0)
const SIZE_TOL := 1e-3
## The middle of two cars 4 apart, raised 1.2 and moved 2.5 toward a camera that stands straight above it at 1.2.
const MIDDLE := Vector3(2.0, 1.2, 0.0)
const TOWARD := Vector3(0.0, 0.0, 2.5)
const CAR_GAP := 4.0
const SIZE := Vector2i(1920, 1080)
const STEP_S := 1.0 / 60.0
const LAG_S := STEP_S
const PROGRESS := 0.2
const LEFT_TILES := -0.5
const RIGHT_TILES := 0.5
const WORLD_SIZE := Vector2i(956, 440)
const PLAYER := "you"
const BUMPER := "cpu1"
## Float slack for a position check, in car units.
const POS_TOL := 1e-4


func _stage(count: int) -> Node3D:
	var root := Node3D.new()
	for i in count:
		var car := Node3D.new()
		car.name = "c%d" % i
		car.position = Vector3(float(i) * CAR_GAP, 0.0, 0.0)
		root.add_child(car)
	var camera := Camera3D.new()
	camera.name = "Camera"
	camera.position = Vector3(MIDDLE.x, MIDDLE.y, 10.0)
	root.add_child(camera)
	return root


func _cars_of(root: Node3D, count: int) -> Dictionary[String, Node3D]:
	var cars: Dictionary[String, Node3D] = {}
	for i in count:
		cars["c%d" % i] = root.get_node("c%d" % i) as Node3D
	return cars


func _burst(a_id: String, b_id: String, start_s: float) -> HitLook.Burst:
	var burst := HitLook.Burst.new()
	burst.a_id = a_id
	burst.b_id = b_id
	burst.start_s = start_s
	return burst


func _node(root: Node) -> MultiMeshInstance3D:
	return root.find_child("Sparks", true, false) as MultiMeshInstance3D


## The instances shown: zero while the node is hidden or missing.
func _shown(node: MultiMeshInstance3D) -> int:
	if node == null or not node.visible:
		return 0
	return node.multimesh.visible_instance_count


## One instance's transform, read from the buffer (three rows of four numbers: basis columns, then the origin).
func _transform_of(node: MultiMeshInstance3D, slot: int) -> Transform3D:
	var b := node.multimesh.buffer
	var at := slot * 12
	var x := Vector3(b[at], b[at + 4], b[at + 8])
	var y := Vector3(b[at + 1], b[at + 5], b[at + 9])
	var z := Vector3(b[at + 2], b[at + 6], b[at + 10])
	return Transform3D(Basis(x, y, z), Vector3(b[at + 3], b[at + 7], b[at + 11]))


func test_mesh_is_one_triangle() -> void:
	var made := Sparks.mesh()
	eq(made.get_faces().size() / 3, TRIANGLES_PER_BURST, "mesh: one triangle per burst")


func test_four_bursts_stay_within_the_triangle_budget() -> void:
	var made := Sparks.mesh()
	var in_all := (made.get_faces().size() / 3) * HitLook.MAX_BURSTS
	eq(HitLook.MAX_BURSTS, 4, "budget: four cars, four bursts")
	check(in_all <= TRIANGLE_BUDGET, "budget: the sparks are at most 4 triangles, got %d" % in_all)


func test_no_bursts_hides_the_node() -> void:
	var root := _stage(2)
	await mount(root, SIZE)
	var sparks := Sparks.new(Kit.new(), root)
	sparks.update(HitLook.new(), _cars_of(root, 2), root.get_node("Camera") as Camera3D)
	var node := _node(root)
	check(node != null and not node.visible, "no bursts: the Sparks node exists and is hidden")


func test_one_burst_shows_one_instance_and_four_show_four() -> void:
	var root := _stage(12)
	await mount(root, SIZE)
	var sparks := Sparks.new(Kit.new(), root)
	var cars := _cars_of(root, 12)
	var camera := root.get_node("Camera") as Camera3D
	var hits := HitLook.new()
	hits.now_s = 1.0
	hits.bursts.append(_burst("c0", "c1", 1.0))
	sparks.update(hits, cars, camera)
	eq(_shown(_node(root)), 1, "one burst: one instance shows")
	for k in range(1, HitLook.MAX_BURSTS):
		hits.bursts.append(_burst("c%d" % (2 * k), "c%d" % (2 * k + 1), 1.0))
	sparks.update(hits, cars, camera)
	eq(_shown(_node(root)), HitLook.MAX_BURSTS, "four bursts: four instances show")


func test_a_burst_is_gone_at_0_3_s_and_not_before() -> void:
	var root := _stage(2)
	await mount(root, SIZE)
	var sparks := Sparks.new(Kit.new(), root)
	var cars := _cars_of(root, 2)
	var camera := root.get_node("Camera") as Camera3D
	var hits := HitLook.new()
	hits.bursts.append(_burst("c0", "c1", 1.0))
	hits.now_s = 1.29
	sparks.update(hits, cars, camera)
	eq(_shown(_node(root)), 1, "age 0.29 s: still one spark burst")
	hits.now_s = 1.3
	sparks.update(hits, cars, camera)
	eq(_shown(_node(root)), 0, "age 0.3 s: the burst is gone")


func test_the_burst_sits_between_the_cars_and_toward_the_camera() -> void:
	var root := _stage(2)
	await mount(root, SIZE)
	var sparks := Sparks.new(Kit.new(), root)
	var hits := HitLook.new()
	hits.bursts.append(_burst("c0", "c1", 0.0))
	sparks.update(hits, _cars_of(root, 2), root.get_node("Camera") as Camera3D)
	var at := _transform_of(_node(root), 0).origin
	check(at.is_equal_approx(MIDDLE + TOWARD), "place: middle raised 1.2 and 2.5 toward the camera, got %s" % at)


func test_the_size_grows_from_half_to_full_with_age() -> void:
	var root := _stage(2)
	await mount(root, SIZE)
	var sparks := Sparks.new(Kit.new(), root)
	var cars := _cars_of(root, 2)
	var camera := root.get_node("Camera") as Camera3D
	var hits := HitLook.new()
	hits.bursts.append(_burst("c0", "c1", 1.0))
	hits.now_s = 1.0
	sparks.update(hits, cars, camera)
	var first := _transform_of(_node(root), 0).basis.x.length()
	check(absf(first - START_SIZE) < SIZE_TOL, "size: half the radius at age 0, got %f" % first)
	hits.now_s = 1.2
	sparks.update(hits, cars, camera)
	var later := _transform_of(_node(root), 0).basis.x.length()
	check(absf(later - MID_SIZE) < SIZE_TOL, "size: ease-out at age 0.2, got %f" % later)
	check(later > first, "size: grows with age")


func test_the_loading_screen_draws_the_sparks_once() -> void:
	var names: Array[String] = []
	for entry in Loading.entries():
		names.append(entry.name)
	check(names.has("race sparks"), "loading: the list has race sparks")
	var made := Sparks.warm_up_node()
	eq(made.multimesh.instance_count, 1, "loading: one instance of the mesh")


## The big screen: a hit shows the sparks, and they are hidden 0.3 s later.
func test_party_view_shows_the_sparks_of_a_hit_and_hides_them_after_0_3_s() -> void:
	var session := Same._race(4)
	var view := PartyView.new()
	await mount(view, SIZE)
	var ids := session.car_ids()
	_park(session, ids[0], LEFT_TILES)
	_park(session, ids[1], RIGHT_TILES)
	view.show_session(session)
	_bump(session, ids[0], ids[1])
	view.update(STEP_S)
	eq(_shown(_node(view)), 1, "party: the hit shows one burst")
	_run(session, 0.2 + LAG_S)
	view.update(STEP_S)
	eq(_shown(_node(view)), 1, "party: still shown at 0.2 s")
	_run(session, 0.1)
	view.update(STEP_S)
	eq(_shown(_node(view)), 0, "party: hidden at 0.3 s")


## The race for one: the same, in the 3D world.
func test_world_shows_the_sparks_of_a_hit_and_hides_them_after_0_3_s() -> void:
	var session := _world_session()
	var world := RaceWorld.new()
	await mount(world, WORLD_SIZE)
	_park(session, BUMPER, LEFT_TILES)
	_park(session, PLAYER, RIGHT_TILES)
	_bump(session, BUMPER, PLAYER)
	world.update(session, STEP_S)
	eq(_shown(_node(world)), 1, "world: the hit shows one burst")
	_run(session, 0.2 + LAG_S)
	world.update(session, STEP_S)
	eq(_shown(_node(world)), 1, "world: still shown at 0.2 s")
	_run(session, 0.1)
	world.update(session, STEP_S)
	eq(_shown(_node(world)), 0, "world: hidden at 0.3 s")


func _world_session() -> RaceSession:
	var options := RaceOptions.new()
	options.track_id = "loop_a"
	return RaceSession.new(options, 1)


func _park(session: RaceSession, id: String, lateral: float) -> void:
	var track := session.sim.track
	var car: RallyCar = session.sim.cars[id]
	var at := track.point_beside(PROGRESS, lateral)
	var ahead := track.tangent_at(PROGRESS)
	car.x = at.x
	car.y = at.y
	car.heading = atan2(ahead.y, ahead.x)


## Lets `seconds` of race time pass, in runs of 0.05 s (race_session.gd MAX_CATCH_UP_S).
func _run(session: RaceSession, seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		var part := minf(left, 0.05)
		session.run_for(part)
		left -= part


func _bump(session: RaceSession, bumper: String, hit: String) -> void:
	var event := RallySimEvent.new(bumper, RallyCar.Event.BUMP)
	event.other_id = hit
	session._untaken.append(event)
