## The phone's teams page: "Pick a side!", two halves, the heads of who is there, a tap that changes sides or, on a
## full side, makes its heads nod, and "I'm ready". A client that says what the test tells it.
extends "res://tests/case.gd"

const Stage := preload("res://tests/party_phone_stage.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Readability := preload("res://tests/readability.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

## The screens of the job, the third with its notch of 62 px at each side.
const SCREENS: Array = [
	[Vector2i(640, 356), Rect2(0, 0, 640, 356)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(1280, 800), Rect2(0, 0, 1280, 800)],
]
## A child's finger, and the least room between two buttons.
const MIN_HIGH := 48.0
const MIN_GAP := 8.0
## The hop from one half to the other.
const HOP_S := 0.25
const NEAR := 0.5

var stage: Stage
var vp: SubViewport


func unmount() -> void:
	super()
	if stage != null:
		stage.free_parts()
		stage = null


## The page in the teams phase. This phone's color is 0; `picks` has a character a color.
func _teams(picks: String, lead := false, screen: Array = SCREENS[0], ready := false) -> void:
	stage = Stage.new()
	vp = await mount(stage.page, screen[0])
	# The paper the phone's shell lays behind its party pages, for the contrast of the words.
	var paper := Parts.paper()
	paper.size = Vector2(screen[0])
	vp.add_child(paper)
	vp.move_child(paper, 0)
	stage.enter(screen[1])
	stage.page.teams.set_process(false)
	_tell(picks, lead, ready)
	await settle()


func _tell(picks: String, lead := false, ready := false, paused := false) -> void:
	var said := Message.party()
	said.phase = "teams"
	said.kind = "shape"
	said.lead = lead
	said.ready = ready
	said.can_start = true
	said.paused = paused
	stage.client.said = said
	stage.client.seen = Message.looks(PlayerLook.new(0, "cap"), "--------", picks)
	stage.page.show_told(said)


func _node(node_name: String) -> Control:
	return stage.page.teams.find_child(node_name, true, false) as Control


func _box(node_name: String) -> Rect2:
	return _node(node_name).get_global_rect()


## Whether the head of this color stands within the half.
func _in_half(color: int, half: String) -> bool:
	return _box(half).grow(NEAR).has_point(_box("Head%d" % color).get_center())


func _press(node_name: String) -> void:
	(_node(node_name) as Button).pressed.emit()


func test_the_page_shows_the_title_the_sides_and_ready() -> void:
	await _teams("01------")
	check(stage.page.teams.visible, "the teams page")
	eq((_node("PickASide") as Label).text, "Pick a side!", "title")
	eq([(_node("SideLeft") as Label).text, (_node("SideRight") as Label).text], ["Left", "Right"], "the sides")
	eq((_node("TeamReady") as Button).text, "I'm ready", "the button")
	check(not _node("TeamStart").visible, "only the leader has Start")
	eq(stage.page.front(), stage.page.teams as Control, "a press lands on it")


func test_your_head_is_large_in_your_half_and_the_others_stand_in_theirs() -> void:
	# Color 0 is this phone, on Right; colors 1 and 2 are on Left and Right.
	await _teams("101-----")
	check(_in_half(0, "HalfRight"), "mine on the right")
	check(_in_half(1, "HalfLeft"), "color 1 on the left")
	check(_in_half(2, "HalfRight"), "color 2 on the right")
	check(_box("Head0").size.y > _box("Head1").size.y * 1.3, "mine is large: %s" % _box("Head0").size)
	# A child finds their own head at a glance.
	check(_box("Head0").size.y >= _box("HalfLeft").size.y * 0.45, "mine fills the half: %s of %s" % [
			_box("Head0").size, _box("HalfLeft").size])
	check(_node("Head3") == null or not _node("Head3").visible, "nobody has color 3")


func test_a_tap_on_the_other_half_asks_and_the_head_hops_over() -> void:
	await _teams("0-------")
	_press("HalfRight")
	eq(stage.client.asked, ["pick_1"] as Array[String], "asked")
	check(_in_half(0, "HalfLeft"), "not before the big screen says so")
	var from := _box("Head0").get_center()
	_tell("1-------")
	stage.page.teams.advance(HOP_S / 2.0)
	var between := _box("Head0").get_center()
	check(between.x > from.x + NEAR, "on its way: %s from %s" % [between, from])
	check(not _in_half(0, "HalfRight") or between.x < _box("HalfRight").get_center().x, "not there yet")
	stage.page.teams.advance(HOP_S / 2.0)
	check(_in_half(0, "HalfRight"), "there after 0.25 s")


func test_a_tap_on_your_own_half_asks_nothing() -> void:
	await _teams("0-------")
	_press("HalfLeft")
	eq(stage.client.asked, [] as Array[String], "nothing")


func test_a_full_side_moves_nobody_and_its_two_heads_nod() -> void:
	# Mine and color 3 on Left, colors 1 and 2 on Right: two a side is full.
	await _teams("0110----")
	var mine := _box("Head0").position
	var one := _box("Head1").position
	var two := _box("Head2").position
	_press("HalfRight")
	stage.page.teams.advance(0.1)
	eq(_box("Head0").position, mine, "mine stays")
	check(_box("Head1").position.y > one.y + NEAR and _box("Head2").position.y > two.y + NEAR, "both nod")
	stage.page.teams.advance(1.0)
	eq([_box("Head1").position, _box("Head2").position], [one, two], "and stand again")
	# The ask still goes out: two who both tap trade places.
	eq(stage.client.asked, ["pick_1"] as Array[String], "asked")


func test_a_side_with_room_does_not_nod() -> void:
	await _teams("01-0----")
	var one := _box("Head1").position
	_press("HalfRight")
	stage.page.teams.advance(0.1)
	eq(_box("Head1").position, one, "no nod")


func test_ready_says_ready_and_takes_it_back() -> void:
	await _teams("0-------")
	_press("TeamReady")
	_tell("0-------", false, true)
	eq((_node("TeamReady") as Button).text, "Ready", "told ready")
	_press("TeamReady")
	eq(stage.client.asked, ["ready", "unready"] as Array[String], "both asks")


func test_the_leader_starts() -> void:
	await _teams("0-------", true)
	check(_node("TeamStart").visible, "Start")
	_press("TeamStart")
	eq(stage.client.asked, ["start"] as Array[String], "asked")


func test_pause_lies_over_the_teams_page() -> void:
	await _teams("0-------")
	_tell("0-------", false, false, true)
	check(not stage.page.teams.visible and stage.page.pause.visible, "Pause in its place")


func test_the_page_fits_every_screen() -> void:
	for screen: Array in SCREENS:
		await _teams("0101----", true, screen)
		var safe: Rect2 = screen[1]
		var what := str(screen[0])
		var buttons: Array[String] = ["HalfLeft", "HalfRight", "TeamReady", "TeamStart"]
		for a in buttons:
			check(safe.grow(NEAR).encloses(_box(a)), "%s: %s %s out of %s" % [what, a, _box(a), safe])
			check(_box(a).size.y >= MIN_HIGH, "%s: %s is %s high" % [what, a, _box(a).size.y])
			for b in buttons:
				if a < b:
					check(not _box(a).grow(MIN_GAP / 2.0 - 0.01).intersects(_box(b).grow(MIN_GAP / 2.0 - 0.01)),
						"%s: %s and %s are under 8 apart" % [what, a, b])
		for color in 4:
			check(safe.grow(NEAR).encloses(_box("Head%d" % color)), "%s: head %d" % [what, color])
		var found: Dictionary = Readability.check(vp, Vector2(screen[0]))
		eq(found.faults, [] as Array[String], what)
		# Title, two sides, two buttons.
		eq(found.seen, 5, what + ": texts")
		unmount()
