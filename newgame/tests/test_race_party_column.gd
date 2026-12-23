## Where the flat parts of the big screen's party race stand: the ranking's column of rows at the top right, a touch
## host's Back beside it (the wide loop leaves no room for it over the rows), and the count alone in the middle of the
## loop. Nothing lies on the road or on a car.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const Map := preload("res://scripts/race/race_map.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Whale := preload("res://scripts/race/race_whale.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")

## Screen and safe area: whole screens, and a notch or rounded corner on one side only, left or right.
const CASES: Array[Array] = [
	[Vector2i(1920, 1080), Rect2(0, 0, 1920, 1080)],
	[Vector2i(956, 440), Rect2(0, 0, 956, 440)],
	[Vector2i(1334, 750), Rect2(0, 0, 1334, 750)],
	[Vector2i(956, 440), Rect2(59, 0, 897, 440)],
	[Vector2i(956, 440), Rect2(0, 0, 897, 440)],
	[Vector2i(1334, 750), Rect2(90, 0, 1244, 750)],
]
## A face is at least this share of the screen's height: about 85 percent of the 0.053 of the sketch it came from.
const FACE_LEAST := 0.045
## The ranking's text: at least 27 px of 1080.
const RANK_TEXT_LEAST := 0.025
## The last call's text.
const TEXT_LEAST := 0.05
## The count's digits, well over the 9 percent they had inside the loop before.
const COUNT_LEAST := 0.12
## The count's whole box stays this far from every part of the road and curb, as a share of the height.
const COUNT_CLEAR := 0.02
## A curb's width, in tiles.
const CURB := 0.15
## The rows' places apart, and where the last of four ends at 1080 (the sketch): shares of the height.
const PITCH := 56.0 / 1080.0
const ROWS_END_AT_1080 := 313.0
## The ranking stands this close to the safe area's right edge: the share of its width that stays free, and a pixel.
const EDGE_FREE := 0.025
## Half a road, in tiles.
const HALF := 1.0


func _session(laps := 3) -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in 4:
		players.append(RacePlayer.new("s%d" % color, color))
	var options := Options.new()
	options.laps = laps
	var session := RaceSession.new(options, 5, players)
	for player in players:
		session.set_away(player.id, true)
	return session


# The view and the HUD on one page, as a touch Host page has them: Back's corner is taken.
func _page(session: RaceSession, screen: Vector2i, safe: Rect2, touch := true) -> Array:
	var page := Node.new()
	var view := View.new()
	var hud := Hud.new()
	page.add_child(view)
	page.add_child(hud)
	await mount(page, screen)
	view.show_session(session)
	hud.lay_out(safe)
	if touch:
		hud.keep_clear(Hud.back_rect(safe, session.sim.track))
	hud.refresh(session, 0.0)
	return [view, hud]


func _until(session: RaceSession, done: Callable) -> void:
	for i in 1800:
		if done.call():
			return
		session.run_for(0.1)
	check(false, "the race never got there")


func _road(view: View, session: RaceSession, wide := HALF) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var track := session.sim.track
	for i in 400:
		for side: float in [-wide, -0.5, 0.0, 0.5, wide]:
			var p := track.point_beside(track.length() * i / 400.0, side)
			out.append(view.camera.unproject_position(Map.to_world(track, p.x, p.y)))
	return out


# The road's middle line on the screen.
func _middle_line(view: View, session: RaceSession) -> PackedVector2Array:
	var out := PackedVector2Array()
	var track := session.sim.track
	for i in 200:
		var p := track.point_at(track.length() * i / 200.0)
		out.append(view.camera.unproject_position(Map.to_world(track, p.x, p.y)))
	return out


# The box of one car as drawn: body, driver with hat, and disc. The driver is without arms: Back hides no car and no
# head, and a winner's hand may pass behind it.
func _car_box(view: View, id: String) -> Rect2:
	var body := view.cars[id] as MeshInstance3D
	var box := Rect2()
	var first := true
	var driver := body.get_node("Driver") as MeshInstance3D
	var bare: ArrayMesh = view._poses.mesh_of(id, DriverState.Kind.PLAIN, 0)
	var meshes: Array[Mesh] = [body.mesh, bare, view._grounds.mesh_of(id)]
	var places: Array[Transform3D] = [body.global_transform, driver.global_transform, view._grounds.drawn_of(id)]
	for i in meshes.size():
		var points: PackedVector3Array = meshes[i].surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for p in points:
			var at := view.camera.unproject_position(places[i] * p)
			box = Rect2(at, Vector2.ZERO) if first else box.expand(at)
			first = false
	return box


# The boxes of the cars wherever they can be: all round both edges of the road, and where they are now.
func _cars_anywhere(view: View, session: RaceSession) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for id: String in view.cars:
		out.append(_car_box(view, id))
	var track := session.sim.track
	for step in ceili(track.length()):
		for side: float in [-HALF, HALF]:
			var p := track.point_beside(step, side)
			var t := track.tangent_at(step)
			var car: RallyCar = session.sim.cars["s0"]
			car.x = p.x
			car.y = p.y
			car.heading = atan2(t.y, t.x)
			view.update(100.0)
			out.append(_car_box(view, "s0"))
	return out


func _shown(hud: Hud) -> Array[Control]:
	var out: Array[Control] = []
	if hud.ranking.visible:
		out.append_array(hud.ranking.parts())
	for part: Control in [hud.call_chip, hud.count_chip]:
		if part.visible:
			out.append(part)
	return out


# What is wrong with one picture of the race: its parts against the road, the cars, Back and the safe area. The ranking
# and the clock in its lap's place may have a car behind: they fade for it (test_race_party_fade.gd).
func _faults(hud: Hud, safe: Rect2, road: Array[Vector2], cars: Array[Rect2]) -> Array[String]:
	var faults: Array[String] = []
	var parts := _shown(hud)
	if parts.size() < 2:
		faults.append("only %d parts shown" % parts.size())
	var back := Hud.back_rect(safe, RallyTrack.by_id(RaceSession.TRACK_ID))
	var under := road.filter(func(p: Vector2) -> bool: return back.has_point(p)).size()
	var met := cars.filter(func(c: Rect2) -> bool: return back.intersects(c)).size()
	if under > 0 or met > 0 or not safe.encloses(back):
		faults.append("Back %s covers %d road points and meets %d cars in %s" % [back, under, met, safe])
	for part in parts:
		var box := part.get_global_rect()
		var on := road.filter(func(p: Vector2) -> bool: return box.has_point(p)).size()
		if on > 0:
			faults.append("%s %s covers %d road points" % [part.name, box, on])
		var hit := cars.filter(func(c: Rect2) -> bool: return box.intersects(c)).size()
		if part == hud.count_chip and hit > 0:
			faults.append("%s %s meets %d cars" % [part.name, box, hit])
		if box.intersects(back):
			faults.append("%s %s is where Back stands" % [part.name, box])
		if not safe.grow(0.5).encloses(box):
			faults.append("%s %s leaves the safe area" % [part.name, box])
		for other in parts:
			if other != part and box.intersects(other.get_global_rect()):
				faults.append("%s lies on %s" % [part.name, other.name])
	return faults


# The rows: at the right edge, under the top part, first to last from the top, all big enough.
func _column_faults(hud: Hud, session: RaceSession, screen: Vector2i, safe: Rect2, top: Control) -> Array[String]:
	var faults: Array[String] = []
	var order := session.places()
	var rows := hud.ranking.rows
	for part: Control in [top, rows[0], rows[1], rows[2], rows[3]]:
		var in_from := safe.end.x - part.get_global_rect().end.x
		if in_from > EDGE_FREE * safe.size.x + 1.0 or in_from < EDGE_FREE * safe.size.x - 1.0:
			faults.append("%s is %.0f px in from the right" % [part.name, in_from])
	if absf(top.get_global_rect().end.y - rows[0].get_global_rect().position.y) > 1.0:
		faults.append("the rows do not start right under the text: %s and %s" % [top.get_global_rect(),
			rows[0].get_global_rect()])
	for i in range(1, order.size()):
		var apart := rows[i].position.y - rows[i - 1].position.y
		if absf(apart - PITCH * screen.y) > 1.0:
			faults.append("row %d is %.0f px under the last, want %.1f" % [i, apart, PITCH * screen.y])
	if screen == Vector2i(1920, 1080) and rows[3].get_global_rect().end.y > ROWS_END_AT_1080:
		faults.append("the rows end at %.0f" % rows[3].get_global_rect().end.y)
	for i in order.size():
		var row := rows[i]
		if row.car != order[i] or row.place_label.text != str(i + 1):
			faults.append("row %d is %s with number %s" % [i, row.car, row.place_label.text])
		if i > 0 and row.position.y <= rows[i - 1].position.y:
			faults.append("row %d is not under the last" % i)
		if row.face.size.y < FACE_LEAST * screen.y - 1.0:
			faults.append("face %d is %.0f px" % [i, row.face.size.y])
		var px := row.place_label.get_theme_font_size("font_size")
		if px < RANK_TEXT_LEAST * screen.y - 0.01:
			faults.append("row %d text is %d px" % [i, px])
	return faults


func test_the_rows_stand_at_the_top_right_clear_of_road_and_back() -> void:
	for case: Array in CASES:
		var screen: Vector2i = case[0]
		var safe: Rect2 = case[1]
		var session := _session(1)
		_until(session, func() -> bool: return session.countdown_left_s() <= 0.0)
		var parts := await _page(session, screen, safe)
		var view: View = parts[0]
		var hud: Hud = parts[1]
		var road := _road(view, session)
		check(hud.ranking.lap.visible, "no lap line")
		eq(_column_faults(hud, session, screen, safe, hud.ranking.lap), [] as Array[String], "rows %s %s" % [screen,
			safe])
		# The standings and the faces stay as they are while s0 is carried round the loop.
		eq(_faults(hud, safe, road, _cars_anywhere(view, session)), [] as Array[String], "racing %s %s" % [screen,
			safe])
		unmount()


func test_a_row_with_lap_and_split_stays_clear_too() -> void:
	for case: Array in CASES:
		var screen: Vector2i = case[0]
		var safe: Rect2 = case[1]
		var session := _session(3)
		var parts := await _page(session, screen, safe)
		var view: View = parts[0]
		var hud: Hud = parts[1]
		for i in 1800:
			session.run_for(0.1)
			hud.refresh(session, 0.1)
			if session.times_of(session.places()[0]).has_split:
				break
		check(not hud.ranking.rows[0].split_label.text.is_empty(), "no split shown")
		eq(_faults(hud, safe, _road(view, session), _cars_anywhere(view, session)), [] as Array[String],
			"split row %s %s" % [screen, safe])
		unmount()


# Margin, size and overlap of what shows, whatever the screen: 2.5 percent of 1080 is 27 px, so text is at least 27,
# 18 and 54 px at 1080, 720 and 2160.
func _fit_faults(hud: Hud, screen: Vector2i, safe: Rect2) -> Array[String]:
	var faults: Array[String] = []
	var inner := safe.grow_individual(-EDGE_FREE * safe.size.x, -EDGE_FREE * safe.size.y, -EDGE_FREE * safe.size.x,
		-EDGE_FREE * safe.size.y).grow(1.0)
	var floor_px := 27.0 * screen.y / 1080.0
	var parts := _shown(hud)
	for part in parts:
		var box := part.get_global_rect()
		if part != hud.count_chip and not inner.encloses(box):
			faults.append("%s %s is in the margin" % [part.name, box])
		if box.intersects(Hud.back_rect(safe, RallyTrack.by_id(RaceSession.TRACK_ID))):
			faults.append("%s %s is where Back stands" % [part.name, box])
		for other in parts:
			if other != part and box.intersects(other.get_global_rect()):
				faults.append("%s lies on %s" % [part.name, other.name])
		for label: Label in part.find_children("*", "Label", true, false) + ([part] if part is Label else []):
			var px := label.get_theme_font_size("font_size")
			if not label.text.is_empty() and px < floor_px:
				faults.append("%s is %d px, under %.0f" % [label.name, px, floor_px])
	return faults


func test_flash_count_and_last_call_fit_at_720_1080_and_2160() -> void:
	for screen: Vector2i in [Vector2i(1280, 720), Vector2i(1920, 1080), Vector2i(3840, 2160)]:
		var safe := Rect2(Vector2.ZERO, Vector2(screen))
		var session := _session(3)
		var parts := await _page(session, screen, safe)
		var hud: Hud = parts[1]
		check(hud.count_chip.visible, "no count")
		eq(_fit_faults(hud, screen, safe), [] as Array[String], "count %s" % screen)
		for i in 1800:
			session.run_for(0.1)
			hud.refresh(session, 0.1)
			if not hud.ranking.rows[0].split_label.text.is_empty():
				break
		check(not hud.ranking.rows[0].split_label.text.is_empty(), "no split shown")
		eq(_fit_faults(hud, screen, safe), [] as Array[String], "flashing %s" % screen)
		_until(session, func() -> bool: return session.last_call_left_s() > 0.0)
		hud.refresh(session, 1.0)
		check(hud.call_chip.visible, "no last call")
		eq(_fit_faults(hud, screen, safe), [] as Array[String], "last call %s" % screen)
		unmount()


func test_without_a_touch_back_the_ranking_starts_at_the_top() -> void:
	var session := _session(1)
	var safe := Rect2(0, 0, 1920, 1080)
	var parts := await _page(session, Vector2i(1920, 1080), safe, false)
	var hud: Hud = parts[1]
	# 2.5 percent of 1080 is 27 px.
	var top := hud.ranking.lap.get_global_rect().position.y
	check(absf(top - 27.0) <= 2.0, "the lap line's top is at %.0f, want 27" % top)


func test_the_last_call_stands_in_the_laps_place() -> void:
	for case: Array in CASES:
		var screen: Vector2i = case[0]
		var safe: Rect2 = case[1]
		var session := _session(1)
		_until(session, func() -> bool: return session.last_call_left_s() > 0.0)
		var parts := await _page(session, screen, safe)
		var view: View = parts[0]
		var hud: Hud = parts[1]
		check(hud.call_chip.visible, "no last call")
		check(not hud.ranking.lap.visible, "the lap line under the clock")
		eq(_column_faults(hud, session, screen, safe, hud.call_chip), [] as Array[String], "call column %s %s" % [
			screen, safe])
		var px := hud.call_chip.label.get_theme_font_size("font_size")
		check(px >= TEXT_LEAST * screen.y - 0.01, "the clock is %d px" % px)
		eq(_faults(hud, safe, _road(view, session), _cars_anywhere(view, session)), [] as Array[String],
			"last call %s %s" % [screen, safe])
		unmount()


func test_the_count_stands_alone_and_large_in_the_middle_of_the_loop() -> void:
	for case: Array in CASES:
		var screen: Vector2i = case[0]
		var safe: Rect2 = case[1]
		for seconds: float in [0.0, 3.5]:
			var session := _session()
			var parts := await _page(session, screen, safe)
			var view: View = parts[0]
			var hud: Hud = parts[1]
			for i in roundi(seconds * 10.0):
				session.run_for(0.1)
				view.update(0.1)
				hud.refresh(session, 0.1)
			var said := hud.count_chip.label.text
			eq(said, "3" if seconds == 0.0 else "Go!", "the count")
			var road := _road(view, session)
			var box := hud.count_chip.get_global_rect()
			var middle := box.get_center()
			check(Geometry2D.is_point_in_polygon(middle, _middle_line(view, session)),
				"%s %s %s: the count is not inside the loop" % [screen, safe, said])
			var track := session.sim.track
			var pool := view.camera.unproject_position(Map.to_world(track, Whale.SPOT.x, Whale.SPOT.y))
			check(middle.distance_to(pool) <= 2.0, "%s %s %s: the count's middle %s, the pool's %s" % [screen, safe,
				said, middle, pool])
			var near := box.grow(COUNT_CLEAR * screen.y)
			var on := _road(view, session, HALF + CURB).filter(func(p: Vector2) -> bool: return near.has_point(p)).size()
			check(on == 0, "%s %s %s: %d road and curb points within 0.02 of the count's box %s" % [screen, safe, said,
				on, box])
			var px := hud.count_chip.label.get_theme_font_size("font_size")
			check(px >= COUNT_LEAST * screen.y - 0.5, "%s %s: digits %d px" % [screen, safe, px])
			var cars: Array[Rect2] = []
			for id: String in view.cars:
				cars.append(_car_box(view, id))
			eq(_faults(hud, safe, road, cars), [] as Array[String], "%s %s %s" % [screen, safe, said])
			unmount()
