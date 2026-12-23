## A car always wins over the ranking: a row (or the lap line, or the clock in its place) with a drawn car behind it
## fades, and comes back when the car has gone; the others stay solid.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")

const SCREEN := Vector2i(1920, 1080)
## The brief: faded to about 0.25 within 0.15 s, solid again within 0.3 s.
const FADED_MOST := 0.27
const FADED_WITHIN_S := 0.15
const BACK_WITHIN_S := 0.3
const STEP_S := 1.0 / 30.0
## The box a picture works with is made of a few outline points, this test's of every point: within this many px (of
## 1080) of a box's edge either answer is right.
const EDGE_PX := 24.0


func _session() -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in 4:
		players.append(RacePlayer.new("s%d" % color, color))
	var options := Options.new()
	options.laps = 2
	var session := RaceSession.new(options, 5, players)
	for player in players:
		session.set_away(player.id, true)
	return session


func _page(session: RaceSession) -> Array:
	var page := Node.new()
	var view := View.new()
	var hud := Hud.new()
	page.add_child(view)
	page.add_child(hud)
	await mount(page, SCREEN)
	view.show_session(session)
	hud.lay_out(Rect2(Vector2.ZERO, Vector2(SCREEN)))
	hud.refresh(session, 0.0)
	return [view, hud]


# Each car's parts with every point of their meshes, read once.
func _meshes(view: View) -> Array[Array]:
	var out: Array[Array] = []
	for id: String in view.cars:
		var body := view.cars[id] as MeshInstance3D
		var car: Array = []
		for part: MeshInstance3D in [body, body.get_node("Driver")]:
			var where := func() -> Transform3D: return part.global_transform
			car.append([where, part.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]])
		car.append([view._grounds.drawn_of.bind(id),
			view._grounds.mesh_of(id).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]])
		out.append(car)
	return out


func _boxes(view: View, meshes: Array[Array]) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for car: Array in meshes:
		var box := Rect2()
		var first := true
		for part: Array in car:
			var where: Callable = part[0]
			var whole: Transform3D = where.call()
			var points: PackedVector3Array = part[1]
			for p in points:
				var at := view.camera.unproject_position(whole * p)
				box = Rect2(at, Vector2.ZERO) if first else box.expand(at)
				first = false
		out.append(box)
	return out


func _meets(part: Control, boxes: Array[Rect2], grown: float) -> bool:
	var rect := part.get_global_rect()
	return boxes.any(func(b: Rect2) -> bool: return rect.intersects(b.grow(grown)))


func test_over_a_driven_lap_a_row_with_a_car_behind_is_faded_and_the_others_are_solid() -> void:
	var session := _session()
	var parts := await _page(session)
	var view: View = parts[0]
	var hud: Hud = parts[1]
	var meshes := _meshes(view)
	var watched: Array[Control] = [hud.ranking.lap, hud.call_chip]
	watched.append_array(hud.ranking.rows)
	var behind_s: Array[float] = []
	var clear_s: Array[float] = []
	behind_s.resize(watched.size())
	clear_s.resize(watched.size())
	behind_s.fill(0.0)
	clear_s.fill(0.0)
	var faults: Array[String] = []
	var faded := 0
	for i in 3600:
		if session.lap_of(session.places()[0]) > 1:
			break
		session.run_for(STEP_S)
		view.update(STEP_S)
		hud.refresh(session, STEP_S)
		hud.give_way(view.car_boxes, STEP_S)
		var boxes := _boxes(view, meshes)
		for n in watched.size():
			behind_s[n] = behind_s[n] + STEP_S if _meets(watched[n], boxes, -EDGE_PX) else 0.0
			clear_s[n] = 0.0 if _meets(watched[n], boxes, EDGE_PX) else clear_s[n] + STEP_S
			var a := watched[n].modulate.a
			if behind_s[n] > FADED_WITHIN_S + STEP_S / 2.0:
				faded += 1
				if a > FADED_MOST:
					faults.append("picture %d: %s has a car behind and is %.2f" % [i, watched[n].name, a])
			if clear_s[n] > BACK_WITHIN_S + STEP_S / 2.0 and a < 0.99:
				faults.append("picture %d: %s has no car behind and is %.2f" % [i, watched[n].name, a])
		if faults.size() > 5:
			break
	eq(faults, [] as Array[String], "rows over a lap")
	check(faded > 0, "no car was ever behind a row: the lap proves nothing")


# A box over the third row and nothing else.
func test_a_row_fades_quickly_and_comes_back_and_the_others_stay() -> void:
	var parts := await _page(_session())
	var hud: Hud = parts[1]
	var row: Control = hud.ranking.rows[2]
	var car: Array[Rect2] = [Rect2(row.get_global_rect().get_center(), Vector2.ONE)]
	var none: Array[Rect2] = []
	hud.give_way(car, 0.05)
	check(row.modulate.a < 0.9 and row.modulate.a > 0.3, "it slides, not snaps: %.2f after 0.05 s" % row.modulate.a)
	hud.give_way(car, 0.1)
	check(row.modulate.a <= FADED_MOST and row.modulate.a >= 0.23, "after 0.15 s %.2f, want 0.25" % row.modulate.a)
	for other: Control in [hud.ranking.rows[0], hud.ranking.rows[1], hud.ranking.rows[3], hud.ranking.lap]:
		eq(other.modulate.a, 1.0, "%s, with no car behind" % other.name)
	hud.give_way(none, 0.3)
	eq(row.modulate.a, 1.0, "solid again after 0.3 s")


func test_the_lap_line_and_the_clock_in_its_place_give_way_too() -> void:
	var parts := await _page(_session())
	var hud: Hud = parts[1]
	for part: Control in [hud.ranking.lap, hud.call_chip]:
		if part == hud.call_chip:
			part.position = hud.ranking.lap.position
		var car: Array[Rect2] = [Rect2(part.get_global_rect().get_center(), Vector2.ONE)]
		hud.give_way(car, FADED_WITHIN_S)
		check(part.modulate.a <= FADED_MOST, "%s is %.2f with a car behind" % [part.name, part.modulate.a])


# The view's boxes are those of the cars as they are drawn, one for each car.
func test_the_view_keeps_one_screen_box_for_each_car_where_it_is_drawn() -> void:
	var session := _session()
	var parts := await _page(session)
	var view: View = parts[0]
	for i in 100:
		session.run_for(0.05)
		view.update(0.05)
	var want := _boxes(view, _meshes(view))
	eq(view.car_boxes.size(), want.size(), "boxes")
	for i in mini(view.car_boxes.size(), want.size()):
		var got := view.car_boxes[i]
		check(got.grow(EDGE_PX).encloses(want[i]) and want[i].grow(EDGE_PX).encloses(got), "car %d: %s, drawn %s" % [i,
			got, want[i]])
