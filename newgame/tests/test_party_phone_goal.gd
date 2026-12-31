## The phone's goal page, at the start of a party, against a real party host over loopback: the own house, the goal in
## large words over it, and "Go on" for the leader.
extends "res://tests/party_phone_case.gd"

const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")

const LONG_MS := 600000
## Far more pictures than one lot's steps.
const PICTURES := 400
const WORDS := "Build the tallest trophy tower!"
## The goal is what the whole party is about: at least this large on the two phones, twice the reading floor and more.
const FLOOR_PX := 36
const TWO_PHONES: Array[int] = [0, 1]


func _lot() -> PhoneLot:
	return _phone().pages.lot


func _to_goal(screen: Array, leads := true) -> void:
	await _in_lobby(screen, 5, leads)
	hosting.party.goal_length_ms = LONG_MS
	hosting.ask(Asks.What.START, hosting.party.turn)
	await _heard()
	eq(hosting.party.phase, Party.Phase.GOAL, "goal")
	for i in PICTURES:
		if _lot().is_standing():
			return
		await tree.process_frame
	check(false, "the lot stands")


## Where the toy is on the screen.
func _toy_box() -> Rect2:
	var toy := _lot().view.get_node_or_null("Built/Lot0/Toy") as Node3D
	var out := Rect2()
	if toy == null:
		return out
	var camera := _lot().view.camera
	for node: Node in toy.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var bounds := mesh.get_aabb()
		for i in 8:
			var at := camera.unproject_position(mesh.global_transform * bounds.get_endpoint(i))
			out = out.expand(at) if out.has_area() else Rect2(at, Vector2(0.01, 0.01))
	return out


func _goal_at(screen: Array, leads: bool) -> void:
	await _to_goal(screen, leads)
	var size: Vector2i = screen[0]
	var at := "%dx%d, leads %s" % [size.x, size.y, leads]
	eq(_words("GoalWords"), WORDS, "words " + at)
	var words := _seen("GoalWords") as Label
	if words == null:
		return
	var px := words.get_theme_font_size("font_size")
	check(px >= FLOOR_PX, "%s: %d px under %d" % [at, px, FLOOR_PX])
	var found: Dictionary = Readability.check(shell, Vector2(size))
	var faults: Array[String] = found.faults
	eq(faults, [] as Array[String], "readable " + at)
	var plate := (_seen("GoalWordsCard") as Control).get_global_rect()
	check(plate.position.y < size.y * 0.1, "%s: at the top %s" % [at, plate])
	var wide := words.get_theme_font("font").get_string_size(WORDS, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	check(plate.size.x >= wide and plate.has_point(words.get_global_rect().get_center()), "on a plate " + at)
	var toy := _toy_box()
	check(toy.has_area() and Rect2(Vector2.ZERO, Vector2(size)).encloses(toy), "%s: the toy is seen %s" % [at, toy])
	check(not plate.intersects(toy), "%s: the plate %s covers the toy %s" % [at, plate, toy])
	var go_on := _seen("GoOn")
	eq(go_on != null, leads, "the button is the leader's " + at)
	if go_on != null:
		eq(go_on.get("text"), "Continue", "its words")
		var button := go_on.get_global_rect()
		check(not button.intersects(toy), "%s: the button %s covers the toy %s" % [at, button, toy])


func test_the_leader_reads_the_goal_over_their_house() -> void:
	for i in TWO_PHONES:
		await _goal_at(SCREENS[i], true)
		unmount()


func test_the_others_read_it_without_a_button() -> void:
	for i in TWO_PHONES:
		await _goal_at(SCREENS[i], false)
		unmount()


## One phone with a big screen has no other tower to beat: the phone says what the big screen says.
func test_a_phone_alone_at_a_big_screen_reads_the_crown_goal() -> void:
	for i in TWO_PHONES:
		await _in_lobby(SCREENS[i], 5, true)
		hosting.party.players.remove_at(1)
		hosting.party.goal_length_ms = LONG_MS
		hosting.ask(Asks.What.START, hosting.party.turn)
		await _heard()
		eq([hosting.party.phase, hosting.party.players.size()], [Party.Phase.GOAL, 1], "one player at the goal")
		eq(_words("GoalWords"), "Build up to the crown!", "words %s" % [SCREENS[i][0]])
		var words := _seen("GoalWords") as Label
		if words != null:
			check(words.get_theme_font_size("font_size") >= FLOOR_PX, "%d px" % words.get_theme_font_size("font_size"))
		var found: Dictionary = Readability.check(shell, Vector2(SCREENS[i][0]))
		var faults: Array[String] = found.faults
		eq(faults, [] as Array[String], "readable %s" % [SCREENS[i][0]])
		unmount()


func test_go_on_goes_to_the_first_card() -> void:
	await _to_goal(SCREENS[0])
	# Past the goal's first moment, in which "Next" does nothing.
	settle(40)
	await _heard()
	var go_on := _seen("GoOn") as Button
	check(go_on != null, "a button")
	if go_on == null:
		return
	go_on.pressed.emit()
	await _heard()
	eq(hosting.party.phase, Party.Phase.CARD, "card")


func test_pause_covers_the_goal_page() -> void:
	await _to_goal(SCREENS[0])
	hosting.ask(Asks.What.PAUSE, hosting.party.turn)
	await _heard()
	check(hosting.party.paused, "paused")
	eq(_words("GoalWords"), "", "no words under Pause")
	check(_seen("GoOn") == null, "no button under Pause")
	check(not _lot().visible, "the house is put away")
