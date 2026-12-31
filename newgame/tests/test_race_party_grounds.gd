## What lies under each car on the big screen, a player's disc or a computer car's shadow: all of them in at most two
## draws, each still under its car, each disc in its seat's color with a white rim.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")

const SIZE := Vector2i(1920, 1080)
## The seat colors 0 to 3: blue, orange, purple, teal.
const SEAT_COLORS: Array[Color] = [Color("#3494f3"), Color("#f58703"), Color("#8124bd"), Color("#1acfbe")]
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
				var ground := _ground((node as Node3D).global_transform * place, many.mesh, seat)
				# Anything but a white tint would color the rim too.
				if many.use_colors and Color(n[12], n[13], n[14]) != Color.WHITE:
					ground.colors.erase(Color.WHITE)
				out.append(ground)
		else:
			out.append(_ground((node as Node3D).global_transform, (node as MeshInstance3D).mesh, null))
	return out


# A vertex marked in its UV shows the instance's own color in place of the mesh's.
func _ground(place: Transform3D, mesh: Mesh, seat: Variant) -> Ground:
	var out := Ground.new()
	out.at = place * Vector3(0, mesh.get_aabb().end.y, 0)
	var arrays := mesh.surface_get_arrays(0)
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var marks := PackedVector2Array()
	if seat != null:
		marks = arrays[Mesh.ARRAY_TEX_UV]
	for i in colors.size():
		var color := colors[i]
		if seat != null and marks[i].x > 0.5:
			color = seat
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


func test_each_players_disc_has_its_seats_color_and_a_white_rim() -> void:
	var view := await _view([2], 14.0)
	var grounds := _grounds(view)
	for id: String in view.cars:
		var mine := _under(grounds, view.cars[id])
		if mine.size() != 1:
			check(false, "no one ground under " + id)
			continue
		eq(_shows(mine[0], Color.WHITE), id == "s2", "a white rim under " + id)
		for i in 4:
			eq(_shows(mine[0], SEAT_COLORS[i]), id == "s2" and i == 2, "seat color %d under %s" % [i, id])
	unmount()
	view = await _view([0, 1, 2, 3], 14.0)
	grounds = _grounds(view)
	for i in 4:
		var mine := _under(grounds, view.cars["s%d" % i])
		if mine.size() != 1:
			check(false, "no one ground under s%d" % i)
			continue
		check(_shows(mine[0], SEAT_COLORS[i]) and _shows(mine[0], Color.WHITE), "s%d's disc: %s" % [i, mine[0].colors])
		for other in 4:
			if other != i:
				check(not _shows(mine[0], SEAT_COLORS[other]), "s%d's disc has seat %d's color" % [i, other])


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
