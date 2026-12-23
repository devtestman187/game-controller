## The arrow, stars and puffs round a driver on the big screen: each for its own reaction only, popping in and out, on
## the screen and off the ranking, the same at the same time, and gone in a new race.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")

const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)
## A sixth of a second: longer than a pop.
const POPPED := 10
## Arrows, stars, puffs out for one driver, by reaction: one arrow, three stars bumped and five won, three puffs.
const WANTED: Dictionary[DriverState.Kind, Vector3i] = {
	DriverState.Kind.PLAIN: Vector3i(0, 0, 0), DriverState.Kind.TURN: Vector3i(0, 0, 0),
	DriverState.Kind.GAIN: Vector3i(1, 0, 0), DriverState.Kind.BUMP: Vector3i(0, 0, 3),
	DriverState.Kind.BUMPED: Vector3i(0, 3, 0), DriverState.Kind.WIN: Vector3i(0, 5, 0)}
## The head is a ball in the driver's mesh, its middle 1.25 over the neck.
const HEAD_MIDDLE := Vector3(0, 1.25, 0)


# Still in the countdown, so that no rule moves a car or ends a forced reaction.
func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	var seats: Array[RacePlayer] = []
	for i in 4:
		seats.append(RacePlayer.new("p%d" % i, i))
	return RaceSession.new(options, 1, seats)


func _view() -> View:
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(_session())
	return view


func _force(view: View, id: String, kind: DriverState.Kind) -> void:
	var state: DriverState = view._poses.of(id)
	if state.kind != kind:
		state.kind = kind
		state.since_s = 0.0


func _run_pictures(view: View, pictures: int) -> void:
	for i in pictures:
		view.update(STEP_S)


func _kinds(view: View) -> Array[MultiMeshInstance3D]:
	return [view._effects.arrows, view._effects.stars, view._effects.puffs]


func _out(many: MultiMeshInstance3D) -> int:
	return many.multimesh.visible_instance_count if many.visible else 0


func _counts(view: View) -> Vector3i:
	var kinds := _kinds(view)
	return Vector3i(_out(kinds[0]), _out(kinds[1]), _out(kinds[2]))


# A shape's place out of the drawn buffer: three rows of four numbers.
func _at(many: MultiMeshInstance3D, index: int) -> Transform3D:
	var buffer := many.multimesh.buffer
	var rows: Array[Vector4] = []
	for row in 3:
		var from := index * 12 + row * 4
		rows.append(Vector4(buffer[from], buffer[from + 1], buffer[from + 2], buffer[from + 3]))
	return Transform3D(Basis(Vector3(rows[0].x, rows[1].x, rows[2].x), Vector3(rows[0].y, rows[1].y, rows[2].y),
		Vector3(rows[0].z, rows[1].z, rows[2].z)), Vector3(rows[0].w, rows[1].w, rows[2].w))


func _places(view: View) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for many in _kinds(view):
		for i in _out(many):
			out.append(_at(many, i))
	return out


# The box on the screen of one shape out, from the eight corners of its mesh's box.
func _on_screen(view: View, many: MultiMeshInstance3D, index: int) -> Rect2:
	var at := _at(many, index)
	var local := many.multimesh.mesh.get_aabb()
	var box := Rect2(view.camera.unproject_position(at * local.get_endpoint(0)), Vector2.ZERO)
	for corner in 8:
		box = box.expand(view.camera.unproject_position(at * local.get_endpoint(corner)))
	return box


func _head(view: View, id: String) -> Vector2:
	var driver := view.cars[id].get_node("Driver") as Node3D
	return view.camera.unproject_position(driver.global_transform * HEAD_MIDDLE)


func test_each_effect_is_out_for_its_reaction_and_only_then() -> void:
	var view := await _view()
	for kind: DriverState.Kind in WANTED:
		view.show_session(_session())
		_run_pictures(view, 1)
		eq(_counts(view), Vector3i.ZERO, "before %s" % DriverState.Kind.find_key(kind))
		_force(view, "p0", kind)
		_run_pictures(view, POPPED)
		eq(_counts(view), WANTED[kind], "arrows, stars, puffs for %s" % DriverState.Kind.find_key(kind))


func test_nothing_is_drawn_before_a_reaction_and_after_it() -> void:
	var view := await _view()
	for many in _kinds(view):
		check(not many.visible, "%s drawn with no reaction" % many.name)
	_force(view, "p0", DriverState.Kind.GAIN)
	_run_pictures(view, POPPED)
	check(view._effects.arrows.visible, "no arrow on a gain")
	check(not view._effects.stars.visible and not view._effects.puffs.visible, "stars or puffs drawn on a gain")
	# A gain shows 0.9 s: 60 pictures are past it.
	_run_pictures(view, 60)
	eq(view._poses.of("p0").kind, DriverState.Kind.PLAIN, "the gain is over")
	for many in _kinds(view):
		check(not many.visible, "%s still drawn" % many.name)


func _wide(view: View) -> float:
	var arrows := view._effects.arrows
	return _on_screen(view, arrows, 0).size.x if _out(arrows) == 1 else 0.0


func test_an_effect_pops_in_and_out_by_size() -> void:
	var view := await _view()
	_force(view, "p0", DriverState.Kind.GAIN)
	_run_pictures(view, 1)
	var first := _wide(view)
	_run_pictures(view, 19)
	var full := _wide(view)
	check(first > 0.0 and first < full * 0.6, "arrow %.1f px wide at once, %.1f px when out" % [first, full])
	# 20 pictures and 32 more are 0.87 s of the gain's 0.9 s.
	_run_pictures(view, 32)
	var last := _wide(view)
	check(last > 0.0 and last < full * 0.6, "arrow %.1f px wide at the end, %.1f px when out" % [last, full])


func test_an_effect_taken_over_shrinks_away() -> void:
	var view := await _view()
	_force(view, "p0", DriverState.Kind.GAIN)
	_run_pictures(view, POPPED)
	var full := _wide(view)
	_force(view, "p0", DriverState.Kind.BUMPED)
	_run_pictures(view, 4)
	var going := _wide(view)
	check(going > 0.0 and going < full, "arrow %.1f px wide as a knock takes over, %.1f before" % [going, full])
	_run_pictures(view, POPPED)
	eq(_counts(view), Vector3i(0, 3, 0), "after the takeover")


func test_the_shapes_stand_beside_the_head_over_it_and_at_the_bumper() -> void:
	var view := await _view()
	_force(view, "p0", DriverState.Kind.GAIN)
	_force(view, "p1", DriverState.Kind.BUMPED)
	_force(view, "p2", DriverState.Kind.BUMP)
	_run_pictures(view, POPPED)
	var arrow := _on_screen(view, view._effects.arrows, 0)
	var head := _head(view, "p0")
	check(arrow.position.x > head.x, "arrow from x %.0f, head at %.0f" % [arrow.position.x, head.x])
	check(absf(arrow.get_center().y - head.y) < arrow.size.y, "arrow not at the head's height")
	for i in 3:
		var star := _on_screen(view, view._effects.stars, i)
		check(star.get_center().y < _head(view, "p1").y, "star %d not over the head" % i)
	var body := view.cars["p2"]
	var ahead := -body.global_basis.z.normalized()
	for i in 3:
		var puff := _at(view._effects.puffs, i).origin
		var along := (puff - body.global_position).dot(ahead)
		check(along > 1.5, "puff %d is %.2f ahead of the car's middle" % [i, along])


# How many shapes leave the screen or lie in `corner`, over 40 pictures.
func _astray(view: View, corner: Rect2) -> int:
	var screen := Rect2(Vector2.ZERO, Vector2(SIZE))
	var out := 0
	for picture in 40:
		view.update(STEP_S)
		# With nothing out there is nothing to judge.
		out += 1 if _counts(view) == Vector3i.ZERO else 0
		for many in _kinds(view):
			for i in _out(many):
				var box := _on_screen(view, many, i)
				out += 0 if screen.encloses(box) and not box.intersects(corner) else 1
	return out


# Every effect at once, one reaction to a car, with p0's kind turning through them.
func _all_out(view: View, turn: int) -> void:
	var kinds: Array[DriverState.Kind] = [DriverState.Kind.GAIN, DriverState.Kind.BUMP, DriverState.Kind.BUMPED,
		DriverState.Kind.WIN]
	for i in 4:
		var state: DriverState = view._poses.of("p%d" % i)
		state.kind = kinds[(i + turn) % 4]
		state.since_s = 0.0


func test_no_shape_leaves_the_screen_with_a_car_at_each_edge() -> void:
	var view := await _view()
	var session := view._session
	# Far off the board each way: the picture holds such a car at that edge of the screen.
	for way: Vector2 in [Vector2(-60, 0), Vector2(60, 0), Vector2(0, -60), Vector2(0, 60)]:
		for i in 4:
			var car: RallyCar = session.sim.cars["p%d" % i]
			car.x = way.x + 7.0
			car.y = way.y + 5.0
		for turn in 4:
			_run_pictures(view, POPPED)
			_all_out(view, turn)
			eq(_astray(view, Rect2()), 0, "shapes off the screen, cars toward %s, turn %d" % [way, turn])


func test_no_shape_goes_under_the_ranking() -> void:
	var view := await _view()
	var hud := Hud.new()
	view.get_viewport().add_child(hud)
	hud.lay_out(Rect2(Vector2.ZERO, Vector2(SIZE)))
	hud.refresh(view._session, 0.0)
	await settle()
	var corner := hud.ranking.covered()
	for row in hud.ranking.rows:
		check(corner.encloses(row.get_global_rect()), "%s outside the ranking's box" % row.name)
	check(corner.end.x > SIZE.x * 0.9 and corner.position.y < SIZE.y * 0.1, "the ranking's box is %s" % corner)
	# A corner as wide as the ranking's, laid over each car in turn, so that the shapes must make way.
	view.update(STEP_S)
	for turn in 4:
		_all_out(view, turn)
		var head := _head(view, "p0")
		view.keep_off = Rect2(head + Vector2(20, -120), corner.size)
		_run_pictures(view, POPPED)
		eq(_astray(view, view.keep_off), 0, "shapes under the corner, turn %d" % turn)


func test_the_same_time_gives_the_same_places_and_later_others() -> void:
	var first := await _view()
	var second := await _view()
	for view: View in [first, second]:
		_all_out(view, 0)
		_run_pictures(view, POPPED)
	eq(_places(first).size(), 12, "shapes out: 1 arrow, 3 puffs, 3 and 5 stars")
	eq(_places(first), _places(second), "places at the same time")
	var before := _places(first)
	_run_pictures(first, 5)
	check(_places(first) != before, "nothing moves as the time passes")


func test_a_new_race_is_clear() -> void:
	var view := await _view()
	_all_out(view, 0)
	_run_pictures(view, POPPED)
	check(_counts(view) != Vector3i.ZERO, "nothing out to clear")
	view.show_session(_session())
	eq(_counts(view), Vector3i.ZERO, "at once")
	_run_pictures(view, 1)
	eq(_counts(view), Vector3i.ZERO, "a picture later")
