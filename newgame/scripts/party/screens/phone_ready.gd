## The two buttons at the foot of a phone's lobby and teams page: "I'm ready", and beside it Start for the leader. The
## page adds them to itself, places them and tells them the party's last message; they ask through its client.
extends RefCounted

const Parts := preload("res://scripts/party/screens/party_parts.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")

const READY_WORDS := "Ready"
const NOT_READY_WORDS := "I'm ready"

var client: JoinClient
var go: Button
var start: Button

var _turn := 0
var _ready_told := false


func _init(go_name: String, start_name: String) -> void:
	go = Parts.main_button(go_name, NOT_READY_WORDS)
	start = Parts.button(start_name, "Start")
	start.visible = false
	go.pressed.connect(_on_go)
	start.pressed.connect(_on_start)


## "I'm ready" where every page has its main button, Start in the room right of it, `gap` px from it and the edge.
func lay_out(area: Rect2, gap: float) -> void:
	var main := Parts.main_rect(area)
	Parts.place(go, main, Parts.MAIN_TEXT, area)
	var left := main.end.x + gap
	Parts.place(start, Rect2(left, main.position.y, area.end.x - gap - left, main.size.y), Parts.MAIN_TEXT, area)


## The changes made to what is on screen.
func show_told(told: Message) -> int:
	_turn = told.turn
	_ready_told = told.ready
	var writes := 0
	var words := READY_WORDS if told.ready else NOT_READY_WORDS
	if go.text != words:
		go.text = words
		writes += 1
	if start.visible != told.lead:
		start.visible = told.lead
		writes += 1
	if start.disabled == told.can_start:
		Parts.set_off(start, not told.can_start)
		writes += 1
	return writes


func _on_go() -> void:
	client.ask(Message.WHAT_UNREADY if _ready_told else Message.WHAT_READY, _turn)


func _on_start() -> void:
	client.ask(Message.WHAT_START, _turn)
