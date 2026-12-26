## The phone's party pages over the own house as the game puts them together, without a host: a client that says what
## the test tells it, and the boxes on the screen of what must not be covered.
extends RefCounted

const PhoneParty := preload("res://scripts/party/screens/phone_party.gd")
const PhoneLot := preload("res://scripts/party/screens/phone_lot.gd")
const PlayerPage := preload("res://scripts/join/player_page.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Names := preload("res://scripts/party/party_names.gd")
const LinkStats := preload("res://scripts/join/link_stats.gd")

## The shapes the job names, each with its safe area: a phone with a notch, a small phone and a tablet.
const SCREENS: Array = [
	[Vector2i(956, 440), Rect2(62, 0, 832, 419)],
	[Vector2i(844, 390), Rect2(0, 0, 844, 390)],
	[Vector2i(2560, 1600), Rect2(0, 0, 2560, 1600)],
]
## Ten wide letters, the longest name the rules take.
const LONG_NAME := "WWWWWWWWWW"
const OLDER := "dragon3,castle2,train1,"
const EIGHT := "dragon3,castle3,train3,rocket3,boat3,-3,windmill3,-3"
## Past the whole fall and the glide.
const REST_S := 8.0


class Told extends JoinClient:
	var said: Message
	var seen: Message
	var won: Message
	var held: Message
	## What the pages asked for, in order.
	var asked: Array[String] = []
	## The inputs sent, as [x, y, buttons].
	var inputs: Array[Array] = []

	func party() -> Message:
		return said

	func looks() -> Message:
		return seen

	func lot() -> Message:
		return won

	func seat() -> int:
		return 2

	func wire_name() -> String:
		return Names.to_wire(LONG_NAME)

	func ask(what: String, _turn: int) -> bool:
		asked.append(what)
		return true

	func state() -> State:
		return State.PLAYING

	func hand() -> Message:
		return held

	func send_input(x: float, y: float, buttons: int) -> int:
		inputs.append([x, y, buttons])
		return inputs.size()


## The pages, one for a test: add `page` to a viewport of the screen's size, then lay it out with `enter`.
var page := PhoneParty.new()
var client := Told.new()

var _player := PlayerPage.new()


func _init() -> void:
	_player.client.free()
	_player.client = client
	# A seated phone has its link's numbers.
	_player.stats = LinkStats.new(client.seat())
	page.setup(_player)


## Lets the player page's pictures of `delta_ms` pass, as the shell's loop does.
func picture(delta_ms: int) -> void:
	_player.picture(delta_ms)


func free_parts() -> void:
	_player.free()
	client.free()


func enter(safe: Rect2) -> void:
	page.position = safe.position
	page.size = safe.size
	page.lay_out(Rect2(Vector2.ZERO, safe.size))


## The party's message of this phase, over the house of these floors (empty for none).
func tell(phase: String, floors: String, lead := true, place := 2) -> void:
	var said := Message.party()
	said.phase = phase
	said.lead = lead
	said.place = place
	said.points = 17
	said.gain = 3
	said.kind = "rally"
	said.can_start = true
	client.said = said
	client.seen = Message.looks(PlayerLook.new(1, "cap"), "")
	client.won = Message.lot(0, "", floors) if floors != "" else null
	page.show_told(said)
	# The shell says the name to the lobby; here nothing else does.
	page.lobby.show_name(LONG_NAME)
	page.lay_out(Rect2(Vector2.ZERO, page.size))


## The same, coming from the results so that the newest floor falls into the moment.
func tell_fall(floors: String, lead := true, place := 1) -> void:
	tell("results", "", lead, place)
	tell("reward", floors, lead, place)


## Ends fall and glide: everything stands, the "+" still shows.
func rest() -> void:
	var lot: PhoneLot = page.lot
	lot.set_process(false)
	lot.advance(REST_S)


## Where the meshes under `node` are seen on the screen; no area when it shows none.
func box(node: Node) -> Rect2:
	var out := Rect2()
	if node == null:
		return out
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	var camera: Camera3D = page.lot.view.camera
	for found: Node in meshes:
		var mesh := found as MeshInstance3D
		if mesh.mesh == null or not mesh.is_visible_in_tree():
			continue
		var bounds := mesh.get_aabb()
		for i in 8:
			var at := camera.unproject_position(mesh.global_transform * bounds.get_endpoint(i))
			out = out.expand(at) if out.has_area() else Rect2(at, Vector2(0.01, 0.01))
	return out


func toy_box() -> Rect2:
	return box(page.lot.view.get_node_or_null("Built/Lot0/Toy"))


func floor_box(part: String = "Newest") -> Rect2:
	return box(page.lot.view.get_node_or_null("Built/Lot0/House/" + part))


## The name card, the plates, the "+" signs and the buttons that are seen, by name, where they are on the screen.
func covers() -> Dictionary[String, Rect2]:
	var out: Dictionary[String, Rect2] = {}
	for node: Node in page.find_children("*", "Control", true, false):
		var control := node as Control
		if not control.is_visible_in_tree():
			continue
		var named := str(control.name)
		if control is Button or named == "MyCard" or named.begins_with("PlusSign") or named.ends_with("Card"):
			var rect := control.get_global_rect()
			# A sign grows from its middle.
			rect = Rect2(rect.get_center() - rect.size * control.scale * 0.5, rect.size * control.scale)
			out[str(control.get_parent().name) + "/" + named] = rect
	return out
