## Where "Data sharing" comes up: over the title at the first start, before any way in, and again from Settings.
extends "res://tests/case.gd"

const Page := preload("res://scripts/party/screens/party_page.gd")
const Gate := preload("res://scripts/party/screens/sharing_gate.gd")
const SharingPage := preload("res://scripts/party/screens/sharing_page.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")
const TitleGate := preload("res://scripts/party/screens/title_gate.gd")
const FakeWorld := preload("res://tests/title_fake_world.gd")
const Graphics := preload("res://scripts/graphics.gd")
const SettingsPage := preload("res://scripts/party/screens/settings_page.gd")
const NameFile := preload("res://scripts/party/name_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FakeGpu := preload("res://tests/fake_gpu.gd")

const SIZE := Vector2i(844, 390)
const BIG := Vector2i(1280, 800)

## The street of the last page; only where a test asked for one with a show.
var _world: FakeWorld


## A first start: nothing is answered and nothing was put off.
func _start(kind: Page.Kind) -> Page:
	Gate.later_said = false
	return await _page(kind)


func _page(kind: Page.Kind) -> Page:
	var page: Page = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	page.kind = kind
	page.safe = Rect2(Vector2.ZERO, SIZE)
	page.has_touch = func() -> bool: return kind != Page.Kind.TV
	await mount(page, SIZE)
	return page


func _show_not_over() -> void:
	_world = FakeWorld.new()
	_world.over = false
	TitleGate.default_world = func() -> FakeWorld: return _world


func _seen(page: Page, node_name: String) -> Control:
	for node: Node in page.find_children(node_name, "", true, false):
		var control := node as Control
		if control != null and control.is_visible_in_tree() and not control.is_queued_for_deletion():
			return control
	return null


func _up(page: Page) -> bool:
	return _seen(page, "SharingPage") != null


func _press(page: Page, node_name: String) -> void:
	var button := _seen(page, node_name) as Button
	check(button != null, "a button " + node_name)
	if button != null:
		button.pressed.emit()
		await settle()


## Neither a party nor a join was opened.
func _nowhere(page: Page, what: String) -> void:
	check(page.host == null and not page.joining.is_open(), what + ": neither a party nor a join")


func test_the_first_start_shows_the_page_over_the_title() -> void:
	for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG]:
		var page := await _start(kind)
		check(_up(page), "the page at the first start, kind %d" % kind)
		check(_seen(page, "Later") != null, "with Later")
		check(_seen(page, "Host") == null, "the ways in are covered")
		unmount()


func test_the_page_waits_until_the_titles_show_is_over() -> void:
	_show_not_over()
	var page := await _start(Page.Kind.PHONE)
	check(not _up(page), "not while the show plays")
	_world.over = true
	await settle()
	check(_up(page), "once the show is over")


func test_a_press_on_a_way_in_before_the_answer_only_brings_the_page() -> void:
	for way: String in ["Join", "Play", "Host"]:
		_show_not_over()
		var page := await _start(Page.Kind.PHONE)
		await _press(page, way)
		check(_up(page), way + " brings the page")
		_nowhere(page, way)
		await _press(page, "Later")
		check(not _up(page) and _seen(page, way) != null, way + ": back to the title after Later")
		_nowhere(page, way + " after Later")
		unmount()


func test_a_tv_goes_to_its_lobby_after_later() -> void:
	var page := await _start(Page.Kind.TV)
	check(_up(page), "the page at the TV's first start")
	_nowhere(page, "before the answer")
	await _press(page, "Later")
	check(not _up(page) and page.host != null, "then the lobby, as ever")


func test_a_tv_waits_for_the_show_before_the_page() -> void:
	_show_not_over()
	var page := await _start(Page.Kind.TV)
	check(not _up(page), "not while the show plays")
	_nowhere(page, "while the show plays")
	_world.over = true
	await settle()
	check(_up(page), "once the show is over")


func test_later_is_not_asked_again_in_this_run() -> void:
	var page := await _start(Page.Kind.PHONE)
	await _press(page, "Later")
	unmount()
	var again := await _page(Page.Kind.PHONE)
	check(not _up(again), "not again")
	await _press(again, "Host")
	check(again.host != null, "and the way in works")


func test_back_at_the_first_start_is_later() -> void:
	var page := await _start(Page.Kind.PHONE)
	check(page.go_back(), "Back is used up")
	await settle()
	check(not _up(page) and _seen(page, "Join") != null, "the title again")
	check(Gate.later_said, "and it counts as Later")


func test_two_answers_are_not_asked_again() -> void:
	var page := await _start(Page.Kind.PHONE)
	await _press(page, "Crash_yes")
	await _press(page, "Stats_no")
	await _press(page, "Done")
	check(not _up(page) and _seen(page, "Join") != null, "Done goes to the title")
	unmount()
	var again := await _start(Page.Kind.PHONE)
	check(not _up(again), "not at the next start")


func test_never_over_a_join() -> void:
	Gate.later_said = true
	var page := await _page(Page.Kind.PHONE)
	await _press(page, "Join")
	Gate.later_said = false
	await settle()
	check(page.joining.is_open() and not _up(page), "no page over a join")


func test_a_saved_party_file_does_not_skip_the_page() -> void:
	var file := FileAccess.open(HostPage.default_save_path, FileAccess.WRITE)
	file.store_string("{}")
	file.close()
	var page := await _start(Page.Kind.TV)
	check(_up(page), "the page at the start of a TV with a saved party")
	_nowhere(page, "before the answer")


func test_settings_has_the_button_and_back_returns() -> void:
	for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG, Page.Kind.TV]:
		Gate.later_said = true
		var page := await _page(kind)
		if kind == Page.Kind.TV:
			page.go_back()
			await settle()
		await _press(page, "Settings")
		for by_button: bool in [true, false]:
			await _press(page, "DataSharing")
			check(_up(page) and _seen(page, "ControllerId") != null, "the page with the id, kind %d" % kind)
			if by_button:
				await _press(page, "Back")
			else:
				check(page.go_back(), "the system's Back is used up")
				await settle()
			check(not _up(page) and _seen(page, "DataSharing") != null, "Settings again, kind %d" % kind)
		unmount()


## The remote's way: Tab's ring goes through every button of the page.
func test_the_button_is_in_the_focus_ring_of_settings() -> void:
	Gate.later_said = true
	var page := await _page(Page.Kind.BIG)
	await _press(page, "Settings")
	var start := page.get_viewport().gui_get_focus_owner()
	var at := start
	var names: Array[String] = []
	for i in 30:
		at = at.find_next_valid_focus()
		names.append(str(at.name))
		if at == start:
			break
	check(names.has("DataSharing"), "in the ring, got %s" % [names])


func test_not_offered_has_no_button_and_no_page() -> void:
	SharingPage.can_crash = func() -> bool: return false
	SharingPage.can_stats = func() -> bool: return false
	for kind: Page.Kind in [Page.Kind.PHONE, Page.Kind.BIG]:
		var page := await _start(kind)
		check(not _up(page), "no page, kind %d" % kind)
		await _press(page, "Settings")
		check(_seen(page, "DataSharing") == null, "no button, kind %d" % kind)
		unmount()


## On a big screen "Data sharing" takes the row of the last switch, beside it and not over it, so no row is added.
func test_big_screen_data_sharing_shares_the_switch_row() -> void:
	var tuning := FakeGraphicsFile.new()
	var graphics := Graphics.new(tuning, func() -> float: return 60.0, Graphics.Kind.MOBILE,
		FakeGpu.new("metal", "mobile", true))
	var page := SettingsPage.new(false, graphics, FakeRaceFile.new(), tuning, NameFile.new())
	await mount(page, BIG)
	page.lay_out(Rect2(Vector2.ZERO, Vector2(BIG)))
	page.show_page()
	var upscale := page.find_child("Upscale", true, false) as Button
	var sharing := page.find_child("DataSharing", true, false) as Button
	check(upscale != null and upscale.visible, "the picture switch is shown on a big screen")
	check(sharing != null and sharing.visible, "Data sharing is shown")
	if upscale == null or sharing == null:
		return
	eq(sharing.position.y, upscale.position.y, "the same row as the switch")
	check(sharing.position.x >= upscale.position.x + upscale.size.x, "beside the switch, not over it: at x %s" % sharing.position.x)
