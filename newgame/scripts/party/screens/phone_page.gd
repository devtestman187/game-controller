## The phone's page in a party: today's player page, covered by the party's pages once a party message is there, or by
## the words for why this phone is turned away, or while the line is lost by the page that says it is looking. A host
## without a party keeps today's page. Who opens this page sets `player` up before adding it to the tree, and leaves on
## `left`.
extends Control

signal left
## What shows has changed: today's page, the words or the party's pages.
signal changed

const PlayerPage := preload("res://scripts/join/player_page.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")
const PhoneLobby := preload("res://scripts/party/screens/phone_lobby.gd")
const PhoneParty := preload("res://scripts/party/screens/phone_party.gd")
const LostPage := preload("res://scripts/party/screens/lost_page.gd")
const Fresh := preload("res://scripts/party/screens/fresh_guard.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const PhoneLook := preload("res://scripts/party/screens/phone_look.gd")
const PhoneColors := preload("res://scripts/party/phone_colors.gd")

const PARTY_ON_WORDS := "A party is on. Join the next one!"
const FULL_WORDS := "The party is full."
const VERSION_WORDS := "Update the game on both devices."
const GONE_WORDS := "The big screen went away"
## The reasons a big screen says goodbye with. One that is merely not found ends at the title instead.
const GONE: Array[String] = [Message.BYE_ENDED, Message.BYE_CLOSING]
## Shares of the safe height: the words' top and size.
const WORDS_TOP := 0.34
const WORDS_TEXT := 0.08

var player := PlayerPage.new()
## Where the lobby and the pages after Start go; shown while this phone is seated in a party.
var pages := PhoneParty.new()
var lobby: PhoneLobby = pages.lobby
## The picking page, over the lobby.
var look := PhoneLook.new()

var _cover := Control.new()
var _paper := Parts.paper()
var _words := Parts.line("Words", "")
var _back := Parts.main_button("Back", "Back")
var _lost := LostPage.new()
## When a press on the page in front counts.
var _fresh := Fresh.new()
## Whose player colors this phone shows.
var _colors := PhoneColors.new()
## The line of a party's phone is lost, from the loss until the party is told again.
var _looking := false
## The host of this join has said where its party is.
var _in_party := false
## This phone is in a party whose pages are the ones to show, though the picking page may stand over them.
var _seated := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(player)
	add_child(_cover)
	# Nothing under the cover can be touched.
	_paper.mouse_filter = Control.MOUSE_FILTER_STOP
	for node: Control in [_paper, pages, look, _words, _back, _lost]:
		_cover.add_child(node)
	pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pages.setup(player)
	look.client = player.client
	look.closed.connect(_on_look_closed)
	lobby.look_chosen.connect(_on_look_chosen)
	Parts.make_main(player.found_view.join_button)
	Parts.make_main(player.form.button)
	_back.pressed.connect(_leave)
	_lost.back.pressed.connect(_leave)
	player.client.state_changed.connect(_on_state)
	player.client.party_received.connect(_on_party)
	player.client.looks_received.connect(_on_looks)
	# After the player page's own, so the race controls have taken the message.
	player.client.race_received.connect(_on_race)
	_show("")


# Ahead of the GUI, and of the shell's own watch. The race controls get an event first and none takes it from here.
func _input(event: InputEvent) -> void:
	_watch()
	if _fresh.swallows(event):
		get_viewport().set_input_as_handled()


## Lets the pages' own time pass; the shell that holds this page calls it.
func pass_time(delta_s: float) -> void:
	_fresh.step(delta_s)
	_watch()
	look.pass_time(delta_s)


## Asked before the system's Back, which is no input event.
func swallows_back() -> bool:
	if look.visible:
		return look.swallows_back()
	_watch()
	return _fresh.press()


func _watch() -> void:
	var front := _front()
	# What was won is always seen: the end and the reward take no press for longer.
	var long := front == pages.ended or front == pages.reward
	_fresh.see(front, Fresh.END_FRESH_S if long else Fresh.FRESH_S)


## The page a press would land on; null on the steering page and the running game, while a name page hides this one, and
## on the picking page, which keeps its own watch.
func _front() -> Control:
	if not is_visible_in_tree() or look.visible or racing() or (player.race.driving() and not _cover.visible):
		return null
	if _lost.visible:
		return _lost
	if _words.visible:
		return _words
	return pages.front() if pages.visible else _join_front()


## Today's join page holds pages of its own: the typed address, the code for one host, else the search and its hosts.
func _join_front() -> Control:
	if player.form.visible:
		return player.form
	if not player.found_view.visible:
		return player
	return player.found_view.code if player.found_view.code.visible else player.found_view


func lay_out(area: Rect2) -> void:
	player.lay_out(area)
	_dress_join(area.size.y)
	_paper.size = get_viewport_rect().size
	pages.position = area.position
	pages.size = area.size
	pages.lay_out(Rect2(Vector2.ZERO, area.size))
	_lost.lay_out(area)
	look.lay_out(area)
	Parts.place_line(_words, area, WORDS_TOP, int(area.size.y * WORDS_TEXT))
	Parts.place(_back, Parts.main_rect(area), Parts.MAIN_TEXT, area)


## In a party, today's found hosts, code page and typing page wear the party's frames.
func _dress_join(high: float) -> void:
	var found := player.found_view
	var form := player.form
	for button: Button in [found.join_button, found.type_button, found.again_button] + found.host_buttons:
		Parts.frame(button, high)
	for button: Button in [form.button, form.again]:
		Parts.frame(button, high)
	for field: LineEdit in [found.code, form.address, form.code]:
		Parts.frame_field(field, high)


## Back from under a name page. While hidden, no game counted as on this page, and it may come back to one that is.
func uncover() -> void:
	visible = true
	_show_race()


## Whether today's page, or the words, are away and the party's pages are up, or the picking page over them.
func seated() -> bool:
	return _seated


## Whether a page with its own Back is up: the words for why this phone is out, or the lost line's.
func turned_away() -> bool:
	return _words.visible or _lost.visible


func _on_party(message: Message) -> void:
	_in_party = true
	_looking = false
	var recolored := _colors.told(message)
	_keep_face()
	pages.show_told(message)
	_show("")
	# Again, for a first message that found the pages not yet up.
	pages.refresh()
	# What was painted before this message: the race page's paper, and the picking page's cells.
	if recolored:
		player.race.repaint()
		look.tell()


func _on_looks(_message: Message) -> void:
	_keep_face()
	pages.show_looks()
	look.tell()


func _on_look_chosen() -> void:
	look.open()
	_place_pages()
	changed.emit()


func _on_look_closed() -> void:
	_place_pages()
	changed.emit()


## A page under the picking page is hidden, so that nothing of the lobby can be seen or pressed there.
func _place_pages() -> void:
	pages.visible = _seated and not look.visible


## The lost page's face is drawn while this phone is still seated, so it keeps the last look known.
func _keep_face() -> void:
	var seat := player.client.seat()
	_lost.show_seat(seat, Heads.own(player.client.looks(), seat))


func _on_race(_message: Message) -> void:
	_show_race()


func _on_state(state: JoinClient.State) -> void:
	_colors.state(state)
	# A new try at a host: what the last one said of a party is over.
	if state in [JoinClient.State.IDLE, JoinClient.State.NEEDS_CODE]:
		_in_party = false
	_looking = _in_party and _still_looking(state)
	# A lost line leaves no question open: the way back is to the plain page.
	if _looking:
		pages.pause.close()
	_show(_turned_away(state))
	if _looking and state == JoinClient.State.FAILED:
		# Later, as the client is still in the middle of saying it gave up.
		_leave.call_deferred()


## Whether this state is part of a lost line: from the loss, through the tries, to the welcome before the party is told.
## A line given up counts too, so that nothing else shows before the title.
func _still_looking(state: JoinClient.State) -> bool:
	if state in [JoinClient.State.RECONNECTING, JoinClient.State.CONNECTING]:
		return true
	if state == JoinClient.State.FAILED:
		return player.client.problem() == JoinClient.LOST
	return _looking and state in [JoinClient.State.JOINING, JoinClient.State.PLAYING]


## Why this phone is not in, in the plan's words; empty when today's page or the party's pages show.
func _turned_away(state: JoinClient.State) -> String:
	if state == JoinClient.State.WAITING:
		return PARTY_ON_WORDS
	if state != JoinClient.State.FAILED:
		return ""
	var why := player.client.problem()
	if why == Message.FULL:
		return FULL_WORDS
	if why == Message.WRONG_VERSION:
		return VERSION_WORDS
	return GONE_WORDS if _in_party and why in GONE else ""


func _show(words: String) -> void:
	var away := words != ""
	var up := _in_party and not _looking and player.client.state() == JoinClient.State.PLAYING
	_words.text = words
	_words.visible = away
	_back.visible = away
	_seated = up
	_lost.visible = _looking
	_cover.visible = away or up or _looking
	# Before the pages show, so that nothing under an open picking page takes the focus for a moment.
	look.follow(up and lobby.visible)
	_place_pages()
	_show_race()
	if away:
		_back.grab_focus()
	elif _looking:
		_lost.back.grab_focus()
	_watch()
	changed.emit()


## Whether the party's game is on this phone: today's race controls with "Pause" over them.
func racing() -> bool:
	return pages.racing()


## Whether this phone is seated and the party has left its lobby: such a page has no "Back".
func started() -> bool:
	return seated() and not lobby.visible


## A phone's Back after Start pauses the party, acts inside Pause, or at the party's end does nothing, instead of leaving.
## False before that. While the line is lost there is nothing to pause and Back leaves.
func pause_asked() -> bool:
	if _lost.visible:
		_leave()
		return true
	if not started():
		return false
	pages.back()
	return true


## The player page shows when nothing covers it, and in a game, where the paper gives way to its race controls.
func _show_race() -> void:
	player.visible = not _cover.visible or racing()
	_paper.visible = not (racing() and player.race.visible)


## Closing the client ends the asking; who opened the page takes it away.
func _leave() -> void:
	player.client.close()
	left.emit()
