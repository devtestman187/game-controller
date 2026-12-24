## The phone's page in a party: today's player page, covered by the party's pages once a party message is there, or by
## the words for why this phone is turned away. A host without a party keeps today's page. Who opens this page sets
## `player` up before adding it to the tree, and leaves on `left`.
extends Control

signal left

const PlayerPage := preload("res://scripts/join/player_page.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const Parts := preload("res://scripts/party/screens/party_parts.gd")

const PARTY_ON_WORDS := "A party is on. Join the next one!"
const FULL_WORDS := "The party is full."
const VERSION_WORDS := "Update the game on both devices."
const GONE_WORDS := "The big screen went away"
## The reasons a seated phone's line ends with: the host is gone.
const GONE: Array[String] = [JoinClient.LOST, Message.BYE_ENDED, Message.BYE_CLOSING]
## Shares of the safe height: the words' top and size.
const WORDS_TOP := 0.34
const WORDS_TEXT := 0.08

var player := PlayerPage.new()
## Where the lobby and the pages after Start go; shown while this phone is seated in a party.
var pages := Control.new()

var _cover := Control.new()
var _paper := Parts.paper()
var _words := Parts.line("Words", "")
var _back := Parts.main_button("Back", "Back")
## The host of this join has said where its party is.
var _in_party := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(player)
	add_child(_cover)
	# Nothing under the cover can be touched.
	_paper.mouse_filter = Control.MOUSE_FILTER_STOP
	for node: Control in [_paper, pages, _words, _back]:
		_cover.add_child(node)
	pages.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.pressed.connect(_leave)
	player.client.state_changed.connect(_on_state)
	player.client.party_received.connect(_on_party)
	_show("")


func lay_out(area: Rect2) -> void:
	player.lay_out(area)
	_paper.size = get_viewport_rect().size
	pages.position = area.position
	pages.size = area.size
	Parts.place_line(_words, area, WORDS_TOP, int(area.size.y * WORDS_TEXT))
	Parts.place(_back, Parts.main_rect(area), Parts.MAIN_TEXT, area)


func _on_party(_message: Message) -> void:
	_in_party = true
	_show("")


func _on_state(state: JoinClient.State) -> void:
	# A new try at a host: what the last one said of a party is over.
	if state in [JoinClient.State.IDLE, JoinClient.State.NEEDS_CODE]:
		_in_party = false
	_show(_turned_away(state))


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
	var seated := _in_party and player.client.state() == JoinClient.State.PLAYING
	_words.text = words
	_words.visible = away
	_back.visible = away
	pages.visible = seated
	_cover.visible = away or seated
	player.visible = not _cover.visible
	if away:
		_back.grab_focus()


## Closing the client ends the asking; who opened the page takes it away.
func _leave() -> void:
	player.client.close()
	left.emit()
