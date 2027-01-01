## "Play here" on a phone or tablet draws the race as the race for one does: the camera follows the player's car with
## the saved view and tilt, under its lap, places and map. A screen without a finger and a party with phones keep the
## whole track.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Party := preload("res://scripts/party/party.gd")
const Result := preload("res://scripts/party/party_result.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const CameraAbove := preload("res://scripts/race/race_camera_above.gd")
const RaceCamera := preload("res://scripts/race/race_camera.gd")
const RaceHud := preload("res://scripts/race/race_hud.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const NoHitLook := preload("res://tests/no_hit_look.gd")

const PHONE := Vector2i(844, 390)
## The larger phone, with its notch: the screen, then its safe area.
const NOTCHED := Vector2i(956, 440)
const NOTCHED_SAFE := Rect2(62, 0, 832, 419)
const FRAME_MS := 100
const CARD_PICTURE_MS := 16
const MOST_PICTURES := RACE_MOST_PICTURES
## The camera's angle down is read from its transform.
const ANGLE_SLACK_DEG := 0.01
## Four cars, one of each color, each with a driver in seven poses.
const DRIVERS := 4 * 7

var page: Page
var choices := FakeRaceFile.new()


func unmount() -> void:
	super()
	page = null


## The saved choices of camera (0 Near, 1 Far, 2 Behind) and tilt, as Settings writes them.
func _save_choice(view: int, tilt_deg: int) -> void:
	choices.text = JSON.stringify({"camera_view": view, "camera_tilt_deg": tilt_deg})


func _title(kind := Page.Kind.PHONE, size := PHONE, safe := Rect2(Vector2.ZERO, PHONE)) -> void:
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = safe
	page.graphics = Graphics.new(FakeGraphicsFile.new(""))
	page.has_touch = func() -> bool: return true
	page.race_file = choices
	await mount(page, size)


func _press(on: Control, node_name: String) -> void:
	var button := on.find_child(node_name, true, false) as Button if on != null else null
	check(button != null and button.is_visible_in_tree(), "a button " + node_name)
	if button != null:
		button.pressed.emit()
	await settle()


func _party() -> Party:
	return page.host.party_host.party


## The Rally only, one short fast lap, and a host that steps only when a test says so.
func _ready_host() -> void:
	page.host.set_process(false)
	var rally: Array[int] = [Result.Game.RALLY]
	_party().offered = rally
	one_quick_lap(page.host)


func _to_setup() -> void:
	await _press(page.title, "Play")
	await _press(page, "Done")
	await _press(page.lobby, "Start")
	_ready_host()


func _pictures(count: int) -> void:
	for i in count:
		page.host.picture(FRAME_MS)


func _to_phase(phase: Party.Phase) -> bool:
	for i in MOST_PICTURES:
		if _party().phase == phase:
			break
		page.host.picture(FRAME_MS)
	await settle()
	eq(_party().phase, phase, "phase")
	return _party().phase == phase


## "Play here" up to the race on the screen. False, and a failed check, when it is not the race for one.
func _to_race_alone() -> bool:
	await _to_setup()
	await _press(page.setup, "Start")
	if not await _to_phase(Party.Phase.GAME):
		return false
	check(page.rally.world != null, "the race is drawn as the race for one")
	eq(page.rally.view, null, "no picture of the whole track")
	return page.rally.world != null


## Past the race's own count.
func _drive() -> void:
	_pictures(40)
	eq(page.host.party_host.race.session.countdown_left_s(), 0.0, "driving")


func _down_deg(camera: Camera3D) -> float:
	return rad_to_deg(asin(camera.transform.basis.z.y))


func test_the_saved_view_and_tilt_are_the_race_alone_s() -> void:
	# Saved view, saved tilt, and the lens: the views from above look through 30 degrees, Behind through its own.
	var cases: Array[Array] = [
		[CameraAbove.View.NEAR, 70, 30.0],
		[CameraAbove.View.FAR, 60, 30.0],
		[CameraAbove.View.BEHIND, 50, RaceCamera.FOV_DEG],
	]
	for case: Array in cases:
		unmount()
		_save_choice(case[0], case[1])
		await _title()
		if not await _to_race_alone():
			return
		_drive()
		var world := page.rally.world
		eq(world.camera_view(), case[0], "view")
		eq(world.camera.fov, case[2], "lens of view %d" % case[0])
		check(world.camera == page.get_viewport().get_camera_3d(), "its camera shows the race")
		if case[0] != CameraAbove.View.BEHIND:
			check(absf(_down_deg(world.camera) - case[1]) < ANGLE_SLACK_DEG,
				"tilt: looks down %.2f, want %d" % [_down_deg(world.camera), case[1]])


func test_the_camera_pressed_in_settings_is_the_next_race_s() -> void:
	choices.text = ""
	await _title()
	await _press(page.title, "Settings")
	# Near, Far, Behind, counted from 0: the second is Far.
	await _press(page, "camera_view_1")
	page.go_back()
	await settle()
	if await _to_race_alone():
		eq(page.rally.world.camera_view(), CameraAbove.View.FAR, "view")


func test_the_saved_car_size_sizes_the_cars_and_not_the_rules() -> void:
	# 70% is a step of the race's "Car size" slider; the rules' own size is 1.
	choices.text = JSON.stringify({"car_size": 0.7})
	await _title()
	if not await _to_race_alone():
		return
	# The hit look is off (no_hit_look.gd): this test measures the size, and a driven race's bumps would press the cars.
	# The poses are built by the first picture, so the look goes in after it.
	_pictures(1)
	page.rally.world._poses._hits = NoHitLook.new()
	_drive()
	# Drawn a tenth under the setting: 0.7 x 0.9 = 0.63.
	for body: Node3D in page.rally.world.cars.values():
		var scale := body.basis.get_scale()
		check(scale.is_equal_approx(Vector3.ONE * 0.63), "car scale %s, want 0.63" % scale)
	eq(page.host.party_host.race.session.sim.settings.car_size, 1.0, "the rules' car size")


func test_a_big_screen_without_a_finger_keeps_the_whole_track() -> void:
	_save_choice(CameraAbove.View.BEHIND, 70)
	await _title(Page.Kind.BIG)
	page.has_touch = func() -> bool: return false
	await _to_setup()
	await _press(page.setup, "Start")
	if await _to_phase(Party.Phase.GAME):
		check(page.rally.view != null, "the whole track")
		eq(page.rally.world, null, "no race for one")


func test_a_party_with_phones_keeps_the_whole_track() -> void:
	_save_choice(CameraAbove.View.BEHIND, 70)
	await _title()
	await _press(page.title, "Host")
	_ready_host()
	_party().join(1, 1)
	page.lobby.refresh()
	await _press(page.lobby, "Start")
	_ready_host()
	await _press(page.setup, "Start")
	if await _to_phase(Party.Phase.GAME):
		check(page.rally.view != null, "the whole track")
		eq(page.rally.world, null, "no race for one")


func test_a_choice_changed_in_a_race_counts_from_the_next_one() -> void:
	_save_choice(CameraAbove.View.NEAR, 50)
	await _title()
	if not await _to_race_alone():
		return
	_save_choice(CameraAbove.View.FAR, 50)
	_drive()
	eq(page.rally.world.camera_view(), CameraAbove.View.NEAR, "the race that is on")
	if not await _to_phase(Party.Phase.RESULTS):
		return
	await _press(page.results_page, "Next")
	# The moment's 8 s.
	_pictures(81)
	await settle()
	check(page.board != null, "board")
	page.board.next.pressed.emit()
	await settle()
	# "Start" reads the race's file, which would set the laps back.
	page.host.party_host.race_file = null
	page.host.party_host.options.laps = 1
	if await _to_phase(Party.Phase.GAME):
		eq(page.rally.world.camera_view(), CameraAbove.View.FAR, "the next race")


func test_the_lap_places_and_map_are_the_player_s() -> void:
	await _title()
	if not await _to_race_alone():
		return
	_drive()
	var session := page.host.party_host.race.session
	var hud: RaceHud = page.rally.race_hud
	var mine := session.players[0].id
	eq(hud.lap_chip.says(), "1 of 1", "lap")
	check(["1st", "2nd", "3rd", "4th"].has(hud.place_chip.says()), "place: " + hud.place_chip.says())
	check(hud.place_chip.is_visible_in_tree() and hud.map.is_visible_in_tree(), "place and map shown")
	eq(hud.map.dot_color(mine), PlayerColors.of(0), "the player's dot is seat 1's blue")
	check(hud.map.dot_radius(mine) > hud.map.dot_radius("cpu1"), "and larger than a computer's")
	var key := InputEventKey.new()
	key.keycode = KEY_LEFT
	key.pressed = true
	page.get_viewport().push_input(key)
	_pictures(1)
	eq(hud.arrows.lit, Steer.Kind.LEFT, "the arrow of what is held")


func test_pause_stands_the_picture_still_and_the_results_stand_over_it() -> void:
	await _title()
	if not await _to_race_alone():
		return
	_drive()
	await _press(page.rally, "PauseRace")
	var still := page.rally.world.camera.transform
	_pictures(10)
	eq(page.rally.world.camera.transform, still, "stands still under Pause")
	await _press(page.pause, "Keep")
	_pictures(1)
	eq(page.rally.count_line.text, "3", "the count")
	eq(page.rally.world.camera.transform, still, "still in the count")
	# 3 s of count: 35 pictures of 100 ms are past it.
	_pictures(35)
	check(page.rally.world.camera.transform != still, "moving again")
	if not await _to_phase(Party.Phase.RESULTS):
		return
	check(page.results_page != null and page.rally.world != null, "results over the race")
	check(not page.rally.race_hud.visible, "nothing of the race's words under the results")
	var finished := page.rally.world.camera.transform
	_pictures(10)
	eq(page.rally.world.camera.transform, finished, "the picture stays still")


func test_the_pause_button_covers_nothing() -> void:
	var screens: Array[Array] = [[PHONE, Rect2(Vector2.ZERO, PHONE)], [NOTCHED, NOTCHED_SAFE]]
	for screen: Array in screens:
		unmount()
		var safe: Rect2 = screen[1]
		await _title(Page.Kind.PHONE, screen[0], safe)
		if not await _to_race_alone():
			return
		_drive()
		var hud: RaceHud = page.rally.race_hud
		var corner := page.rally.corner.get_global_rect()
		check(page.rally.corner.is_visible_in_tree() and safe.encloses(corner), "Pause %s is on the screen" % corner)
		var taken: Array[Rect2] = [hud.place_chip.get_global_rect(), hud.lap_chip.get_global_rect(),
			hud.bolts_chip.get_global_rect(), hud.count_chip.get_global_rect(), hud.map.get_global_rect(),
			hud.arrows.arrow_rect(Steer.Kind.LEFT), hud.arrows.arrow_rect(Steer.Kind.RIGHT)]
		for rect in taken:
			check(not corner.intersects(rect), "Pause %s covers %s on %s" % [corner, rect, screen[0]])


func test_the_get_ready_card_makes_the_drivers_the_race_alone_wears() -> void:
	await _title()
	await _to_setup()
	DriverMesh.forget()
	Poses.forget()
	await _press(page.setup, "Start")
	past_goal(page.host.party_host.party)
	_pictures(1)
	check(page.card != null, "the card is up")
	if page.card == null:
		return
	for i in 100:
		if page.card == null or page.card.ahead.left() == 0:
			break
		# A screen's picture at 60 a second: the card stands about 188 of them.
		page.host.picture(CARD_PICTURE_MS)
	eq(page.card.ahead.left() if page.card != null else -1, 0, "all made while the card stands")
	eq(DriverMesh.kept(), DRIVERS, "drivers made")
	var outlines := Poses.builds
	if not await _to_phase(Party.Phase.GAME):
		return
	eq(DriverMesh.kept(), DRIVERS, "the race builds no driver")
	eq(Poses.builds, outlines, "and works out no outline")
