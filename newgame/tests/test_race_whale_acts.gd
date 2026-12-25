## The whale's acts, driven by the race alone: a 1.5 s jump and big spout on the leader's new lap, a 4 s celebration
## with the winner's color when the first car finishes; always below the road behind and at most 120 drops.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const World := preload("res://scripts/race/race_world.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const Acts := preload("res://scripts/race/race_whale_acts.gd")
const Shapes := preload("res://scripts/race/race_whale_mesh.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

const SIZE := Vector2i(1920, 1080)
const UNITS := 3.2
const MIDDLE := Vector2(9.0, 6.0)
## Half a road of 2 tiles and the curb of 0.15 tiles outside it.
const CURB_EDGE := 1.15
const PICTURE_S := 0.05
## A rest bob is 0.1 units each way, so a whale this far over its rest height is jumping.
const JUMPED_UNITS := 0.25
const REST_Y := 2.2


func _session() -> RaceSession:
	var options := Options.new()
	options.track_id = "loop_b"
	options.laps = 5
	var players: Array[RacePlayer] = []
	for i in RaceSession.MAX_PLAYERS:
		players.append(RacePlayer.new("s%d" % i, i))
	return RaceSession.new(options, 1, players)


func _lap(session: RaceSession, id: String, laps: int) -> void:
	session.sim.cars[id].laps_completed = laps


func _finish(session: RaceSession, id: String) -> void:
	session.sim.cars[id].finished = true


# The acts, already watching a race at its start.
func _watching(session: RaceSession) -> Acts:
	var acts := Acts.new()
	acts.step(0.0, session)
	return acts


func test_the_start_of_a_race_is_at_rest() -> void:
	var session := _session()
	var acts := _watching(session)
	for i in 40:
		acts.step(0.1, session)
		eq(acts.kind, Acts.Kind.REST, "kind at the start")


func test_the_leaders_new_lap_starts_an_act_of_one_and_a_half_seconds() -> void:
	var session := _session()
	var acts := _watching(session)
	_lap(session, "s1", 1)
	acts.step(0.1, session)
	eq(acts.kind, Acts.Kind.LAP, "kind after the leader's lap")
	acts.step(1.4, session)
	eq(acts.kind, Acts.Kind.LAP, "kind 1.4 s in")
	acts.step(0.2, session)
	eq(acts.kind, Acts.Kind.REST, "kind 1.6 s in")


func test_a_car_behind_reaching_that_lap_starts_nothing() -> void:
	var session := _session()
	var acts := _watching(session)
	_lap(session, "s1", 1)
	acts.step(0.1, session)
	acts.step(2.0, session)
	_lap(session, "s2", 1)
	acts.step(0.1, session)
	eq(acts.kind, Acts.Kind.REST, "kind after a second car's lap 1")


func test_a_lap_during_an_act_is_dropped_not_queued() -> void:
	var session := _session()
	var acts := _watching(session)
	_lap(session, "s1", 1)
	acts.step(0.1, session)
	acts.step(0.5, session)
	_lap(session, "s1", 2)
	acts.step(0.0, session)
	check(absf(acts.at_s - 0.5) < 0.001, "the running act began again: at %.2f s" % acts.at_s)
	acts.step(1.1, session)
	eq(acts.kind, Acts.Kind.REST, "kind after the first act")
	acts.step(0.1, session)
	eq(acts.kind, Acts.Kind.REST, "the dropped lap came back")


func test_the_first_finish_wins_over_a_lap_act_and_lasts_four_seconds() -> void:
	var session := _session()
	var acts := _watching(session)
	_lap(session, "s1", 4)
	acts.step(0.1, session)
	acts.step(0.5, session)
	_lap(session, "s2", 5)
	_finish(session, "s2")
	acts.step(0.1, session)
	eq(acts.kind, Acts.Kind.CELEBRATION, "kind at the finish")
	eq(acts.winner, "s2", "winner")
	check(acts.at_s < 0.001, "the celebration starts %.2f s in" % acts.at_s)
	_lap(session, "s3", 6)
	acts.step(3.9, session)
	eq(acts.kind, Acts.Kind.CELEBRATION, "kind 3.9 s in")
	acts.step(0.2, session)
	eq(acts.kind, Acts.Kind.REST, "kind 4.1 s in")


func test_only_the_first_finish_is_celebrated() -> void:
	var session := _session()
	var acts := _watching(session)
	_finish(session, "s2")
	acts.step(0.1, session)
	acts.step(5.0, session)
	_finish(session, "s3")
	acts.step(0.1, session)
	eq(acts.kind, Acts.Kind.REST, "kind after the second finish")


## A race that counts how often its cars are ranked.
class Ranked:
	extends "res://scripts/race/race_session.gd"
	var rankings := 0

	func places() -> Array[String]:
		rankings += 1
		return super()


func test_the_cars_are_not_ranked_while_nobody_has_finished() -> void:
	var options := Options.new()
	options.track_id = "loop_b"
	var players: Array[RacePlayer] = [RacePlayer.new("s0", 0)]
	var session := Ranked.new(options, 1, players)
	var acts := Acts.new()
	for i in 10:
		acts.step(0.1, session)
	eq(session.rankings, 0, "rankings in ten pictures with no finisher")


func test_a_new_race_starts_at_rest() -> void:
	var session := _session()
	var acts := _watching(session)
	_finish(session, "s2")
	acts.step(0.1, session)
	eq(acts.kind, Acts.Kind.CELEBRATION, "kind at the finish")
	acts.step(0.1, _session())
	eq(acts.kind, Acts.Kind.REST, "kind in the new race")
	eq(acts.winner, "", "winner in the new race")


func _view(session: RaceSession) -> View:
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(session)
	await settle()
	return view


func _fountain(view: Node) -> Whale:
	return view.find_child("Fountain", true, false) as Whale


# The highest the whale and its drops get over the next `seconds` of pictures.
func _highest(view: View, seconds: float) -> Vector2:
	var fountain := _fountain(view)
	var whale := fountain.get_node("Whale") as Node3D
	var out := Vector2.ZERO
	for i in roundi(seconds / PICTURE_S):
		view.update(PICTURE_S)
		out.x = maxf(out.x, whale.position.y)
		for place in fountain.drop_places:
			out.y = maxf(out.y, place.origin.y)
	return out


func test_a_lap_makes_the_whale_jump_with_a_bigger_spout() -> void:
	var session := _session()
	var view := await _view(session)
	var rest := _highest(view, 1.5)
	check(rest.x < REST_Y + JUMPED_UNITS, "the whale is at %.2f units at rest" % rest.x)
	_lap(session, "s0", 1)
	var act := _highest(view, 1.5)
	check(act.x > REST_Y + JUMPED_UNITS, "the whale only got to %.2f units" % act.x)
	check(act.y > rest.y + 0.3, "drops got to %.2f units, %.2f at rest" % [act.y, rest.y])


func test_the_celebration_jumps_twice_with_a_turn() -> void:
	var session := _session()
	var view := await _view(session)
	var whale := _fountain(view).get_node("Whale") as Node3D
	var faces := whale.basis.z
	_finish(session, "s0")
	var jumps := 0
	var up := false
	var turned := 0.0
	for i in 90:
		view.update(PICTURE_S)
		var high := whale.position.y > REST_Y + JUMPED_UNITS
		jumps += 1 if high and not up else 0
		up = high
		turned = maxf(turned, faces.angle_to(whale.basis.z))
	eq(jumps, 2, "jumps")
	check(turned > 2.5, "turned %.2f rad" % turned)
	check(faces.angle_to(whale.basis.z) < 0.01, "ends %.2f rad off" % faces.angle_to(whale.basis.z))


func _drops_colored(fountain: Whale, color: Color) -> int:
	var out := 0
	for i in fountain.drop_colors.size():
		out += 1 if fountain.drop_colors[i].is_equal_approx(color) else 0
	return out


func test_the_winners_color_is_among_the_drops_only_in_the_celebration() -> void:
	var session := _session()
	var view := await _view(session)
	var fountain := _fountain(view)
	# Seat 2 has the third of the kit's colors.
	var color: Color = PlayerColors.COLORS[2]
	view.update(0.5)
	eq(_drops_colored(fountain, color), 0, "colored drops at rest")
	var rest := fountain.drop_places.size()
	_finish(session, "s2")
	view.update(PICTURE_S)
	view.update(2.0)
	check(_drops_colored(fountain, color) >= 20, "%d drops in the winner's color" % _drops_colored(fountain, color))
	check(fountain.drop_places.size() - _drops_colored(fountain, color) >= rest, "the water left the spout")
	eq(fountain.drop_colors.size(), fountain.drop_places.size(), "a color for each drop")
	view.update(3.0)
	eq(_drops_colored(fountain, color), 0, "colored drops after it")
	eq(fountain.drop_places.size(), rest, "drops after it")


# The winner-colored drops as circles on the screen: x and y the centre, z the radius, all in pixels.
func _colored_circles(view: View, color: Color) -> Array[Vector3]:
	var fountain := _fountain(view)
	var drops := fountain.get_node("Drops") as MultiMeshInstance3D
	var out: Array[Vector3] = []
	for i in fountain.drop_places.size():
		if not fountain.drop_colors[i].is_equal_approx(color):
			continue
		var place := drops.global_transform * fountain.drop_places[i]
		# The drop's shape is 1 across, so half its longest side is the radius.
		var radius := maxf(place.basis.x.length(), maxf(place.basis.y.length(), place.basis.z.length())) / 2.0
		var centre := view.camera.unproject_position(place.origin)
		var rim := view.camera.unproject_position(place.origin + view.camera.global_basis.x * radius)
		out.append(Vector3(centre.x, centre.y, centre.distance_to(rim)))
	return out


# How many pairs of circles touch or cover each other.
func _overlaps(circles: Array[Vector3]) -> int:
	var out := 0
	for i in circles.size():
		for j in i:
			var apart := Vector2(circles[i].x, circles[i].y).distance_to(Vector2(circles[j].x, circles[j].y))
			out += 1 if apart <= circles[i].z + circles[j].z else 0
	return out


func test_the_winners_drops_are_separate_and_fewer_than_the_water() -> void:
	var session := _session()
	var view := await _view(session)
	var fountain := _fountain(view)
	var color: Color = PlayerColors.COLORS[2]
	_finish(session, "s2")
	var touching := 0
	for i in roundi(3.8 / PICTURE_S):
		view.update(PICTURE_S)
		touching = maxi(touching, _overlaps(_colored_circles(view, color)))
	eq(touching, 0, "pairs of winner drops that overlap, in the worst picture")
	var session_two := _session()
	view.show_session(session_two)
	_finish(session_two, "s2")
	view.update(PICTURE_S)
	view.update(1.0)
	var winners := _drops_colored(fountain, color)
	var water := _drops_colored(fountain, Shapes.DROP_MIDDLE)
	check(winners >= 20, "%d drops in the winner's color" % winners)
	check(water > winners, "%d water drops, %d winner drops" % [water, winners])


func test_a_new_race_on_the_view_is_at_rest_at_once() -> void:
	var session := _session()
	var view := await _view(session)
	_finish(session, "s0")
	_highest(view, 0.8)
	var whale := _fountain(view).get_node("Whale") as Node3D
	check(whale.position.y > REST_Y + JUMPED_UNITS, "not in the air: %.2f" % whale.position.y)
	view.show_session(_session())
	check(whale.position.y < REST_Y + JUMPED_UNITS, "still in the air: %.2f" % whale.position.y)


func test_the_lone_phones_whale_acts_too() -> void:
	var world := World.new()
	await mount(world, SIZE)
	var options := Options.new()
	options.track_id = "loop_b"
	var session := RaceSession.new(options, 1)
	world.update(session)
	await settle()
	var whale := world.find_child("Fountain", true, false).get_node("Whale") as Node3D
	_lap(session, "cpu1", 1)
	var high := 0.0
	for i in 30:
		world.update(session, PICTURE_S)
		high = maxf(high, whale.position.y)
	check(high > REST_Y + JUMPED_UNITS, "the whale only got to %.2f units" % high)


# The lowest screen row of road or curb above the pool's middle, by columns of 4 pixels.
func _road_behind(view: View, middle_y: float) -> Dictionary[int, float]:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var out: Dictionary[int, float] = {}
	var places := ceili(track.length() / 0.02)
	for i in places:
		var progress := track.length() * i / places
		for k in 9:
			var on := track.point_beside(progress, lerpf(-CURB_EDGE, CURB_EDGE, k / 8.0))
			var tile := Vector2(on.x, on.y) - MIDDLE
			var px := view.camera.unproject_position(Vector3(tile.x * UNITS, 0.05, tile.y * UNITS))
			var column := int(px.x / 4.0)
			if px.y < middle_y:
				out[column] = maxf(out.get(column, 0.0), px.y)
	return out


# Every vertex of what moves: the whale, its key and the drops.
func _points(fountain: Whale) -> PackedVector3Array:
	var out := PackedVector3Array()
	for path: String in ["Whale/Body", "Whale/Key"]:
		var one := fountain.get_node(path) as MeshInstance3D
		for p: Vector3 in one.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			out.append(one.global_transform * p)
	var drops := fountain.get_node("Drops") as MultiMeshInstance3D
	var shape: PackedVector3Array = drops.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for place in fountain.drop_places:
		var at := drops.global_transform * place
		for p in shape:
			out.append(at * p)
	return out


func _nearest_road(cells: Dictionary[Vector2i, bool]) -> float:
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var out := INF
	for cell in cells:
		var tile := (Vector2(cell) + Vector2.ONE * 0.5) / 10.0
		out = minf(out, track.distance_to_centerline(tile.x, tile.y))
	return out


func test_every_act_stays_below_the_road_behind_with_at_most_120_drops() -> void:
	var session := _session()
	var view := await _view(session)
	var fountain := _fountain(view)
	var behind := _road_behind(view, view.camera.unproject_position(fountain.global_position).y)
	var drops := fountain.get_node("Drops") as MultiMeshInstance3D
	# A lap act, then the celebration: each sampled through its whole length.
	for act: Array in [["lap", 1.5], ["celebration", 4.0]]:
		if act[0] == "lap":
			_lap(session, "s0", 1)
		else:
			_finish(session, "s0")
		var least := INF
		var most := 0
		var cells: Dictionary[Vector2i, bool] = {}
		for i in roundi(float(act[1]) / PICTURE_S):
			view.update(PICTURE_S)
			most = maxi(most, fountain.drop_places.size())
			eq(drops.multimesh.visible_instance_count, fountain.drop_places.size(), "drops shown")
			for p in _points(fountain):
				var px := view.camera.unproject_position(p)
				least = minf(least, px.y - behind.get(int(px.x / 4.0), -INF))
				cells[Vector2i((Vector2(p.x, p.z) / UNITS + MIDDLE) * 10.0)] = true
		var nearest := _nearest_road(cells)
		check(nearest > CURB_EDGE, "%s: over the road, %.2f tiles from its middle" % [act[0], nearest])
		check(least > 0.0, "%s: a point is %.0f px above the road behind" % [act[0], -least])
		check(most <= 120, "%s: %d drops" % [act[0], most])
