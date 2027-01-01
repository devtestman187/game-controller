## The race's 3D world. A tile is 3.2 units and the 14-tile board is centered on the origin, x to the right and tile y
## to +z, so a tile (x, y) stands at ((x - 7) * 3.2, (y - 7) * 3.2).
extends "res://tests/case.gd"

const RaceWorld := preload("res://scripts/race/race_world.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

const SIZE := Vector2i(956, 440)


## A world showing loop_a, whose numbers most tests here are worked out from.
func _world(car_scale := 1.0) -> RaceWorld:
	var world := RaceWorld.new(car_scale)
	await mount(world, SIZE)
	world.update(_session())
	return world


# The world as it is built, showing the game's track.
func _game_world() -> RaceWorld:
	var world := RaceWorld.new()
	await mount(world, SIZE)
	return world


func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_a"
	return RaceSession.new(options, 1)


func _track() -> RallyTrack:
	return RallyTrack.by_id("loop_a")


func _at(tile_x: float, tile_y: float, height := 0.0) -> Vector3:
	return Vector3((tile_x - 7.0) * 3.2, height, (tile_y - 7.0) * 3.2)


func _near(got: Vector3, want: Vector3, what: String) -> void:
	check(got.distance_to(want) < 0.05, "%s: got %s, want %s" % [what, got, want])


# Puts the player's car at a progress and offset of the loop, in tiles.
func _put(session: RaceSession, progress: float, lateral: float) -> RallyCar:
	var car: RallyCar = session.sim.cars["you"]
	var p := _track().point_beside(progress, lateral)
	car.x = p.x
	car.y = p.y
	return car


func test_four_cars_stand_on_the_grid_where_the_rules_put_them() -> void:
	var world := await _world()
	world.update(_session())
	eq(world.cars.size(), 4, "cars")
	# The line is at (1.7, 3.7) on a straight heading up. Rows wait 0.5 and 1.3 tiles behind it, lanes 0.4 each side.
	_near(world.cars["cpu1"].position, _at(1.3, 4.2), "cpu1")
	_near(world.cars["cpu2"].position, _at(2.1, 4.2), "cpu2")
	_near(world.cars["cpu3"].position, _at(1.3, 5.0), "cpu3")
	_near(world.cars["you"].position, _at(2.1, 5.0), "you")
	# The nose is -Z, and up the board is -z.
	_near(-world.cars["you"].basis.z.normalized(), Vector3(0, 0, -1), "nose")
	for id: String in world.cars:
		check(world.cars[id].get_node_or_null("Driver") is MeshInstance3D, "driver on " + id)
	# A bear, a cat, a bunny and a dog: 6 + 4 + 4 + 4.
	eq(world.wheels.multimesh.instance_count, 18, "wheels")


func test_only_the_players_car_carries_the_marker() -> void:
	var world := await _world()
	var marked: Array[String] = []
	for id: String in world.cars:
		if world.cars[id].get_node_or_null("Marker") != null:
			marked.append(id)
	eq(marked, ["you"] as Array[String], "marked cars")


func test_a_freed_world_leaves_no_node_behind() -> void:
	var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var world := RaceWorld.new()
	world.free()
	eq(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), before, "nodes without a parent")


func test_the_car_size_setting_scales_the_model_and_nothing_else() -> void:
	var world := await _world(0.8)
	world.update(_session())
	# Drawn a tenth under the setting: 0.8 x 0.9 = 0.72.
	check(is_equal_approx(world.cars["you"].basis.get_scale().x, 0.72), "scale %s" % world.cars["you"].basis.get_scale())
	_near(world.cars["you"].position, _at(2.1, 5.0), "place")


func test_each_ramp_reaches_its_height_at_the_lip_on_its_own_half() -> void:
	var world := await _world()
	var vertices: PackedVector3Array = (world.ramps.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var track := _track()
	# Lip progress and side from the rules' track: the right of the heading is 1.
	for ramp: Vector2 in [Vector2(32.8, -1.0), Vector2(2.9, 1.0)]:
		# Both edges of the top are beveled 0.55 units (0.17 tiles) in: from the middle, and from the road's edge.
		for across: float in [0.17, 0.83]:
			var p := track.point_beside(ramp.x, ramp.y * across)
			var want := _at(p.x, p.y, 1.6)
			var found := false
			for v in vertices:
				found = found or v.distance_to(want) < 0.05
			check(found, "ramp at %.1f has no lip corner %s" % [ramp.x, want])
	var high := 0
	var wrong := 0
	for v in vertices:
		if v.y < 0.2:
			continue
		var x := v.x / 3.2 + 7.0
		var y := v.z / 3.2 + 7.0
		var side := -1.0 if fposmod(track.nearest_progress(x, y), track.length()) > 20.0 else 1.0
		high += 1
		if track.lateral_offset(x, y) * side < -0.05:
			wrong += 1
	check(high > 0, "no raised vertices")
	eq(wrong, 0, "raised vertices on the other half")


func test_a_car_climbs_a_ramp_on_its_half_only() -> void:
	var world := await _world()
	var session := _session()
	# 0.2 tiles short of the first lip, on a ramp 3 units (0.94 tiles) long and 1.6 high: 1.6 * (1 - 0.2/0.94) = 1.26.
	_put(session, 32.6, -0.5)
	world.update(session)
	check(absf(world.cars["you"].position.y - 1.26) < 0.05, "on the ramp %.2f" % world.cars["you"].position.y)
	_put(session, 32.6, 0.5)
	world.update(session)
	eq(world.cars["you"].position.y, 0.0, "beside the ramp")


func test_a_jumping_car_rises_and_its_shadow_stays_on_the_ground_below() -> void:
	var world := await _world()
	var session := _session()
	var car := _put(session, 33.2, -0.5)
	car.take_off(1.0, 0.5)
	world.update(session)
	var body: Node3D = world.cars["you"]
	var shadow: Node3D = world.shadows["you"]
	check(body.position.y > 2.0, "height at the top of the jump %.2f" % body.position.y)
	check(shadow.position.y < 0.2, "shadow height %.2f" % shadow.position.y)
	var apart := Vector2(body.position.x - shadow.position.x, body.position.z - shadow.position.z).length()
	check(apart < 0.05, "shadow %.2f away" % apart)
	car.land()
	world.update(session)
	eq(body.position.y, 0.0, "landed")


func test_a_bolt_the_player_took_is_hidden_until_the_next_lap() -> void:
	var world := await _world()
	var session := _session()
	# The six bolts of loop A, by their place in the track's item list.
	eq(world.bolts.keys(), [1, 3, 5, 8, 11, 13], "bolt items")
	var car: RallyCar = session.sim.cars["you"]
	car.x = session.sim.world.positions[1].x
	car.y = session.sim.world.positions[1].y
	session.sim.car_items["you"].update(0.0, 0.0, false)
	var other: RallyCar = session.sim.cars["cpu1"]
	other.x = session.sim.world.positions[3].x
	other.y = session.sim.world.positions[3].y
	session.sim.car_items["cpu1"].update(0.0, 0.0, false)
	world.update(session)
	eq(world.bolts[1].visible, false, "taken by the player")
	eq(world.bolts[3].visible, true, "taken by another car")
	session.sim.car_items["you"].lap_started()
	world.update(session)
	eq(world.bolts[1].visible, true, "next lap")


## On the big screen every bolt shows; once that is so, a picture has nothing to write. A bolt hidden from outside tells.
func test_on_the_shared_screen_the_bolts_are_set_once() -> void:
	var world := await _world()
	var session := _session()
	world._pieces.place(session.sim, "")
	eq(world.bolts[1].visible, true, "shown")
	world.bolts[1].visible = false
	world._pieces.place(session.sim, "")
	eq(world.bolts[1].visible, false, "written again in the next picture")


## The sign stands still while the rabbit crosses, so it is placed once a crossing. Moved from outside, it tells.
func test_the_sign_is_placed_once_a_crossing() -> void:
	var world := await _world()
	var session := _session()
	session.sim.world.rabbit.first_start_s = 5.0
	world._pieces.place(session.sim, "", 4.0)
	var stands := world.sign_post.position
	check(world.sign_post.visible and stands != Vector3.ZERO, "placed as it warns")
	world.sign_post.position = Vector3.ZERO
	world._pieces.place(session.sim, "", 5.2)
	eq(world.sign_post.position, Vector3.ZERO, "placed again in the same crossing")
	# A crossing every 12 s: the second, at 17 s, comes from the other side; the third, at 29 s, is as the first.
	world._pieces.place(session.sim, "", 15.6)
	check(world.sign_post.position != Vector3.ZERO and world.sign_post.position != stands, "the other side")
	world._pieces.place(session.sim, "", 27.6)
	eq(world.sign_post.position, stands, "the first side again")


func test_the_rabbit_waits_while_warned_crosses_while_active_and_is_away_otherwise() -> void:
	var world := await _world()
	var session := _session()
	var track := _track()
	session.sim.world.rabbit.first_start_s = 5.0
	# Time, shown, on the road. The warning is 1.5 s long, a crossing 0.8 s.
	for step: Array in [[3.0, false, false], [3.6, true, false], [5.4, true, true], [5.9, false, false],
			[15.6, true, false], [17.4, true, true]]:
		var time: float = step[0]
		var shown: bool = step[1]
		var on_road: bool = step[2]
		session.sim.time_s = time
		world.update(session)
		eq(world.rabbit.visible, shown, "rabbit at %.1f" % time)
		eq(world.sign_post.visible, shown, "sign at %.1f" % time)
		if not shown:
			continue
		var x := world.rabbit.position.x / 3.2 + 7.0
		var y := world.rabbit.position.z / 3.2 + 7.0
		eq(track.distance_to_centerline(x, y) <= 1.0, on_road, "rabbit on the road at %.1f" % time)
		check(absf(track.nearest_progress(x, y) - 33.28) < 0.3, "rabbit at its crossing at %.1f" % time)


func test_the_town_and_the_trees_stand_off_the_road_of_loop_a() -> void:
	var world := await _world()
	var spots := world.scenery_spots()
	check(spots.size() >= 40, "only %d things stand in the town" % spots.size())
	var nearest := INF
	for spot in spots:
		nearest = minf(nearest, _track().distance_to_centerline(spot.x, spot.y))
	# The road's edge is 1 tile out, so this leaves 0.9 tiles of verge.
	check(nearest >= 1.9, "something %.2f tiles from the centerline" % nearest)


func _triangles(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		var arrays := (mesh as ArrayMesh).surface_get_arrays(s)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		total += vertices.size() / 3
	return total


func _node_triangles(node: Node) -> int:
	var total := 0
	if node is MeshInstance3D:
		total += _triangles((node as MeshInstance3D).mesh)
	if node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		total += _triangles(many.mesh) * many.instance_count
	for child in node.get_children():
		total += _node_triangles(child)
	return total


func test_everything_together_is_under_the_triangle_limit() -> void:
	var total := _node_triangles(await _game_world())
	check(total <= 60000, "%d triangles" % total)
	check(total >= 5000, "only %d triangles" % total)


func test_the_four_heaviest_vehicles_are_under_the_triangle_limit_too() -> void:
	# With their wheels: the dog's car, the dino's jet, the bear's truck and the cat's car, each with its own driver.
	var players: Array[RacePlayer] = []
	for animal: String in ["dog", "dino", "bear", "cat"]:
		var id := "you" if players.is_empty() else "cpu%d" % players.size()
		players.append(RacePlayer.new(id, players.size(), "", animal))
	var world := RaceWorld.new(1.0, "you", players)
	await mount(world, SIZE)
	eq(world.wheels.multimesh.instance_count, 18, "wheels")
	var total := _node_triangles(world)
	check(total <= 60000, "%d triangles" % total)


func test_a_window_run_stays_under_the_draw_and_triangle_limits() -> void:
	var out := []
	var method := RenderingServer.get_current_rendering_method()
	var code := OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"),
		"--rendering-method", method, "--script", "res://tests/measure_race.gd"], out, true)
	var found := RegEx.create_from_string("MEASURE draws=(\\d+) prims=(\\d+)").search(
		"\n".join(PackedStringArray(out)))
	eq(code, 0, "window run exit code")
	check(found != null, "window run printed its counts")
	if found == null:
		return
	var draws := found.get_string(1).to_int()
	var prims := found.get_string(2).to_int()
	print(found.get_string(0))
	check(draws <= 60, "draws %d over 60" % draws)
	check(prims <= 60000, "triangles %d over 60000" % prims)
	# A run that drew nothing must not pass.
	check(draws >= 8, "draws %d: nothing was drawn" % draws)
	check(prims >= 3000, "triangles %d: nothing was drawn" % prims)
