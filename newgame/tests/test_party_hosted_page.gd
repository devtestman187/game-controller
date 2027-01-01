## The one hookup of the big screen's pages to their host: whom a picture reaches, in which order, and that nobody else
## connects a page to it.
extends "res://tests/case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const HostedPage := preload("res://scripts/party/screens/hosted_page.gd")
const SCREENS := "res://scripts/party/screens"
## Who may listen to the host: the base of its pages, the shell, and the sounds.
const LISTENERS: Array[String] = ["hosted_page.gd", "party_page.gd", "race_ear.gd"]


class Shown extends HostedPage:
	var heard: Array[String] = []
	var refreshes := 0

	func _init(called: String, by: Array[String]) -> void:
		name = called
		heard = by

	func show_host(host: HostPage) -> void:
		_listen_to(host)

	func refresh() -> void:
		refreshes += 1
		heard.append(str(name))


var _host: HostPage
var _stage: Control
var _heard: Array[String] = []


func unmount() -> void:
	super()
	if _host != null:
		_host.free()
		_host = null


func _open() -> void:
	_host = HostPage.new()
	_stage = Control.new()
	_heard.clear()
	await mount(_stage, SIZES[0])


func _page(called: String) -> Shown:
	var page := Shown.new(called, _heard)
	_stage.add_child(page)
	page.show_host(_host)
	return page


func test_every_page_hears_a_picture_once_in_the_order_they_came() -> void:
	await _open()
	_page("First")
	_page("Second")
	_host.stepped.emit()
	eq(_heard, ["First", "Second"] as Array[String], "one picture")


## The shell listens before the pages and closes them as the party goes on.
func test_a_page_closed_in_this_picture_is_not_refreshed_by_it() -> void:
	await _open()
	var pages: Array[Shown] = []
	_host.stepped.connect(func() -> void: _stage.remove_child(pages[0]))
	pages.append(_page("Closed"))
	_page("Stays")
	_host.stepped.emit()
	eq(_heard, ["Stays"] as Array[String], "the picture that closed it")
	pages[0].free()


func test_a_page_that_left_listens_to_nobody() -> void:
	await _open()
	var page := _page("Gone")
	eq(_host.stepped.get_connections().size(), 1, "while it stands")
	_stage.remove_child(page)
	eq(_host.stepped.get_connections().size(), 0, "once it left")
	page.free()


func test_covering_shows_what_waited_once_for_each_change() -> void:
	await _open()
	var page := _page("Under")
	for covered: bool in [true, true, false, false]:
		page.covered = covered
	# Over it once, away once.
	eq(page.refreshes, 2, "refreshes")


func test_no_page_connects_itself_to_the_host() -> void:
	var by_hand: Array[String] = []
	for file in DirAccess.get_files_at(SCREENS):
		if file.ends_with(".gd") and not LISTENERS.has(file) \
				and FileAccess.get_file_as_string(SCREENS.path_join(file)).contains("host.stepped.connect("):
			by_hand.append(file)
	eq(by_hand, [] as Array[String], "pages that connect by hand")
