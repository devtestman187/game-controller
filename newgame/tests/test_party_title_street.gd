## The party page and the street behind its title: taken over or made a piece a picture, freed behind the lobby's town
## and a phone page, made again when the title returns, at rest under other pages; and the work ahead waits for it.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const Gate := preload("res://scripts/party/screens/title_gate.gd")
const World := preload("res://scripts/title/title_world.gd")
const FakeWorld := preload("res://tests/title_fake_world.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const Message := preload("res://scripts/join/message.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const TitleName := preload("res://scripts/title/title_name.gd")

const SAFE := Rect2(62, 0, 832, 419)
## A town is built a piece a picture; far more pictures than it takes.
const TOWN_PICTURES := 900
## The name is made in about 20 pictures.
const NAME_PICTURES := 40

var page: Page
var made: Array[FakeWorld] = []
## Put back after each test, also one that stops in its middle.
var _real_grab := TitleName.grab


func unmount() -> void:
	page = null
	TitleName.grab = _real_grab
	super()


## Every street the page makes is a made-up one.
func _make_streets(show_over := true) -> void:
	made.clear()
	Gate.default_world = func() -> World:
		var world := FakeWorld.new()
		world.over = show_over
		made.append(world)
		return world


# The race's drivers and faces stay kept from one test to the next: a test that counts what is left makes them anew.
func _forget_the_race() -> void:
	DriverMesh.forget()
	Poses.forget()
	HeadPicture.forget()


func _open(kind := Page.Kind.BIG, given: World = null) -> void:
	page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = SAFE
	page.title_world = given
	await mount(page, Vector2i(956, 440))


func _paper() -> ColorRect:
	return page.get_node("Paper") as ColorRect


func _sky() -> ColorRect:
	return page.get_node_or_null("Sky") as ColorRect


func _pictures(count: int) -> void:
	for i in count:
		await tree.process_frame


func _until(done: Callable, at: String) -> void:
	for i in TOWN_PICTURES:
		if done.call():
			return
		await tree.process_frame
	check(false, "never " + at)


func test_a_street_handed_over_is_taken_in_the_same_picture_and_goes_on() -> void:
	_make_streets()
	var front := Node.new()
	var given := FakeWorld.new()
	given.pieces = 0
	given.turn = 4
	given.time_s = 3.25
	given.resting = false
	front.add_child(given)
	_mounted.append(front)
	tree.root.add_child(front)
	await _open(Page.Kind.BIG, given)
	eq(given.get_parent(), page, "the page's child now")
	eq(page.title_world, given, "the same street")
	eq(made.size(), 0, "none made")
	eq(given.begun, [] as Array[bool], "not begun again")
	check(given.time_s >= 3.25, "the clock went on, not back: %s" % given.time_s)
	eq(given.turn, 4, "turn")
	eq(given.name_sign, page.title.name_sign, "it moves this page's name")
	eq(given.laid, [SAFE, Title.name_rect(SAFE).end.y, Title.buttons_top(SAFE)], "laid out between name and buttons")
	check(_sky() == null or not _sky().visible, "no paper over a standing street")
	check(not _paper().visible, "the street is seen")
	check(given.visible and not given.resting, "it moves")


func test_without_a_street_the_paper_stays() -> void:
	await _open()
	eq(page.title_world, null, "none")
	check(_paper().visible, "paper")


func test_a_street_of_its_own_is_built_a_piece_a_picture_behind_the_sky_and_then_fades_in() -> void:
	made.clear()
	Gate.default_world = func() -> World:
		var world := FakeWorld.new()
		world.pieces = 8
		made.append(world)
		return world
	await _open()
	eq(made.size(), 1, "one made")
	var world := made[0]
	check(not world.is_built(), "not all in one picture")
	check(_sky() != null and _sky().visible and _sky().modulate.a == 1.0, "sky colored paper")
	check(_sky().color.b > _sky().color.r, "sky colored: %s" % _sky().color)
	check(_sky().get_index() < page.title.get_index(), "under the name and the buttons")
	check(page.title.name_sign.is_visible_in_tree(), "the name is there")
	await _until(world.is_built, "built")
	for i in range(1, world.piece_frames.size()):
		check(world.piece_frames[i] > world.piece_frames[i - 1], "two pieces in one picture: %s" % [world.piece_frames])
	await _until(func() -> bool: return not _sky().visible, "faded in")
	eq(world.begun, [false] as Array[bool], "calm at once")
	eq(world.turn, 0, "first turn")
	eq(world.name_sign, page.title.name_sign, "name")
	eq(world.laid, [SAFE, Title.name_rect(SAFE).end.y, Title.buttons_top(SAFE)], "laid out")
	check(not _paper().visible, "the street is seen")


func test_a_piece_that_waits_for_another_thread_is_not_run_before_it_can_be() -> void:
	made.clear()
	var there: Array[bool] = [false]
	Gate.default_world = func() -> World:
		var world := FakeWorld.new()
		world.first_waits_for = func() -> bool: return there[0]
		made.append(world)
		return world
	await _open()
	var world := made[0]
	await _pictures(5)
	eq(world.piece_frames.size(), 0, "no piece is run while the first one waits")
	check(_sky() != null and _sky().visible and _sky().modulate.a == 1.0, "the sky stays")
	there[0] = true
	await _until(world.is_built, "built")


func test_the_lobbys_town_frees_the_street_and_back_makes_the_next_one() -> void:
	_make_streets()
	await _open()
	var first := made[0]
	page.title.main.pressed.emit()
	check(first.resting and not first.visible, "at rest under the lobby at once")
	await _until(func() -> bool: return page.title_world == null, "freed")
	check(page.town.is_standing(), "freed only once the town stands")
	await _pictures(2)
	check(not is_instance_valid(first), "gone for good")
	eq(made.size(), 1, "no new one under the lobby")
	page.go_back()
	await _pictures(5)
	eq(made.size(), 2, "made again")
	eq(made[1].turn, 1, "the next toy's turn")
	eq(made[1].begun, [false] as Array[bool], "calm")
	eq(page.title_world, made[1], "the page's street")
	var streets := page.get_children().filter(func(n: Node) -> bool: return n is FakeWorld)
	eq(streets.size(), 1, "one street")


func test_a_tv_keeps_the_street_at_rest_until_its_town_stands() -> void:
	_make_streets()
	var given := FakeWorld.new()
	given.pieces = 0
	await _open(Page.Kind.TV, given)
	check(given.resting and not given.visible, "at rest under the lobby")
	await _until(func() -> bool: return page.title_world == null, "freed")
	eq(made.size(), 0, "none made under the lobby")


func test_a_phone_page_frees_the_street_and_back_makes_the_next_one() -> void:
	_make_streets()
	eq(NameFile.new().keep("Mia"), OK, "a kept name")
	await _open(Page.Kind.PHONE)
	page.title.main.pressed.emit()
	await _pictures(3)
	check(joining(page).phone != null, "the phone page is up")
	eq(page.title_world, null, "freed")
	page.go_back()
	await _pictures(3)
	eq(made.size(), 2, "made again")
	eq(made[1].turn, 1, "turn")


func test_the_street_rests_under_settings_and_is_the_same_after() -> void:
	_make_streets()
	await _open()
	var world := made[0]
	await _pictures(5)
	page.title.settings.pressed.emit()
	check(world.resting and not world.visible, "at rest under Settings, in the same picture")
	check(_paper().visible, "Settings is on paper")
	page.go_back()
	check(not world.resting and world.visible, "moves again, in the same picture")
	eq(page.title_world, world, "the same")
	eq(made.size(), 1, "not made again")


func test_a_new_color_set_builds_the_toys_again() -> void:
	_make_streets()
	await _open()
	await _pictures(5)
	page.title.settings.pressed.emit()
	PlayerColors.use(1)
	page.go_back()
	await _pictures(5)
	eq(made.size(), 2, "made again in the new colors")
	eq(made[1].turn, 0, "the same turn")


## The name's picture here is one color, the set's first at the moment it is read back: the picture shown tells its set.
func test_a_new_color_set_makes_the_name_again() -> void:
	_make_streets()
	# What the tests before left half made, with nothing to read back here, is done by then and is not to be used: the
	# game never forgets a name's picture, so its store is emptied from here.
	await _pictures(NAME_PICTURES)
	TitleName._kept.clear()
	TitleName.grab = func(view: SubViewport) -> Image:
		var image := Image.create_empty(view.size.x, view.size.y, false, Image.FORMAT_RGBA8)
		image.fill(PlayerColors.of(0))
		return image
	await _open()
	await _pictures(NAME_PICTURES)
	eq(_name_color(), PlayerColors.of_set(0, 0).to_html(false), "the name in everyone's colors")
	page.title.settings.pressed.emit()
	PlayerColors.use(1)
	page.go_back()
	await _pictures(NAME_PICTURES)
	eq(_name_color(), PlayerColors.of_set(1, 0).to_html(false), "the name in the new colors")


## The color of the finished name's picture on the title; "" while there is none.
func _name_color() -> String:
	for child: Node in page.title.name_sign.get_children():
		var still := child as TextureRect
		if still != null and still.texture != null:
			return still.texture.get_image().get_pixel(0, 0).to_html(false)
	return ""


func test_a_phones_remembered_toy_is_the_one_that_waves() -> void:
	for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG]:
		_make_streets()
		eq(JoinParty.new().wish(5, "bow", Callable()), OK, "a wished look")
		await _open(kind)
		var look := made[0].own_look
		if kind == Page.Kind.PHONE:
			check(look != null and look.color == 5 and look.hat == "bow", "the phone's own toy")
		else:
			eq(look, null, "only a phone has its own")
		unmount()


## The title stands for as long as nobody presses, and the look only changes on pages over it.
func test_a_standing_title_reads_the_look_s_file_no_more() -> void:
	_make_streets()
	var reads: Array[int] = [0]
	Gate.default_look = func() -> Message:
		reads[0] += 1
		return JoinParty.saved_look()
	await _open(Page.Kind.PHONE)
	await _pictures(5)
	reads[0] = 0
	await _pictures(60)
	eq(reads[0], 0, "reads in 60 pictures")
	page.title.settings.pressed.emit()
	eq(JoinParty.new().wish(5, "bow", Callable()), OK, "another look picked meanwhile")
	page.go_back()
	await _pictures(3)
	eq(reads[0], 1, "read again as the title comes back")
	check(made[1].own_look.color == 5 and made[1].own_look.hat == "bow", "and the street is built anew with it")
	Gate.default_look = JoinParty.saved_look


func test_without_a_remembered_look_no_toy_is_the_own_one() -> void:
	_make_streets()
	await _open(Page.Kind.PHONE)
	eq(made[0].own_look, null, "none")


func test_the_work_ahead_waits_for_the_show() -> void:
	_forget_the_race()
	_make_streets(false)
	await _open()
	var left := page.ahead.left()
	check(left > 0, "work to do")
	await _pictures(10)
	eq(page.ahead.left(), left, "nothing made during the show")
	made[0].over = true
	await _pictures(10)
	check(page.ahead.left() < left, "made after it: %d of %d" % [page.ahead.left(), left])
