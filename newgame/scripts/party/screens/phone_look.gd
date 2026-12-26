## The picking page over a phone's lobby: it opens by itself the first time this phone is in the lobby of a join, again
## from one's own toy, and closes when the lobby is left. A pick goes to the host; the looks that come are followed.
extends Control

## "Done" or the system's Back closed the page.
signal closed
signal change_name

const LookPage := preload("res://scripts/party/screens/look_page.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const Names := preload("res://scripts/party/party_names.gd")

## Set before the page is used; picks go through it.
var client: JoinClient

var _paper := Parts.paper()
var _page := LookPage.new()
## The page has opened by itself; a later lobby or a new link does not force it open again.
var _offered := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	# Nothing under the page can be touched.
	_paper.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_paper)
	_page.name = "LookPage"
	add_child(_page)
	_page.picked.connect(_on_picked)
	# A pick is sent as it is made, so "Done" is no more than the system's Back.
	_page.done.connect(close)
	_page.change_name.connect(change_name.emit)


## Whether the phone is in the lobby: the page shows there once by itself, and nowhere else.
func follow(in_lobby: bool) -> void:
	if not in_lobby:
		visible = false
	elif not _offered:
		open()


func open() -> void:
	_offered = true
	visible = true
	_page.show_look(Heads.own(client.looks(), client.seat()))
	tell()
	_page.open()


## One step back, to the lobby. False while the page is away.
func close() -> bool:
	if not visible:
		return false
	visible = false
	closed.emit()
	return true


## The name this phone is shown by, and the host's looks, if any have come.
func tell() -> void:
	_page.show_name(Names.from_wire(client.wire_name()))
	var looks := client.looks()
	if looks != null:
		_page.tell(looks)


## In the holder's coordinates.
func lay_out(area: Rect2) -> void:
	# The gate also lays out while the shell is leaving the tree.
	if is_inside_tree():
		_paper.size = get_viewport_rect().size
	_page.lay_out(area)


func pass_time(delta_s: float) -> void:
	_page.pass_time(delta_s)


func swallows_back() -> bool:
	return _page.swallows_back()


func _on_picked(color: int, hat: String, animal: String, face: String) -> void:
	var error := client.wish_look(color, hat, animal, face)
	# Sent all the same; only the next start of the app would not know it.
	if error != OK:
		push_warning("The look was not kept: error %d" % error)
