## The phone's get-ready card shows the game that comes, Rally or Shape Race, each with its picture.
extends "res://tests/case.gd"

const Stage := preload("res://tests/party_phone_stage.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

var stage: Stage


func unmount() -> void:
	super()
	if stage != null:
		stage.free_parts()
		stage = null


func _card(kind: String) -> void:
	var said := Message.party()
	said.phase = "card"
	said.kind = kind
	said.game = 2
	said.games = 5
	stage.client.said = said
	stage.client.seen = Message.looks(PlayerLook.new(0, "cap"), "")
	stage.page.show_told(said)
	await settle()


## Its words and which pictures show: the cars, the arrows, the pieces.
func _shown() -> Array:
	var card := stage.page.card
	var words: Label = card.find_child("Kind", true, false)
	var out: Array = [words.text]
	for node_name: String in ["Cars", "Controls", "Pieces"]:
		out.append((card.find_child(node_name, true, false) as Control).visible)
	return out


func test_the_card_names_the_game_that_comes_with_its_picture() -> void:
	stage = Stage.new()
	await mount(stage.page, Vector2i(844, 390))
	stage.enter(Rect2(0, 0, 844, 390))
	await _card("shape")
	eq(_shown(), ["Shape Race", false, false, true], "a Shape Race")
	await _card("rally")
	eq(_shown(), ["Rally", true, true, false], "a Rally")
