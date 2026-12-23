## The winner's stars leave the face and the hands free at every heading and stay near their own head; the puffs of a
## knock are not taken for the white gloves.
extends "res://tests/case.gd"

const View := preload("res://scripts/race/race_party_view.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RallyCar := preload("res://scripts/rally/rally_car.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const WinStars := preload("res://scripts/race/race_win_stars.gd")

const AWAY := Vector3(1500, 900, 10)
const STEP_S := 1.0 / 60.0
const SIZE := Vector2i(1920, 1080)
## The driver's mesh: the head's middle and half width, the eyes and the mouth, the winner's raised hands and theirs
## radius.
const HEAD_MIDDLE := Vector3(0, 1.25, 0)
const HEAD_HALF := 0.95
const FACE: Array[Vector3] = [Vector3(-0.34, 1.33, 0.9), Vector3(0.34, 1.33, 0.9), Vector3(0, 0.91, 0.87)]
const HANDS: Array[Vector3] = [Vector3(-1.65, 2.0, 0.1), Vector3(1.8, 2.65, 0.1)]
const HAND_RADIUS := 0.42
## How far from the head's middle a star's may be, in head half widths: "about 2.2".
const NEAR := 2.25
## Three places along loop_b, in the track's units.
const SPOTS: Array[float] = [15.0, 80.0, 150.0]


func _view() -> View:
	var options := Options.new()
	options.track_id = "loop_b"
	var seats: Array[RacePlayer] = []
	for i in 4:
		seats.append(RacePlayer.new("p%d" % i, i))
	var view := View.new()
	await mount(view, SIZE)
	# Still in the countdown, so that no rule moves a car or ends a forced reaction.
	view.show_session(RaceSession.new(options, 1, seats))
	return view


func _park(view: View, spot: float, heading: float) -> void:
	var car: RallyCar = view._session.sim.cars["p0"]
	var point: RallyVec = view._session.sim.track.point_beside(spot, 0.0)
	car.x = point.x
	car.y = point.y
	car.heading = heading


# The five stars as circles on the screen: the middle in x and y, the radius in z. A star's mesh is 1 in radius.
func _stars(view: View) -> Array[Vector3]:
	var buffer := view._effects.stars.multimesh.buffer
	var out: Array[Vector3] = []
	for i in view._effects.stars.multimesh.visible_instance_count:
		var from := i * 12
		var at := Vector3(buffer[from + 3], buffer[from + 7], buffer[from + 11])
		var size := Vector3(buffer[from], buffer[from + 4], buffer[from + 8]).length()
		var middle := view.camera.unproject_position(at)
		var edge := view.camera.unproject_position(at + view.camera.global_basis.x * size)
		out.append(Vector3(middle.x, middle.y, middle.distance_to(edge)))
	return out


# A length in the driver's mesh as pixels at `point` of it.
func _px(view: View, driver: Transform3D, point: Vector3, length: float) -> float:
	var at := driver * point
	var edge := at + view.camera.global_basis.x * length * driver.basis.get_scale().x
	return view.camera.unproject_position(at).distance_to(view.camera.unproject_position(edge))


# What is wrong with the stars in this picture; empty when nothing is.
func _faults(view: View) -> String:
	var driver := (view.cars["p0"].get_node("Driver") as Node3D).global_transform
	var head := view.camera.unproject_position(driver * HEAD_MIDDLE)
	var half := _px(view, driver, HEAD_MIDDLE, HEAD_HALF)
	var stars := _stars(view)
	if stars.size() != 5:
		return "%d stars out" % stars.size()
	var out := ""
	for i in stars.size():
		var star := Vector2(stars[i].x, stars[i].y)
		for point in FACE:
			if star.distance_to(view.camera.unproject_position(driver * point)) < stars[i].z:
				out += "star %d on the face; " % i
		for hand in HANDS:
			var clear := stars[i].z + _px(view, driver, hand, HAND_RADIUS)
			if star.distance_to(view.camera.unproject_position(driver * hand)) < clear:
				out += "star %d on a hand; " % i
		if star.distance_to(head) > NEAR * half:
			out += "star %d is %.2f half widths from the head; " % [i, star.distance_to(head) / half]
		if not Rect2(Vector2.ZERO, Vector2(SIZE)).grow(-stars[i].z).has_point(star):
			out += "star %d off the screen; " % i
	return out


func test_the_winner_s_stars_leave_face_and_hands_free_at_every_heading() -> void:
	var view := await _view()
	for spot in SPOTS:
		for turn in 8:
			_park(view, spot, TAU * turn / 8.0)
			var state: DriverState = view._poses.of("p0")
			state.kind = DriverState.Kind.PLAIN
			for i in 30:
				view.update(STEP_S)
			state.kind = DriverState.Kind.WIN
			state.since_s = 0.0
			var faults := ""
			# Two seconds: the stars rock and pulse meanwhile.
			for i in 120:
				view.update(STEP_S)
				if i >= 10 and faults == "":
					faults = _faults(view)
			eq(faults, "", "at %.0f, heading %d of 8" % [spot, turn])


# One star whose home is straight above a head of 100 pixels' half width at (500, 500), so at (500, 310), and two hands
# out of the way. A hand of 10 pixels keeps the star's middle 10 + 20 + 6 = 36 off; 8 degrees of the arc are 26.5.
func _one_star() -> WinStars:
	var stars := WinStars.new([Vector2(0, 1)] as Array[Vector2], 2)
	stars.screen = Vector2(SIZE)
	stars.hands[0] = AWAY
	stars.hands[1] = AWAY
	return stars


func _lay(stars: WinStars, hand: Vector2) -> Vector2:
	stars.hands[0] = Vector3(hand.x, hand.y, 10.0)
	stars.lay(Vector2(500, 500), Vector3(100.0, 20.0, 40.0))
	return stars.at[0]


func _near(got: Vector2, want: Vector2, message: String) -> void:
	check(got.distance_to(want) < 0.1, "%s: %s, want %s" % [message, got, want])


func test_a_winner_s_star_keeps_its_place_while_that_is_free() -> void:
	var stars := _one_star()
	# 16 degrees to the left: 500 + 190 cos 106, 500 - 190 sin 106.
	_near(_lay(stars, Vector2(500, 310)), Vector2(447.63, 317.36), "out of the hand's way")
	_near(_lay(stars, Vector2(AWAY.x, AWAY.y)), Vector2(447.63, 317.36), "with the hand gone")


func test_a_winner_s_star_looks_again_from_where_it_was() -> void:
	var stars := _one_star()
	_lay(stars, Vector2(500, 310))
	# 16 degrees further: 122, not back over the hand to its home. 500 + 190 cos 122, 500 - 190 sin 122.
	_near(_lay(stars, Vector2(447.63, 317.36)), Vector2(399.32, 338.87), "out of the hand's way again")


func test_a_new_win_s_stars_start_from_home() -> void:
	var stars := _one_star()
	_lay(stars, Vector2(500, 310))
	stars.forget()
	_near(_lay(stars, Vector2(AWAY.x, AWAY.y)), Vector2(500, 310), "a new win")


func test_a_puff_is_a_flat_gray_blue_cloud_darker_below() -> void:
	var view := await _view()
	var mesh := view._effects.puffs.multimesh.mesh
	var box := mesh.get_aabb()
	check(box.size.y < box.size.x * 0.6, "%.2f high and %.2f wide" % [box.size.y, box.size.x])
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var light := [0.0, 0.0]
	var count := [0, 0]
	var bluest := 1.0
	for i in points.size():
		var half := 0 if points[i].y < box.get_center().y else 1
		light[half] += colors[i].get_luminance()
		count[half] += 1
		bluest = minf(bluest, colors[i].b - colors[i].r)
	check(bluest > 0.08, "a part is only %.2f bluer than red: white or gray" % bluest)
	var below: float = light[0] / count[0]
	var above: float = light[1] / count[1]
	check(below < above - 0.05, "lightness %.2f below, %.2f above" % [below, above])


func test_the_puffs_stay_low_at_the_bumper() -> void:
	var view := await _view()
	var state: DriverState = view._poses.of("p0")
	state.kind = DriverState.Kind.BUMP
	state.since_s = 0.0
	for i in 20:
		view.update(STEP_S)
	var puffs := view._effects.puffs.multimesh
	eq(puffs.visible_instance_count, 3, "puffs out")
	var buffer := puffs.buffer
	var body := view.cars["p0"]
	for i in puffs.visible_instance_count:
		var at := Vector3(buffer[i * 12 + 3], buffer[i * 12 + 7], buffer[i * 12 + 11])
		# A third of a second after the knock: still no higher than the bumper, 0.6 over the car's ground.
		var height := (body.global_transform.affine_inverse() * at).y
		check(height < 0.6, "puff %d is %.2f over the car's ground" % [i, height])
