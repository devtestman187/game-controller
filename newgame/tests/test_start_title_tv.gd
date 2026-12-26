## The TV's start: the title without buttons and a small bar, and then on to the lobby, exactly once.
extends "res://tests/title_front_case.gd"


func test_no_buttons_and_a_bar_that_follows_the_reader() -> void:
	var page := await app(TitleFront.Kind.TV)
	if page.front == null:
		check(false, "no title in front")
		return
	for name: String in ["Host", "Settings", "TestPages"]:
		check(not button(page, name).visible, name + " is not seen")
	var bar := page.front.find_child("Bar", false, false) as Control
	check(bar != null, "a bar")
	if bar == null:
		return
	var fill := bar.get_child(0) as Control
	held.got = 2
	await settle()
	var half := fill.size.x
	let_in()
	await settle()
	check(half > 0.0 and is_equal_approx(half * 2.0, fill.size.x), "half %s, whole %s" % [half, fill.size.x])
	check(bar.position.y > SCREEN.y * 0.85 and bar.size.x < SCREEN.x * 0.4, "small, at the bottom: %s" % bar.get_rect())


func test_code_first_then_the_show_goes_on_once() -> void:
	var page := await app(TitleFront.Kind.TV)
	var street := world
	let_in()
	for i in 6:
		await tree.process_frame
	eq(parties.size(), 0, "the show is not over")
	check(page.get_node_or_null("UnderPaper") == null and _cover(page) == null, "nothing is drawn while it plays")
	street.over = true
	await until(func() -> bool: return not parties.is_empty())
	await settle()
	eq(parties.size(), 1, "once")


func test_the_show_first_then_the_code_goes_on_once() -> void:
	await app(TitleFront.Kind.TV)
	world.over = true
	for i in 6:
		await tree.process_frame
	eq(parties.size(), 0, "the code is out")
	let_in()
	await until(func() -> bool: return not parties.is_empty())
	await settle()
	eq(parties.size(), 1, "once")


func test_the_effects_are_drawn_under_the_paper_before_the_lobby() -> void:
	var page := await app(TitleFront.Kind.TV)
	let_in()
	world.over = true
	await until(func() -> bool: return _cover(page) != null)
	check(_cover(page) != null, "a cover over the title")
	eq(parties.size(), 0, "the lobby comes after it")
	await until(func() -> bool: return not parties.is_empty())
	await settle()
	eq(parties.size(), 1, "then the lobby")
	check(page.get_node_or_null("UnderPaper") == null, "and it is not drawn again")


func test_ok_before_the_code_goes_on_as_soon_as_it_is_in_and_twice_is_once() -> void:
	var page := await app(TitleFront.Kind.TV)
	ok(page)
	ok(page)
	for i in 6:
		await tree.process_frame
	eq(parties.size(), 0, "the code is out")
	let_in()
	await until(func() -> bool: return not parties.is_empty())
	await settle()
	eq(parties.size(), 1, "once, without the show's end")


func test_ok_after_the_code_goes_on_at_once() -> void:
	var page := await app(TitleFront.Kind.TV)
	let_in()
	await settle()
	eq(parties.size(), 0, "the show plays")
	ok(page)
	await until(func() -> bool: return not parties.is_empty())
	eq(parties.size(), 1, "OK cuts it short")


func test_back_during_the_show_leaves_the_app() -> void:
	var page := await app(TitleFront.Kind.TV)
	page.go_back()
	eq(quits, 1, "left")
	eq(parties.size(), 0, "no lobby")


func test_back_on_the_way_to_the_lobby_does_not_leave_the_app() -> void:
	var page := await app(TitleFront.Kind.TV)
	let_in()
	ok(page)
	await until(func() -> bool: return _cover(page) != null or not parties.is_empty())
	check(_cover(page) != null, "under the paper")
	page.go_back()
	eq(quits, 0, "stays")
	await until(func() -> bool: return not parties.is_empty())
	eq(parties.size(), 1, "the lobby comes")


func test_back_from_the_lobby_stays_on_the_title() -> void:
	var page := await app(TitleFront.Kind.TV)
	let_in()
	world.over = true
	await until(func() -> bool: return not parties.is_empty())
	await settle()
	if parties.size() != 1:
		check(false, "no lobby")
		return
	past_fresh(parties[0])
	page.go_back()
	for i in 6:
		await tree.process_frame
	var shown: Control = parties[0].get("title")
	check(shown.visible, "the title")
	eq(parties[0].get("host"), null, "no lobby again")
	eq(parties.size(), 1, "the same page")
	check(page.front == null, "no front again")


func _cover(page: Start) -> Node:
	return null if page.front == null else page.front.find_child("UnderPaper", false, false)
