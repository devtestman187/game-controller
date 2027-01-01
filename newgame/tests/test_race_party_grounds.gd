## What lies under each car on the big screen, a player's disc or a computer car's shadow: all of them in at most two
## draws, each still under its car, each disc pale in the middle with a thick rim in its seat's full color.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Map := preload("res://scripts/race/race_map.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

const SIZE := Vector2i(1920, 1080)
## The seat colors 0 to 3: blue, orange, purple, teal.
const SEAT_COLORS: Array[Color] = [Color("#3494f3"), Color("#f58703"), Color("#8124bd"), Color("#1acfbe")]
## The owner's pick (variant B): the middle is this much of the seat's color over white.
const PALE_SHARE := 0.25
## The rim takes at least this share of the disc's radius, and this many pixels of a 1080p picture.
const RIM_SHARE_LEAST := 0.2
const RIM_PX_LEAST := 8.0
## A car on the big screen is drawn this much over its units (1.15, a tenth less), and so is its disc.
const CAR_SCALE := 1.035
## Every ground is flat: the lowest thing a car carries, a wheel, is many times this high.
const FLAT := 0.1


## One flat thing drawn under a car: where its top lies and every color it shows.
class Ground:
	var at: Vector3
	var colors: Array[Color] = []


func _view(colors: Array[int], spot := -1.0) -> View:
	var players: Array[RacePlayer] = []
	for color in colors:
		players.append(RacePlayer.new("s%d" % color, color))
	var session := RaceSession.new(Options.new(), 1, players)
	if spot >= 0.0:
		for id: String in session.sim.cars:
			var p := session.sim.track.point_beside(spot, 0.0)
			(session.sim.cars[id] as RallyCar).x = p.x
			(session.sim.cars[id] as RallyCar).y = p.y
		session.run_for(0.999 / 60.0)
	var view := View.new()
	await mount(view, SIZE)
	view.show_session(session)
	return view


# The nodes that draw flat things among the race's cars.
func _flat_draws(view: View) -> Array[Node]:
	var out: Array[Node] = []
	for node: Node in view._field.find_children("*", "GeometryInstance3D", true, false):
		var many := node as MultiMeshInstance3D
		if many != null and many.multimesh.instance_count == 0:
			continue
		var mesh: Mesh = many.multimesh.mesh if many != null else (node as MeshInstance3D).mesh
		if mesh.get_aabb().size.y < FLAT:
			out.append(node)
	return out


func _grounds(view: View) -> Array[Ground]:
	var out: Array[Ground] = []
	for node in _flat_draws(view):
		if node is MultiMeshInstance3D:
			var many := (node as MultiMeshInstance3D).multimesh
			# The headless renderer keeps the buffer, not the instances: each is three rows of four numbers for its
			# place, then, on a disc, four for its tint and four for its seat's color.
			var numbers := many.buffer
			var stride := 20 if many.use_custom_data else 12
			for i in many.instance_count:
				var n := numbers.slice(i * stride, (i + 1) * stride)
				var turn := Basis(Vector3(n[0], n[4], n[8]), Vector3(n[1], n[5], n[9]), Vector3(n[2], n[6], n[10]))
				var seat: Variant = Color(n[16], n[17], n[18]) if many.use_custom_data else null
				var place := Transform3D(turn, Vector3(n[3], n[7], n[11]))
				out.append(_ground((node as Node3D).global_transform * place, many.mesh, seat))
		else:
			out.append(_ground((node as Node3D).global_transform, (node as MeshInstance3D).mesh, null))
	return out


# Each corner's color as the disc's shader shows it: marked 1 in its UV, the instance's own color; marked 2, that color
# paled with white by the material's share.
func _shown(mesh: Mesh, seat: Variant) -> PackedColorArray:
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	if seat == null:
		return colors
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var share: Variant = (mesh.surface_get_material(0) as ShaderMaterial).get_shader_parameter("pale_share")
	var ink: Color = seat
	for i in colors.size():
		if marks[i].x > 1.5:
			colors[i] = Color.WHITE.lerp(ink, 1.0 if share == null else float(share))
		elif marks[i].x > 0.5:
			colors[i] = ink
	return colors


func _ground(place: Transform3D, mesh: Mesh, seat: Variant) -> Ground:
	var out := Ground.new()
	out.at = place * Vector3(0, mesh.get_aabb().end.y, 0)
	for color in _shown(mesh, seat):
		if not out.colors.has(color):
			out.colors.append(color)
	return out


func _under(grounds: Array[Ground], car: Node3D) -> Array[Ground]:
	return grounds.filter(func(g: Ground) -> bool:
		return Vector2(g.at.x - car.position.x, g.at.z - car.position.z).length() < 0.001)


func _shows(ground: Ground, want: Color) -> bool:
	return ground.colors.any(func(c: Color) -> bool:
		return absf(c.r - want.r) + absf(c.g - want.g) + absf(c.b - want.b) < 0.02)


func test_all_the_grounds_take_at_most_two_draws() -> void:
	for colors: Array in [[0, 1, 2, 3], [2], [0, 3]]:
		var typed: Array[int] = []
		typed.assign(colors)
		var view := await _view(typed)
		var draws := _flat_draws(view).size()
		check(draws <= 2, "%d players: %d draws for the grounds, want at most 2" % [typed.size(), draws])
		eq(_grounds(view).size(), view.cars.size(), "grounds with %d players" % typed.size())
		unmount()


func test_each_ground_stays_under_its_car_when_the_spread_moves_it() -> void:
	for colors: Array in [[0, 1, 2, 3], [2]]:
		var typed: Array[int] = []
		typed.assign(colors)
		# All four on one spot, so that the spread has to draw them apart.
		var view := await _view(typed, 14.0)
		for picture in 2:
			var grounds := _grounds(view)
			var moved := 0
			for id: String in view.cars:
				var car := view.cars[id]
				eq(_under(grounds, car).size(), 1, "picture %d: grounds under %s" % [picture, id])
				moved += 1 if car.position.distance_to(view.cars.values()[0].position) > 0.5 else 0
			check(moved >= 2, "picture %d: cars drawn apart from the first: %d" % [picture, moved])
			view.update()
		unmount()


func test_each_players_disc_has_its_seats_color_and_a_pale_middle() -> void:
	var view := await _view([2], 14.0)
	var grounds := _grounds(view)
	for id: String in view.cars:
		var mine := _under(grounds, view.cars[id])
		if mine.size() != 1:
			check(false, "no one ground under " + id)
			continue
		for i in 4:
			eq(_shows(mine[0], SEAT_COLORS[i]), id == "s2" and i == 2, "seat color %d under %s" % [i, id])
			eq(_shows(mine[0], Color.WHITE.lerp(SEAT_COLORS[i], PALE_SHARE)), id == "s2" and i == 2,
				"pale color %d under %s" % [i, id])
		check(not _shows(mine[0], Color.WHITE), "white on the ground under " + id)
	unmount()
	view = await _view([0, 1, 2, 3], 14.0)
	grounds = _grounds(view)
	for i in 4:
		var mine := _under(grounds, view.cars["s%d" % i])
		if mine.size() != 1:
			check(false, "no one ground under s%d" % i)
			continue
		check(_shows(mine[0], SEAT_COLORS[i]), "s%d's disc: %s" % [i, mine[0].colors])
		for other in 4:
			if other != i:
				check(not _shows(mine[0], SEAT_COLORS[other]), "s%d's disc has seat %d's color" % [i, other])


# The disc's mesh of the view's one disc draw.
func _disc(view: View) -> Mesh:
	return (view._field.find_child("Discs", true, false) as MultiMeshInstance3D).multimesh.mesh


func test_the_rim_is_the_full_color_and_the_middle_pale_in_every_color_set() -> void:
	for set_number: int in [PlayerColors.EVERYONE, PlayerColors.RED_GREEN, PlayerColors.BLUE_YELLOW]:
		PlayerColors.use(set_number)
		var view := await _view([0, 1, 2, 3])
		var mesh := _disc(view)
		var points: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var outer := Vector2(mesh.get_aabb().end.x, mesh.get_aabb().end.z)
		for color in 8:
			var ink := PlayerColors.of(color)
			var shown := _shown(mesh, ink)
			for i in points.size():
				# How far out of the disc's middle, as a share of its half widths.
				var out := Vector2(points[i].x / outer.x, points[i].z / outer.y).length()
				var want := ink if out > 0.99 else Color.WHITE.lerp(ink, PALE_SHARE)
				if out > 0.99 or out < 0.01:
					check(shown[i].is_equal_approx(want), "set %d color %d at %.2f out: %s, want %s" % [set_number, color,
						out, shown[i], want])
		unmount()
	PlayerColors.use(PlayerColors.EVERYONE)


# The disc's half widths and the pale middle's (the corners marked 2): the rim lies between them.
func _rim_half_widths(mesh: Mesh) -> Array[Vector2]:
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var marks: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var outer := Vector2(mesh.get_aabb().end.x, mesh.get_aabb().end.z)
	var inner := Vector2.ZERO
	for i in points.size():
		if marks[i].x > 1.5:
			inner = inner.max(Vector2(absf(points[i].x), absf(points[i].z)))
	return [outer, inner]


func test_the_rim_is_thick_enough_to_see_anywhere_on_the_board() -> void:
	var view := await _view([0, 1, 2, 3])
	var halves := _rim_half_widths(_disc(view))
	var outer := halves[0]
	var inner := halves[1]
	# The outer edge is where it was: 2.1 by 2.7 and a rim of 0.3.
	check(outer.is_equal_approx(Vector2(2.4, 3.0)), "the disc's half widths are %s" % outer)
	check(inner.x > 0.0 and inner.y > 0.0, "the disc has no pale middle")
	var share := minf((outer.x - inner.x) / outer.x, (outer.y - inner.y) / outer.y)
	check(share >= RIM_SHARE_LEAST, "the rim is %.3f of the radius" % share)
	var track := view._session.sim.track
	var least := INF
	for step in 64:
		var spot := track.point_at(track.length() * step / 64.0)
		var middle := Map.to_world(track, spot.x, spot.y)
		for i in 24:
			var a := Vector2.from_angle(TAU * i / 24)
			var far := middle + Vector3(a.x * outer.x, 0, a.y * outer.y) * CAR_SCALE
			var near := middle + Vector3(a.x * inner.x, 0, a.y * inner.y) * CAR_SCALE
			least = minf(least, view.camera.unproject_position(far).distance_to(view.camera.unproject_position(near)))
	check(least >= RIM_PX_LEAST, "the rim's narrowest place is %.1f px" % least)


# Discs that overlap would flicker at one height. A car's shadow lies 0.11 over the road; a disc's color lies 0.006
# over its rim and each car's 0.012 over the one before, in units before the car scale of 1.035 (1.15, a tenth less).
func test_the_discs_keep_their_heights() -> void:
	var view := await _view([0, 1, 2, 3], 14.0)
	var grounds := _grounds(view)
	for i in 4:
		var car := view.cars["s%d" % i]
		var mine := _under(grounds, car)
		var high := mine[0].at.y - car.position.y if mine.size() == 1 else -1.0
		var want := 0.11 + (0.012 * i + 0.006) * 1.035
		check(absf(high - want) < 0.001, "s%d's disc is %.4f up, want %.4f" % [i, high, want])
