## Base of the party host's tests: a real host server on loopback with a party host on it, raw phones, and pictures of
## 100 ms. A race is one lap at the top speed, so that a whole one takes a few seconds of test time.
extends "res://tests/join_net_case.gd"

const PartyHost := preload("res://scripts/party/party_host.gd")
const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Result := preload("res://scripts/party/party_result.gd")
const PartySave := preload("res://scripts/party/party_save.gd")
const SavedJson := preload("res://scripts/party/saved_json.gd")

## The tests' own file, never the game's user://party.json. Under the project, since some build shells cannot create
## user://; git ignores build/.
static var SAVE_FOLDER: String = run_path("party_host_test")
static var SAVE_PATH: String = SAVE_FOLDER + "/party.json"
## The longest picture a race makes up in full.
const RACE_PICTURE_MS := 100
## Phones ping this often, in pictures, so that the host's 4 s of silence never pass.
const PING_EVERY := 10
## Far past the end of a one-lap race, so a race that hangs fails.
const MOST_PICTURES := 1000
## Long enough for a packet to cross the loopback.
const LINE_MS := 20


var hosting: PartyHost
var _pictures := 0


## A new party with `count` phones in its lobby, at seats and numbers 1, 2, 3...
func open_room(count: int) -> void:
	remove_save()
	mount_host()
	hosting.open_party()
	for i in count:
		arrive(join_text())


## A started server with a party host on it that saves to the tests' own file, and no party yet.
func mount_host() -> void:
	start()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	hosting = PartyHost.new(server, rng)
	hosting.save_path = SAVE_PATH
	tree.root.add_child(hosting)
	hosting.options.laps = 1
	hosting.options.car_speed = 5.0


## The app ends without a word: the host and the server go, the saved file stays.
func drop_host() -> void:
	for client in clients:
		client.socket.close(-1)
	clients.clear()
	tree.root.remove_child(hosting)
	hosting.free()
	hosting = null
	server.close()
	server.free()
	server = null


## Also makes the folder, so that a test can write a file there.
func remove_save() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_FOLDER)
	for path: String in [SAVE_PATH, SAVE_PATH + SavedJson.SECOND_SUFFIX]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


## The saved fields; empty when there is no whole save.
func saved() -> Dictionary:
	return SavedJson.read(SAVE_PATH, PartySave.VERSION)


func unmount() -> void:
	if hosting != null:
		tree.root.remove_child(hosting)
		hosting.free()
	remove_save()
	super()


func tick(delta_ms: int) -> void:
	hosting.step(delta_ms)
	for client in clients:
		client.poll()
	OS.delay_msec(1)


## A phone connects, says this and has its answer.
func arrive(text: String) -> Client:
	var client := connect_client()
	client.socket.send_text(text)
	check(got(client, 1), "join answered")
	return client


func first_answer(client: Client) -> Message:
	if client.messages.is_empty():
		return Message.new()
	return Codec.decode(client.messages[0].to_utf8_buffer()).message


## The last party message this phone has; an untouched one when it has none.
func told(client: Client) -> Message:
	for i in range(client.messages.size() - 1, -1, -1):
		var message := Codec.decode(client.messages[i].to_utf8_buffer()).message
		if message != null and message.type == Message.PARTY:
			return message
	return Message.party()


## Sends what the phone asks in the turn that is current, without stepping the host.
func say_ask(client: Client, what: String) -> void:
	client.socket.send_text(Codec.encode(Message.ask(what, hosting.party.turn)))
	client.poll()


func screen(what: Asks.What) -> bool:
	return hosting.ask(what, hosting.party.turn)


func drop(client: Client, number: int) -> void:
	client.socket.close()
	check(until(func() -> bool: return not _is_here(number)), "phone %d is gone" % number)


func _is_here(number: int) -> bool:
	var player := hosting.party.player(number)
	return player != null and player.here


func picture() -> void:
	_pictures += 1
	for client in clients:
		if _pictures % PING_EVERY == 0 and client.state() == WebSocketPeer.STATE_OPEN:
			client.socket.send_text(Codec.encode(Message.ping(_pictures, false)))
		client.poll()
	tick(RACE_PICTURE_MS)


## Pictures until the party is in this phase; false when it never is.
func pictures_to(phase: Party.Phase) -> bool:
	for i in MOST_PICTURES:
		if hosting.party.phase == phase:
			return true
		picture()
	return hosting.party.phase == phase


## The big screen starts, and the party is on the card.
func start_to_card() -> void:
	check(screen(Asks.What.START), "started")
	past_goal(hosting.party)


## The big screen starts and the card runs out.
func to_game() -> void:
	start_to_card()
	check(pictures_to(Party.Phase.GAME), "in the game")


func background() -> void:
	hosting.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
