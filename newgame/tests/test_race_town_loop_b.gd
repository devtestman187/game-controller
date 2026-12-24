## Where loop_b's town stands (the approved picture W2): houses in a row round the outside facing the race, a hedge
## with two gaps before them, woods and tree groups; nothing on the road, in the ranking's corner, on the whale's place
## or between the behind-the-car camera and a car. loop_a keeps its random town.
extends "res://tests/case.gd"

const Town := preload("res://scripts/race/race_town_loop_b.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const Pieces := preload("res://scripts/race/race_pieces.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const RaceCamera := preload("res://scripts/race/race_camera.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Rules := preload("res://scripts/rally/rally_rules.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Models := preload("res://scripts/models.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Clear := preload("res://tests/test_race_props_clear.gd")

const SIZE := Vector2(1920, 1080)
## A tile is 3.2 units; loop_b's board is 18 by 12 tiles, so this tile is the world's middle.
const UNITS := 3.2
const MIDDLE := Vector2(9.0, 6.0)
## Half a road of 2 tiles and the curb outside it.
const CURB_EDGE := 1.15
## Lower than this is shade lying on the grass, not a thing.
const SHADE_TOP := 0.1
## The plain lawn under the ranking, top right of the 1920x1080 picture.
const RANKING := Rect2(1640, 0, 280, 310)
## W2 has 19 houses: two at the upper right, the others from the lower left over the top to the upper right.
const HOUSES := 19
## A car's middle and roof, in units above the road.
const CAR_HEIGHTS: Array[float] = [0.5, 1.5]
## Recorded on 0c25160f2, before loop_b had its own town: 32 trees, 32 bushes and 35 houses are the 99 things, and the
## sum of their places in tiles.
const LOOP_A_THINGS := 99
const LOOP_A_SUM := Vector2(684.4668, 703.1978)
const LOOP_A_TREES := 32
const LOOP_A_BUSHES := 32


func _track() -> RallyTrack:
	return RallyTrack.by_id("loop_b")


func _built(track: RallyTrack) -> Node3D:
	var parent := Node3D.new()
	Scenery.new(Kit.new(), track).build(parent)
	return parent


# The world points of each planned thing, drawn with the mesh of its node under `root`, without its shade: one list per
# instance. The places come from the town's own list, because the headless renderer keeps no instance transforms.
func _things(root: Node) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	var all := Town.places(_track())
	for node_name: String in all:
		var node := root.find_children(node_name, "MultiMeshInstance3D", true, false)
		if node.size() != 1:
			check(false, "%d nodes named %s" % [node.size(), node_name])
			continue
		var many := (node[0] as MultiMeshInstance3D).multimesh
		var here: Array = all[node_name]
		eq(many.instance_count, here.size(), "%s drawn" % node_name)
		var points: PackedVector3Array = many.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for whole: Transform3D in here:
			var own := PackedVector3Array()
			for p in points:
				if p.y > SHADE_TOP:
					own.append(whole * p)
			out.append(own)
	return out


# The hedge's points, without its shade.
func _hedge() -> PackedVector3Array:
	var m := Models.Mesher.new()
	# A flat piece first, left out below, so that the mesh is never empty.
	m.disc(Vector3.ZERO, Vector2.ONE, Color.WHITE)
	Town.hedge(m, _track())
	var out := PackedVector3Array()
	var points: PackedVector3Array = m.mesh(Kit.new().material).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	for p in points:
		if p.y > SHADE_TOP:
			out.append(p)
	return out


# Every thing of the town and the hedge as one list each.
func _all_things() -> Array[PackedVector3Array]:
	var town := _built(_track())
	var out := _things(town)
	var hedge := _hedge()
	# A box of the hedge is 36 points.
	for i in range(0, hedge.size(), 36):
		out.append(hedge.slice(i, i + 36))
	town.free()
	return out


# Each house: its world transform and the colors its mesh is drawn with, which differ only in the roof.
func _houses() -> Array[Array]:
	var out: Array[Array] = []
	var town := _built(_track())
	var all := Town.places(_track())
	for node_name: String in all:
		if node_name.begins_with("Houses"):
			var node := town.find_child(node_name, false, false) as MultiMeshInstance3D
			var colors: PackedColorArray = node.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
			for at: Transform3D in all[node_name]:
				out.append([at, colors])
	town.free()
	return out


func _tile(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z) / UNITS + MIDDLE


func test_nothing_of_the_town_is_over_the_road_or_curb() -> void:
	var things := _all_things()
	check(things.size() >= 150, "only %d things and hedge pieces stand" % things.size())
	var nearest := INF
	for thing in things:
		for p in thing:
			var tile := _tile(p)
			nearest = minf(nearest, _track().distance_to_centerline(tile.x, tile.y))
	check(nearest >= CURB_EDGE, "nearest point %.2f tiles from the road's middle, want %.2f" % [nearest, CURB_EDGE])


func test_the_houses_stand_evenly_and_face_the_race() -> void:
	var houses := _houses()
	eq(houses.size(), HOUSES, "houses")
	for one in houses:
		var at: Transform3D = one[0]
		var tile := _tile(at.origin)
		var on := _track().point_at(_track().nearest_progress(tile.x, tile.y))
		var to_road := Vector2(on.x, on.y) - tile
		var front := Vector2(at.basis.z.x, at.basis.z.z)
		check(front.dot(to_road) > 0.0, "house at %s turns its back to the race" % tile)
		var next := INF
		for other in houses:
			var there: Transform3D = other[0]
			if there.origin != at.origin:
				next = minf(next, _tile(there.origin).distance_to(tile))
		# Their row is stepped 1.3 tiles along the outside; a chord round a bend is a little shorter.
		check(next >= 1.15 and next <= 1.4, "house at %s: next one %.2f tiles away" % [tile, next])


func test_no_two_neighbor_houses_share_a_color() -> void:
	var houses := _houses()
	eq(houses.size(), HOUSES, "houses")
	for i in houses.size():
		for k in range(i + 1, houses.size()):
			var a: Transform3D = houses[i][0]
			var b: Transform3D = houses[k][0]
			if _tile(a.origin).distance_to(_tile(b.origin)) < 1.6:
				check(houses[i][1] != houses[k][1], "neighbors at %s and %s have one roof color" % [_tile(a.origin),
					_tile(b.origin)])


func test_the_hedge_has_its_gap_at_the_bottom_only() -> void:
	var view := await _view("loop_b")
	var seen := PackedVector2Array()
	for p in _hedge():
		seen.append(view.camera.unproject_position(p))
	# Places read off W2.png: on the hedge at the left, top, right and bottom, and at the upper right, where the picture
	# had a gap until the owner's walls closed it; then in the bottom gap.
	for spot: Vector2 in [Vector2(85, 790), Vector2(720, 106), Vector2(1840, 760), Vector2(1300, 1030),
			Vector2(1580, 310)]:
		var near := _nearest(seen, spot)
		check(near <= 40.0, "hedge is %.0f px from %s, want at most 40" % [near, spot])
	var gap := _nearest(seen, Vector2(760, 1000))
	check(gap >= 80.0, "hedge is %.0f px from the bottom gap's middle, want a gap" % gap)


func _nearest(points: PackedVector2Array, spot: Vector2) -> float:
	var near := INF
	for p in points:
		near = minf(near, p.distance_to(spot))
	return near


func _session(track_id: String) -> RaceSession:
	var players: Array[RacePlayer] = [RacePlayer.new("s0", 0)]
	var options := Options.new()
	options.track_id = track_id
	return RaceSession.new(options, 1, players)


# The TV's view of that track: everything that stands in its picture.
func _view(track_id: String) -> View:
	var view := View.new()
	await mount(view, Vector2i(SIZE))
	view.show_session(_session(track_id))
	await settle()
	return view


func test_the_far_trees_stand_only_around_loop_a() -> void:
	var view := await _view("loop_b")
	eq(view.find_children("FarTrees", "", true, false).size(), 0, "far tree sets around loop_b")
	view.show_session(_session("loop_a"))
	await settle()
	eq(view.find_children("FarTrees", "", true, false).size(), 1, "far tree sets around loop_a")


# The box round the whale's body as the picture shows it.
func _whale_box(view: View) -> Rect2:
	var body := view.find_child("Body", true, false) as MeshInstance3D
	var points: PackedVector3Array = body.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var box := Rect2(view.camera.unproject_position(body.global_transform * points[0]), Vector2.ZERO)
	for p in points:
		box = box.expand(view.camera.unproject_position(body.global_transform * p))
	return box


func test_the_ranking_corner_and_the_whale_are_clear() -> void:
	var view := await _view("loop_b")
	var things := _things(view)
	var hedge := _hedge()
	things.append(hedge)
	# 19 houses, 9 bushes at the bottom and 3 round the pool, and the hedge; of trees 10 near, 13 middle and 11 far in
	# the woods, 5 at the edges, 5 at the notch's foot, and 5 larger and 9 smaller in the groups: the rabbit's sign stands
	# in the sixth larger one's place.
	check(things.size() == 90 and not hedge.is_empty(), "%d things stand" % things.size())
	var whale := _whale_box(view)
	# The whale is some 160 px wide on the TV; a box much smaller than that would guard nothing.
	check(whale.size.x > 120.0 and whale.size.y > 80.0, "the whale's box is only %s" % whale.size)
	var ranked := 0
	var whaled := 0
	for thing in things:
		for p in thing:
			# The view's camera: working out the framing anew for every point is far too slow.
			var at := view.camera.unproject_position(p)
			ranked += 1 if RANKING.has_point(at) else 0
			# The oval in the box: the whale is round, so the box's corners show the pool behind it.
			whaled += 1 if ((at - whale.get_center()) / (whale.size * 0.5)).length() < 1.0 else 0
	eq(ranked, 0, "points in the ranking's corner")
	eq(whaled, 0, "points over the whale")


func _box(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for p in points:
		box = box.expand(p)
	return box


# One box round each thing, turned with it: how the world maps into the box's own axes, and the box in them. A box
# along the world's axes would reach far past a turned house. A hedge piece is small and keeps the world's axes.
func _boxes() -> Array[Array]:
	var out: Array[Array] = []
	var town := _built(_track())
	var all := Town.places(_track())
	for node_name: String in all:
		var node := town.find_child(node_name, false, false) as MultiMeshInstance3D
		var points: PackedVector3Array = node.multimesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var own := PackedVector3Array()
		for p in points:
			if p.y > SHADE_TOP:
				own.append(p)
		for at: Transform3D in all[node_name]:
			out.append([at.affine_inverse(), _box(own)])
	var hedge := _hedge()
	for i in range(0, hedge.size(), 36):
		out.append([Transform3D.IDENTITY, _box(hedge.slice(i, i + 36))])
	town.free()
	return out


func test_nothing_stands_between_the_camera_and_a_car() -> void:
	var boxes := _boxes()
	check(boxes.size() >= 150, "only %d things and hedge pieces stand" % boxes.size())
	# The rabbit's sign too, in both its places: the big screen's and the one of the race for one.
	for alone: bool in [false, true]:
		var post := _sign(0, alone)
		var drawn := PackedVector3Array()
		for p: Vector3 in post.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			drawn.append(p)
		boxes.append([post.transform.affine_inverse(), _box(drawn)])
		post.free()
	var track := _track()
	var parent := Node3D.new()
	var rig := RaceCamera.new(parent)
	var cruise := Rules.CRUISE_TILES_PER_S
	var hidden: Array[String] = []
	for step in ceili(track.length() / 0.5):
		var progress := step * 0.5
		# A time that goes back starts the camera anew, as at a race's start.
		rig.follow(track, progress, cruise, -float(step))
		var eye := rig.camera.position
		for lateral: float in [-1.0, 0.0, 1.0]:
			var p := track.point_beside(progress, lateral)
			for height in CAR_HEIGHTS:
				var car := Vector3((p.x - MIDDLE.x) * UNITS, height, (p.y - MIDDLE.y) * UNITS)
				for one in boxes:
					var into: Transform3D = one[0]
					var box: AABB = one[1]
					if box.intersects_segment(into * eye, into * car) != null:
						var stands := into.affine_inverse().origin
						hidden.append("progress %.1f, %.0f: behind the thing at %s" % [progress, lateral, stands])
	parent.free()
	check(hidden.is_empty(), "%d sight lines are blocked, first %s" % [hidden.size(), hidden.slice(0, 2)])


func test_the_rabbit_sign_is_whole_on_the_screen_at_both_crossings() -> void:
	var view := await _view("loop_b")
	var sim := _session("loop_b").sim
	var parent := Node3D.new()
	var pieces := Pieces.new(Kit.new(), _track(), parent)
	sim.world.rabbit.come_back(-INF)
	for k in 2:
		pieces.place(sim, "", sim.world.rabbit.start_of(k) - 0.5 * Rules.RABBIT_WARN_S)
		var points: PackedVector3Array = pieces.sign_post.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		check(pieces.sign_post.visible, "no sign before crossing %d" % k)
		var left := INF
		for p in points:
			left = minf(left, view.camera.unproject_position(pieces.sign_post.transform * p).x)
		check(left >= 0.0, "crossing %d: the sign reaches %.0f px past the left edge" % [k, -left])
	parent.free()


# The outline on the screen of what stands of a mesh drawn at `at`, without its shade.
func _outline(view: View, points: PackedVector3Array, at: Transform3D) -> PackedVector2Array:
	var seen := PackedVector2Array()
	for p in points:
		if p.y > SHADE_TOP:
			seen.append(view.camera.unproject_position(at * p))
	return Geometry2D.convex_hull(seen)


# The names of the town's things whose outline on the screen overlaps this one.
func _behind(view: View, outline: PackedVector2Array) -> Array[String]:
	var out: Array[String] = []
	var all := Town.places(_track())
	for node_name: String in all:
		var many := (view.find_child(node_name, true, false) as MultiMeshInstance3D).multimesh
		var points: PackedVector3Array = many.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for at: Transform3D in all[node_name]:
			if not Geometry2D.intersect_polygons(outline, _outline(view, points, at)).is_empty():
				out.append("%s at %s" % [node_name, _tile(at.origin).snappedf(0.01)])
	return out


# A child of 6 has to see it: as large as on a track without a hedge, with only lawn round it on the TV.
func test_the_rabbit_sign_is_full_size_and_nothing_of_the_town_is_in_its_outline() -> void:
	var view := await _view("loop_b")
	var sim := _session("loop_b").sim
	var parent := Node3D.new()
	var pieces := Pieces.new(Kit.new(), _track(), parent)
	sim.world.rabbit.come_back(-INF)
	for k in 2:
		pieces.place(sim, "", sim.world.rabbit.start_of(k) - 0.5 * Rules.RABBIT_WARN_S)
		var size := pieces.sign_post.transform.basis.get_scale()
		check(size.is_equal_approx(Vector3.ONE), "crossing %d: the sign is drawn at %s of its size" % [k, size])
		var points: PackedVector3Array = pieces.sign_post.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var hidden := _behind(view, _outline(view, points, pieces.sign_post.transform))
		check(hidden.is_empty(), "crossing %d: the sign's outline overlaps %s" % [k, hidden])
		var tile := _tile(pieces.sign_post.transform.origin)
		var before := _track().rabbit_progress - _track().nearest_progress(tile.x, tile.y)
		# A car has to pass it first; farther than this it no longer belongs to the crossing.
		check(before >= 0.6 and before <= 3.5, "crossing %d: the sign stands %.2f tiles before it" % [k, before])
	parent.free()


# The sign as it stands for crossing k of loop_b.
func _sign(k: int, alone := false) -> MeshInstance3D:
	var sim := _session("loop_b").sim
	var parent := Node3D.new()
	var pieces := Pieces.new(Kit.new(), _track(), parent, alone)
	sim.world.rabbit.come_back(-INF)
	pieces.place(sim, "", sim.world.rabbit.start_of(k) - 0.5 * Rules.RABBIT_WARN_S)
	check(pieces.sign_post.visible, "no sign before crossing %d" % k)
	var post := pieces.sign_post
	parent.remove_child(post)
	parent.free()
	return post


func test_no_car_place_touches_the_rabbit_sign() -> void:
	var clear := Clear.new()
	var cars: Array[Vector4] = clear._cars()
	check(cars.size() >= 800, "only %d car places" % cars.size())
	for k in 2:
		var post := _sign(k)
		var into := clear._into(cars, clear._round("RabbitSign", post.mesh, post.transform))
		check(into <= 0.0, "crossing %d: the sign reaches %.2f tiles into a car's place" % [k, into])
		post.free()


# The sign's world points by part: the red triangle's and the dark "!" above the post's top (2 units).
func _sign_part(post: MeshInstance3D, mark: bool) -> PackedVector3Array:
	var arrays := post.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var out := PackedVector3Array()
	for i in points.size():
		var c := colors[i]
		var red := c.r > 0.6 and c.g < 0.3 and c.b < 0.3
		var dark := c.get_luminance() < 0.3 and points[i].y > 2.05
		if (dark if mark else red):
			out.append(post.transform * points[i])
	return out


func _seen(view: View, points: PackedVector3Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(view.camera.unproject_position(p))
	return out


func _flat_box(points: PackedVector2Array) -> Rect2:
	var box := Rect2(points[0], Vector2.ZERO)
	for p in points:
		box = box.expand(p)
	return box


# A child of 6 reads it from the sofa: the triangle 48 px high and 24 px inside the picture, the "!" 24 px high, on the
# big screen at 16:9, 16:10 and 4:3.
func test_the_rabbit_sign_is_large_and_inside_the_picture() -> void:
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(1920, 1200), Vector2i(1920, 1440)]:
		var view := View.new()
		await mount(view, size)
		view.show_session(_session("loop_b"))
		await settle()
		var post := _sign(0)
		var triangle := _flat_box(_seen(view, _sign_part(post, false)))
		var mark := _flat_box(_seen(view, _sign_part(post, true)))
		check(triangle.size.y >= 48.0, "%s: the triangle is %.0f px high" % [size, triangle.size.y])
		check(mark.size.y >= 24.0, "%s: the \"!\" is %.0f px high" % [size, mark.size.y])
		check(Rect2(Vector2.ZERO, Vector2(size)).grow(-24.0).encloses(triangle),
			"%s: the triangle %s is not 24 px inside" % [size, triangle])
		post.free()


# Upright: from the dot's foot to the stroke's top is within 20 degrees of the picture's vertical.
func test_the_rabbit_signs_mark_stands_upright_on_the_big_screen() -> void:
	var view := await _view("loop_b")
	var post := _sign(0)
	var points := _sign_part(post, true)
	var low := INF
	var high := -INF
	for p in points:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	var ends: Array[Vector2] = []
	for height: float in [low, high]:
		var sum := Vector3.ZERO
		var count := 0
		for p in points:
			if absf(p.y - height) < 0.08:
				sum += p
				count += 1
		ends.append(view.camera.unproject_position(sum / count))
	var lean := rad_to_deg(absf(Vector2.UP.angle_to(ends[1] - ends[0])))
	check(lean <= 20.0, "the \"!\" leans %.0f degrees" % lean)
	post.free()


# Its triangle lies over no road or curb in the big screen's picture, nor over the ranking's corner.
func test_the_rabbit_sign_covers_no_road_in_the_picture() -> void:
	var view := await _view("loop_b")
	var post := _sign(0)
	var outline := Geometry2D.convex_hull(_seen(view, _sign_part(post, false)))
	var track := _track()
	var over := 0
	for step in ceili(track.length() / 0.1):
		for i in 24:
			var at := track.point_beside(step * 0.1, -CURB_EDGE + i * 0.1)
			var ground := Vector3((at.x - MIDDLE.x) * UNITS, 0.0, (at.y - MIDDLE.y) * UNITS)
			over += 1 if Geometry2D.is_point_in_polygon(view.camera.unproject_position(ground), outline) else 0
	eq(over, 0, "road places under the sign")
	check(not _flat_box(outline).intersects(RANKING), "the sign is in the ranking's corner")
	post.free()


func test_the_town_is_the_same_every_time() -> void:
	var first := _all_things()
	var second := _all_things()
	check(first.size() >= 150, "only %d things and hedge pieces stand" % first.size())
	check(first == second, "two builds differ")


func test_loop_a_keeps_its_town() -> void:
	var scenery := Scenery.new(Kit.new(), RallyTrack.by_id("loop_a"))
	var town := Node3D.new()
	scenery.build(town)
	var sum := Vector2.ZERO
	for spot in scenery.spots:
		sum += spot
	eq(scenery.spots.size(), LOOP_A_THINGS, "things in loop_a's town")
	check(sum.distance_to(LOOP_A_SUM) < 0.01, "places sum to %s, want %s" % [sum, LOOP_A_SUM])
	eq((town.find_child("Trees", false, false) as MultiMeshInstance3D).multimesh.instance_count, LOOP_A_TREES, "trees")
	eq((town.find_child("Bushes", false, false) as MultiMeshInstance3D).multimesh.instance_count, LOOP_A_BUSHES,
		"bushes")
	town.free()
