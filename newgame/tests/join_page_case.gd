## Base of the Host and Join page tests: the scene on a free loopback port with a made-up address. A test steps the
## host page's pictures itself, so the raw clients of join_net_case.gd can be read between them.
extends "res://tests/join_net_case.gd"

const Readability := preload("res://tests/readability.gd")
const JoinPage := preload("res://scripts/join/join_page.gd")
const HostPage := preload("res://scripts/join/host_page.gd")

const MADE_UP := "10.1.2.3"

var page: JoinPage
var host: HostPage


func open_page(size := Vector2i(1280, 800), found: Array = [MADE_UP], port := 0) -> JoinPage:
	page = (load("res://scenes/join.tscn") as PackedScene).instantiate()
	page.bind_address = LOOPBACK
	page.port = port
	page.addresses = func() -> PackedStringArray: return PackedStringArray(found)
	await mount(page, size)
	return page


## The Host button pressed; the test now drives the pictures.
func open_host(size := Vector2i(1280, 800), found: Array = [MADE_UP], port := 0) -> void:
	await open_page(size, found, port)
	page.host_button.pressed.emit()
	await settle()
	host = page.host
	host.set_process(false)
	server = host.server


func tick(delta_ms: int) -> void:
	host.picture(delta_ms)
	for client in clients:
		client.poll()
	OS.delay_msec(1)


func unmount() -> void:
	for client in clients:
		client.socket.close(-1)
	# The page owns its server and closes it when it leaves the tree.
	server = null
	super()


func text_of(node_name: String) -> String:
	return (host.view.find_child(node_name, true, false) as Label).text


## The seats drawn as taken: ink boxes. A free seat is a card.
func taken() -> Array[int]:
	var out: Array[int] = []
	for seat in range(1, 9):
		var box := host.view.find_child("Seat%d" % seat, true, false) as ColorRect
		if box.color == host.view.TAKEN_COLOR:
			out.append(seat)
		else:
			eq(box.color, host.view.FREE_COLOR, "seat %d is taken or free" % seat)
	return out


## Every state a client has been sent, as messages.
func states(client: Client) -> Array[Message]:
	var out: Array[Message] = []
	for text in client.messages:
		var message := Codec.decode(text.to_utf8_buffer()).message
		if message != null and message.type == Message.STATE:
			out.append(message)
	return out
