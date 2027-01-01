## When the page "Data sharing" stands over the shell: at the first start over the title, before any way in, and from
## Settings. "Later", also by Back, is for this run of the app.
extends RefCounted

## A page was added and has to be placed.
signal added
## The way in that waited for the answer, to be asked for again.
signal resumed(way: StringName)

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Pages := preload("res://scripts/party/screens/shell_pages.gd")
const SharingPage := preload("res://scripts/party/screens/sharing_page.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")

## "Later" was chosen since the app started: not asked again before the next start.
static var later_said := false

## Set before the first way in is asked: a TV asks for its own by itself and shows the address as words.
var tv := false
var title: Title
## Null unless open.
var page: SharingPage

var _shell: Control
## What the page covers, and what takes the focus back there.
var _behind: Control
var _refocus: Callable
var _from_settings := false
## The TV's way in that waits for the answer; &"" for none.
var _way: StringName = &""
## Nothing is left to ask: the answers only grow, so the file is not read again.
var _settled := false


func _init(shell: Control) -> void:
	_shell = shell


## Whether the first start still has its question.
static func due() -> bool:
	return not later_said and SharingPage.offered() and SharingPage.needed()


## A way in was asked for; true while the question stands in front of it. A press brings the page at once and does no
## more. A TV's own way in waits for the title's show (follow()) and goes on after the answer.
func holds(way: StringName) -> bool:
	if page != null:
		return true
	if not due():
		return false
	if not tv:
		_open_first()
		return true
	# A saved party goes on first: never a page between it and its players.
	if FileAccess.file_exists(HostPage.default_save_path):
		return false
	_way = way
	return true


## Each picture: the page comes up once the title is in front and its show is over.
func follow(show_over: bool) -> void:
	if _settled or later_said or page != null or not (show_over and title.visible):
		return
	if due():
		_open_first()
		return
	_settled = true
	_resume()


func open(behind: Control, refocus: Callable, from_settings: bool) -> void:
	_behind = behind
	_refocus = refocus
	_from_settings = from_settings
	behind.visible = false
	page = SharingPage.new(from_settings, tv)
	page.name = "SharingPage"
	page.done.connect(_close)
	page.later.connect(_say_later)
	page.back_chosen.connect(_close)
	Pages.open(_shell, page)
	added.emit()
	page.show_page()


## Back: to Settings, or at the first start the same as "Later". False when not open.
func go_back() -> bool:
	if page == null:
		return false
	if _from_settings:
		_close()
	else:
		_say_later()
	return true


## The party starts under it.
func drop() -> void:
	if page != null:
		Pages.close(page)
		page = null


func lay_out(area: Rect2) -> void:
	if page != null:
		page.lay_out(area)


func _open_first() -> void:
	open(title, title.main.grab_focus, false)


func _say_later() -> void:
	later_said = true
	_close()


func _close() -> void:
	drop()
	_behind.visible = true
	_refocus.call()
	_resume()


func _resume() -> void:
	var way := _way
	_way = &""
	if way != &"":
		resumed.emit(way)
