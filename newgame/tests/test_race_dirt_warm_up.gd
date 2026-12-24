## The dirt's first draw: during the count one piece of each kind is drawn where the camera looks and nothing shows it,
## so that the first dirt of the race does not wait. On the big screen and in the race for one.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const World := preload("res://scripts/race/race_world.gd")
const Dirt := preload("res://scripts/race/race_dirt.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")

const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)


func _session(seats := 4) -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	var players: Array[RacePlayer] = []
	for i in seats:
		players.append(RacePlayer.new("p%d" % i, i))
	return RaceSession.new(options, 1, players)


## The race for one has its own player, as the page makes it.
func _solo() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	return RaceSession.new(options, 1)


func _view() -> View:
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(_session())
	return view


func _world() -> World:
	var world := World.new()
	await mount(world, SIZE)
	return world


func _pools(dirt: Dirt) -> Array[MultiMeshInstance3D]:
	return [dirt.clods, dirt.dust, dirt.marks, dirt.leaves.many]


# The drawn multimeshes under `at` that are not one of the four pools but show one of their meshes.
func _warm(at: Node3D, dirt: Dirt) -> Array[MultiMeshInstance3D]:
	var pools := _pools(dirt)
	var meshes: Array[Mesh] = []
	for pool in pools:
		meshes.append(pool.multimesh.mesh)
	var out: Array[MultiMeshInstance3D] = []
	for node: Node in at.find_children("*", "MultiMeshInstance3D", true, false):
		var many := node as MultiMeshInstance3D
		if not pools.has(many) and meshes.has(many.multimesh.mesh) and many.is_visible_in_tree():
			out.append(many)
	return out


# Each kind is there once, as its pool draws it, inside the view and wholly under the ground.
func _check_one_of_each(at: Node3D, dirt: Dirt, camera: Camera3D, where: String) -> void:
	var warm := _warm(at, dirt)
	eq(warm.size(), 4, "%s: pieces in the count" % where)
	for pool in _pools(dirt):
		var same := warm.filter(func(many: MultiMeshInstance3D) -> bool:
			return many.multimesh.mesh == pool.multimesh.mesh)
		eq(same.size(), 1, "%s: pieces of %s" % [where, pool.name])
		if same.size() != 1:
			continue
		var many: MultiMeshInstance3D = same[0]
		var drawn := many.multimesh
		eq(drawn.instance_count, 1, "%s: places of %s" % [where, pool.name])
		check(drawn.visible_instance_count != 0, "%s: %s draws none" % [where, pool.name])
		eq([drawn.use_colors, drawn.transform_format, many.cast_shadow, many.layers, many.material_override],
			[pool.multimesh.use_colors, pool.multimesh.transform_format, pool.cast_shadow, pool.layers,
			pool.material_override], "%s: how %s is drawn" % [where, pool.name])
		check(many.get_world_3d() == pool.get_world_3d(), "%s: %s has other lights" % [where, pool.name])
		var place := many.global_transform * drawn.get_instance_transform(0)
		check(camera.is_position_in_frustum(place.origin), "%s: %s at %s is out of view" % [where, pool.name,
			place.origin])
		var top := (place * drawn.mesh.get_aabb()).end.y
		# The lawn lies at height 0.
		check(top < 0.0, "%s: %s reaches %s over the ground" % [where, pool.name, top])
		check((many.global_transform * many.custom_aabb).has_point(place.origin), "%s: %s is culled" % [where,
			pool.name])


# Runs the race's own count down, picture by picture.
func _start(view: View) -> void:
	while view._session.countdown_left_s() > 0.0:
		view._session.run_for(STEP_S)
		view.update(STEP_S)


func _out(many: MultiMeshInstance3D) -> int:
	return many.multimesh.visible_instance_count if many.visible else 0


func test_the_big_screen_draws_one_of_each_under_the_ground_in_the_count() -> void:
	var view := await _view()
	view.update(STEP_S)
	_check_one_of_each(view, view._dirt, view.camera, "the first picture")
	# Two seconds in, the count still runs.
	for i in 120:
		view._session.run_for(STEP_S)
		view.update(STEP_S)
	_check_one_of_each(view, view._dirt, view.camera, "after 2 s")


func test_the_race_for_one_draws_them_too() -> void:
	var world := await _world()
	var session := _solo()
	world.update(session)
	_check_one_of_each(world, world._dirt, world.camera, "the race for one")


func test_they_are_cleared_at_the_start_and_take_no_place_in_the_pools() -> void:
	var view := await _view()
	var rooms := _pools(view._dirt).map(func(pool: MultiMeshInstance3D) -> int: return pool.multimesh.instance_count)
	view.update(STEP_S)
	eq(_warm(view, view._dirt).size(), 4, "pieces in the count")
	for pool in _pools(view._dirt):
		eq(_out(pool), 0, "%s of the pool out in the count" % pool.name)
	_start(view)
	eq(_warm(view, view._dirt).size(), 0, "pieces at the start")
	var after := _pools(view._dirt).map(func(pool: MultiMeshInstance3D) -> int: return pool.multimesh.instance_count)
	eq(after, rooms, "the pools' places")
	# The race stands, as in a pause.
	for i in 60:
		view.update(STEP_S)
	eq(_warm(view, view._dirt).size(), 0, "pieces in a pause")


func test_a_second_race_on_the_big_screen_has_none() -> void:
	var view := await _view()
	view.update(STEP_S)
	eq(_warm(view, view._dirt).size(), 4, "pieces in the first count")
	_start(view)
	view.show_session(_session())
	view.update(STEP_S)
	eq(_warm(view, view._dirt).size(), 0, "pieces in the second count")


func test_a_race_for_one_left_and_started_again_has_none() -> void:
	var world := await _world()
	var session := _solo()
	world.update(session)
	eq(_warm(world, world._dirt).size(), 4, "pieces in the first count")
	while session.countdown_left_s() > 0.0:
		session.run_for(STEP_S)
		world.update(session, STEP_S)
	eq(_warm(world, world._dirt).size(), 0, "pieces at the start")
	# Leaving and "Again" both show the same world a new race.
	world.update(_solo())
	eq(_warm(world, world._dirt).size(), 0, "pieces in the next count")


func test_a_second_race_before_the_first_ends_its_count_still_draws_them() -> void:
	var view := await _view()
	view.update(STEP_S)
	view.show_session(_session())
	view.update(STEP_S)
	_check_one_of_each(view, view._dirt, view.camera, "the race that took over")
