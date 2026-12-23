## The faces in the big screen's ranking: a row laughs during its driver's gain and win and is plain otherwise, and
## both pictures of a car's face are painted once for the race.
extends "res://tests/case.gd"

const Hud := preload("res://scripts/race/race_party_hud.gd")
const View := preload("res://scripts/race/race_party_view.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Style := preload("res://scripts/style.gd")

const BLUE := Color("#2e86de")
## The tongue's and cheeks' pink in the approved sketch.
const PINK := Color("#f28b8b")
const COLOR_SLACK := 0.02
## A row's face at 1080: 4.7% of the height, in px.
const ROW_PX := 51


func _near(got: Color, want: Color) -> bool:
	return absf(got.r - want.r) <= COLOR_SLACK and absf(got.g - want.g) <= COLOR_SLACK \
		and absf(got.b - want.b) <= COLOR_SLACK


# A point inside the laughing mouth and outside the plain one, which is 12 wide and 5 high about (64, 94).
func _laughs(picture: Texture2D) -> bool:
	return _near(picture.get_image().get_pixel(50, 92), Style.INK)


func _session() -> RaceSession:
	var players: Array[RacePlayer] = []
	for color in 4:
		players.append(RacePlayer.new("s%d" % color, color))
	var session := RaceSession.new(Options.new(), 5, players)
	for player in players:
		session.set_away(player.id, true)
	return session


func _hud(session: RaceSession) -> Hud:
	var hud := Hud.new()
	await mount(hud, Vector2i(1920, 1080))
	hud.lay_out(Rect2(0, 0, 1920, 1080))
	hud.refresh(session, 0.0)
	return hud


func _state(kind: DriverState.Kind) -> DriverState:
	var state := DriverState.new()
	state.show(kind)
	return state


func _faces(hud: Hud) -> Array[bool]:
	var out: Array[bool] = []
	for i in 4:
		out.append(_laughs(hud.ranking.rows[i].face.texture))
	return out


func test_the_happy_face_has_laughing_eyes_and_an_open_mouth() -> void:
	var plain := Face.paint(BLUE, "bow").get_image()
	var happy := Face.paint(BLUE, "bow", true).get_image()
	var skin := BLUE.lightened(0.45)
	# The plain eye is a filled oval about (50, 75); the laughing one is an arch with skin under its top.
	check(_near(plain.get_pixel(50, 77), Style.INK), "plain eye at (50,77) is %s" % plain.get_pixel(50, 77))
	check(_near(happy.get_pixel(50, 79), skin), "under the arch is %s, not skin" % happy.get_pixel(50, 79))
	for x: int in [42, 58, 70, 86]:
		check(_near(happy.get_pixel(x, 78), Style.INK), "arch end at (%d,78) is %s" % [x, happy.get_pixel(x, 78)])
	check(_near(happy.get_pixel(50, 92), Style.INK), "mouth at (50,92) is %s" % happy.get_pixel(50, 92))
	check(_near(plain.get_pixel(50, 92), skin), "plain at (50,92) is %s" % plain.get_pixel(50, 92))
	check(_near(happy.get_pixel(64, 101), PINK), "tongue at (64,101) is %s" % happy.get_pixel(64, 101))


# At the row's size the open mouth is a dark shape about twice as large as the plain one, so it reads across a room.
func test_the_open_mouth_reads_at_the_rows_size() -> void:
	var dark: Array[int] = []
	for happy: bool in [false, true]:
		var image := Face.paint(BLUE, "bow", happy).get_image()
		image.resize(ROW_PX, ROW_PX, Image.INTERPOLATE_LANCZOS)
		var count := 0
		# Under the eyes and inside the skin: rows 34 to 43 of 51, columns 16 to 35.
		for y in range(34, 44):
			for x in range(16, 36):
				count += 1 if image.get_pixel(x, y).get_luminance() < 0.3 else 0
		dark.append(count)
	check(dark[1] >= dark[0] * 3 / 2, "dark mouth pixels: plain %d, happy %d" % [dark[0], dark[1]])


func test_a_row_laughs_during_a_gain_and_a_win_only() -> void:
	var hud := await _hud(_session())
	for kind: DriverState.Kind in [DriverState.Kind.GAIN, DriverState.Kind.PLAIN, DriverState.Kind.WIN,
			DriverState.Kind.TURN, DriverState.Kind.GAIN, DriverState.Kind.BUMP, DriverState.Kind.WIN,
			DriverState.Kind.BUMPED]:
		hud.ranking.show_mood(1, _state(kind))
		var happy: bool = kind == DriverState.Kind.GAIN or kind == DriverState.Kind.WIN
		eq(_faces(hud), [false, happy, false, false] as Array[bool], "faces while row 2 shows %d" % kind)


func test_only_the_face_changes_and_nothing_new_is_painted() -> void:
	var hud := await _hud(_session())
	var row := hud.ranking.rows[0]
	var plain := row.face.texture
	var before := [row.place_label.text, row.time_label.text, row.split_label.text, row.get_child_count(), row.size]
	hud.ranking.show_mood(0, _state(DriverState.Kind.GAIN))
	var happy := row.face.texture
	check(happy != plain, "the face is still the plain one")
	eq([row.place_label.text, row.time_label.text, row.split_label.text, row.get_child_count(), row.size], before,
		"the row beside its face")
	hud.ranking.show_mood(0, _state(DriverState.Kind.PLAIN))
	check(row.face.texture == plain, "the plain face was painted again")
	hud.ranking.show_mood(0, _state(DriverState.Kind.WIN))
	check(row.face.texture == happy, "the happy face was painted again")


# The hud reads each row's own driver from the view; a row that is rewritten meanwhile keeps laughing.
func test_the_rows_follow_their_own_drivers_on_the_screen() -> void:
	var session := _session()
	var view := View.new()
	await mount(view, Vector2i(1920, 1080))
	view.show_session(session)
	var hud := await _hud(session)
	var third := hud.ranking.rows[2].car
	view.reaction_of(third).show(DriverState.Kind.GAIN)
	hud.show_moods(view)
	eq(_faces(hud), [false, false, true, false] as Array[bool], "faces while the third car gains")
	hud.ranking.rows[2].time_label.text = "old"
	hud.refresh(session, 1.0)
	check(_laughs(hud.ranking.rows[2].face.texture), "a rewritten row lost its laugh before the next look")


func test_a_new_race_starts_plain() -> void:
	var hud := await _hud(_session())
	for i in 4:
		hud.ranking.show_mood(i, _state(DriverState.Kind.WIN))
	eq(_faces(hud), [true, true, true, true] as Array[bool], "all four won")
	hud.refresh(_session(), 0.0)
	eq(_faces(hud), [false, false, false, false] as Array[bool], "the next race")
