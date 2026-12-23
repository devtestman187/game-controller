## The wind-up whale at rest (the approved picture W2): a pool in loop_b's wide right half, below the road behind it
## and off every road and curb, moving only by the picture's step.
extends "res://tests/case.gd"

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const World := preload("res://scripts/race/race_world.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")

const SIZE := Vector2i(1920, 1080)
## A tile is 3.2 units; loop_b's board is 18 by 12 tiles, so this tile is the world's middle.
const UNITS := 3.2
const MIDDLE := Vector2(9.0, 6.0)
## Half a road of 2 tiles and the curb of 0.15 tiles outside it.
const CURB_EDGE := 1.15
## A full turn of the key and two bobs take 6 s: looked at every quarter second.
const CYCLE_PICTURES := 24
const CYCLE_STEP_S := 0.25
## The budget of 60 draws less the 22 flat ones that the ranking of four takes on the real page.
const MOST_3D_DRAWS := 38
## The middle of the whale's pool in W2, and how far from it the game's may stand, in pixels.
const POOL_PX := Vector2(1318, 662)
const POOL_PX_OFF := 50.0


func _session(track_id: String) -> RaceSession:
	var options := Options.new()
	options.track_id = track_id
	var players: Array[RacePlayer] = []
	for i in RaceSession.MAX_PLAYERS:
		players.append(RacePlayer.new("s%d" % i, i))
	return RaceSession.new(options, 1, players)


# The lone phone's race: the player "you" and computer cars.
func _lone(track_id: String) -> RaceSession:
	var options := Options.new()
	options.track_id = track_id
	return RaceSession.new(options, 1)


func _view(track_id: String) -> View:
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(_session(track_id))
	await settle()
	return view


func _fountain(view: Node) -> Whale:
	return view.find_child("Fountain", true, false) as Whale


func test_the_whale_stands_on_loop_b_and_not_on_loop_a() -> void:
	var view := await _view("loop_b")
	eq(view.find_children("Fountain", "", true, false).size(), 1, "fountains on loop_b")
	view.show_session(_session("loop_a"))
	await settle()
	eq(view.find_children("Fountain", "", true, false).size(), 0, "fountains on loop_a")
	view.show_session(_session("loop_b"))
	await settle()
	eq(view.find_children("Fountain", "", true, false).size(), 1, "fountains on loop_b again")


func test_the_pool_has_its_whale_key_water_drops_and_rings() -> void:
	var view := await _view("loop_b")
	var fountain := _fountain(view)
	for path: String in ["Pool", "PoolBushes","Whale/Body", "Whale/Key", "Drops", "Rings"]:
		check(fountain != null and fountain.get_node_or_null(path) != null, "no %s" % path)
	if fountain == null:
		return
	check(fountain.drop_places.size() > 0 and fountain.drop_places.size() <= 120,
		"%d drops, want 1 to 120" % fountain.drop_places.size())
	check(fountain.ring_places.size() > 0, "no rings")
	var at := view.camera.unproject_position(fountain.global_position)
	check(at.distance_to(POOL_PX) <= POOL_PX_OFF, "pool at %s, W2 has it at %s" % [at, POOL_PX])


func _mesh_points(mesh: Mesh, place: Transform3D, out: PackedVector3Array) -> void:
	for p: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		out.append(place * p)


# Every vertex of the fountain as it stands now, in the world.
func _points(fountain: Whale) -> PackedVector3Array:
	var out := PackedVector3Array()
	for node in fountain.find_children("*", "MeshInstance3D", true, false):
		var one := node as MeshInstance3D
		_mesh_points(one.mesh, one.global_transform, out)
	var many := {"Drops": fountain.drop_places, "Rings": fountain.ring_places, "PoolBushes": fountain.bush_places}
	for node_name: String in many:
		var node := fountain.get_node_or_null(node_name) as MultiMeshInstance3D
		if node == null:
			continue
		var places: Array = many[node_name]
		for place: Transform3D in places:
			_mesh_points(node.multimesh.mesh, node.global_transform * place, out)
	return out


# The lowest screen row of road or curb above the pool's middle, by columns of 4 pixels: what stands in a column must
# stay under it on the screen.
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


func test_nothing_of_the_fountain_rises_into_the_road_behind_it() -> void:
	var view := await _view("loop_b")
	var fountain := _fountain(view)
	if fountain == null:
		check(false, "no fountain")
		return
	var behind := _road_behind(view, view.camera.unproject_position(fountain.global_position).y)
	var least := INF
	var seen := 0
	for i in CYCLE_PICTURES:
		for p in _points(fountain):
			var px := view.camera.unproject_position(p)
			seen += 1
			least = minf(least, px.y - behind.get(int(px.x / 4.0), -INF))
		view.update(CYCLE_STEP_S)
	check(seen > 1000, "only %d points seen" % seen)
	check(least > 0.0, "a point is %.0f px above the road behind" % -least)


func test_nothing_of_the_fountain_is_over_road_or_curb_on_the_ground() -> void:
	var view := await _view("loop_b")
	var fountain := _fountain(view)
	if fountain == null:
		check(false, "no fountain")
		return
	var track: RallyTrack = RallyTrack.by_id("loop_b")
	var cells: Dictionary[Vector2i, bool] = {}
	for i in CYCLE_PICTURES:
		for p in _points(fountain):
			cells[Vector2i((Vector2(p.x, p.z) / UNITS + MIDDLE) * 20.0)] = true
		view.update(CYCLE_STEP_S)
	var nearest := INF
	for cell in cells:
		var tile := (Vector2(cell) + Vector2.ONE * 0.5) / 20.0
		nearest = minf(nearest, track.distance_to_centerline(tile.x, tile.y))
	check(cells.size() > 100 and nearest > CURB_EDGE, "nearest is %.2f tiles from the road's middle" % nearest)


func _draws(root: Node) -> int:
	var out := 0
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		if not (node as Node3D).is_visible_in_tree():
			continue
		if node is MeshInstance3D:
			out += (node as MeshInstance3D).mesh.get_surface_count()
		elif node is MultiMeshInstance3D:
			out += (node as MultiMeshInstance3D).multimesh.mesh.get_surface_count()
	return out


func test_the_tv_stays_within_its_draws() -> void:
	var view := await _view("loop_b")
	var fountain := _fountain(view)
	var own := _draws(fountain) if fountain != null else 0
	check(own >= 1 and own <= 6, "the fountain takes %d draws, want 1 to 6" % own)
	check(_draws(view) <= MOST_3D_DRAWS, "%d 3D draws, at most %d" % [_draws(view), MOST_3D_DRAWS])


func _meshes(fountain: Whale) -> Array[int]:
	var out: Array[int] = []
	for node in fountain.find_children("*", "GeometryInstance3D", true, false):
		if node is MeshInstance3D:
			out.append((node as MeshInstance3D).mesh.get_instance_id())
		else:
			out.append((node as MultiMeshInstance3D).multimesh.mesh.get_instance_id())
	return out


func test_no_mesh_is_built_in_a_running_picture() -> void:
	var view := await _view("loop_b")
	var fountain := _fountain(view)
	if fountain == null:
		check(false, "no fountain")
		return
	var before := _meshes(fountain)
	for i in 100:
		view.update(0.07)
	check(before.size() >= 5, "%d meshes" % before.size())
	eq(_meshes(fountain), before, "meshes after 100 pictures")


func test_the_whale_bobs_and_its_key_turns_slowly_by_the_pictures_step() -> void:
	var view := await _view("loop_b")
	var fountain := _fountain(view)
	if fountain == null or fountain.get_node_or_null("Whale/Key") == null:
		check(false, "no whale with a key")
		return
	var whale := fountain.get_node("Whale") as Node3D
	var key := fountain.get_node("Whale/Key") as Node3D
	var start := whale.position
	var turned := key.basis
	var drops := fountain.drop_places.duplicate()
	view.update(0.0)
	eq(whale.position, start, "moved by a step of nothing")
	var low := start.y
	var high := start.y
	for i in 12:
		view.update(CYCLE_STEP_S)
		low = minf(low, whale.position.y)
		high = maxf(high, whale.position.y)
	check(high - low > 0.05 and high - low < 0.4, "bob of %.2f units" % (high - low))
	check(drops != fountain.drop_places, "the drops stand still")
	var before := key.basis
	view.update(0.5)
	var angle := before.get_rotation_quaternion().angle_to(key.basis.get_rotation_quaternion())
	check(angle > 0.1 and angle < 0.8, "key turned %.2f rad in half a second" % angle)
	check(not turned.is_equal_approx(key.basis), "the key is where it began")


# The points that both a cream and a blue triangle have: the belly's edge. It runs round the body without steps.
func test_the_bellys_edge_is_clean() -> void:
	var view := await _view("loop_b")
	var fountain := _fountain(view)
	var body: MeshInstance3D = null
	if fountain != null:
		body = fountain.get_node_or_null("Whale/Body") as MeshInstance3D
	if body == null:
		check(false, "no body")
		return
	var arrays := body.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var cream: Dictionary[Vector3i, bool] = {}
	for i in points.size():
		if colors[i].is_equal_approx(Color("#fff1d6")):
			cream[Vector3i((points[i] * 200.0).round())] = true
	var edge: Array[Vector2] = []
	for i in points.size():
		if colors[i].is_equal_approx(Color("#567693")) and cream.has(Vector3i((points[i] * 200.0).round())):
			edge.append(Vector2(atan2(points[i].x, points[i].z), points[i].y))
	edge.sort()
	var step := 0.0
	for i in range(1, edge.size()):
		# Neighbors round the body: the height changes no faster than a slope of 3 units a radian.
		step = maxf(step, absf(edge[i].y - edge[i - 1].y) - 3.0 * (edge[i].x - edge[i - 1].x))
	check(edge.size() > 60 and step < 0.1, "%d points on the edge, a step of %.2f units" % [edge.size(), step])


func test_the_lone_phones_race_has_the_whale_on_loop_b_only() -> void:
	var world := World.new()
	await mount(world, SIZE)
	eq(world.find_children("Fountain", "", true, false).size(), 1, "fountains before a session: the game's track")
	var session := _lone("loop_b")
	world.update(session)
	await settle()
	eq(world.find_children("Fountain", "", true, false).size(), 1, "fountains on loop_b")
	eq(world.find_children("Standing", "", true, false).size(), 1, "standing meshes on loop_b")
	var whale := world.find_child("Fountain", true, false)
	if whale != null:
		var toy := whale.get_node("Whale") as Node3D
		var start := toy.position
		world.update(session, 0.75)
		check(toy.position != start, "the whale did not move with the step")
	world.update(_lone("loop_a"))
	await settle()
	eq(world.find_children("Fountain", "", true, false).size(), 0, "fountains on loop_a")
