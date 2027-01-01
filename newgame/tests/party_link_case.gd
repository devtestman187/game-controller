## Base of the whole-party tests over the real link: a party host on loopback and real JoinClients as the phones, all
## fed the same pictures of 100 ms. Each phone keeps its secret in memory, never in the device's file.
extends "res://tests/party_host_case.gd"

const JoinClient := preload("res://scripts/join/join_client.gd")
const FakeSecretFile := preload("res://tests/fake_secret_file.gd")
const Names := preload("res://scripts/party/party_names.gd")

## Enough pictures for what was said to be heard and the answer told (at most 10 messages a second to a phone).
const SETTLE_PICTURES := 3
## 8.5 s of pictures, past the 8 s of the moment after a game.
const MOMENT_PICTURES := 85

var phones: Array[JoinClient] = []


func unmount() -> void:
	for phone in phones:
		phone.close()
		phone.free()
	super()


func tick(delta_ms: int) -> void:
	super(delta_ms)
	for phone in phones:
		phone.step(delta_ms)


## A new phone that types the code on the screen, once the host has answered: PLAYING, WAITING or FAILED. A name is
## said by the client after its welcome.
func join_phone(wanted_name := "") -> JoinClient:
	var phone := JoinClient.new()
	phone.secret_file = FakeSecretFile.new()
	if wanted_name != "":
		check(phone.set_player_name(wanted_name), "a name the rules take")
	phones.append(phone)
	rejoin(phone)
	return phone


## The same phone, with the secret it kept, types the code again.
func rejoin(phone: JoinClient) -> void:
	eq(phone.start(LOOPBACK, server.port(), server.code()), OK, "phone started")
	check(until(func() -> bool:
		return phone.state() != JoinClient.State.CONNECTING and phone.state() != JoinClient.State.JOINING),
		"the host answered")


## A new party with phones of these names in its lobby, at seats and numbers 1, 2, 3...
func open_party_of(names: Array[String]) -> void:
	open_room(0)
	for wanted in names:
		join_phone(wanted)
	settle()


func settle(pictures := SETTLE_PICTURES) -> void:
	OS.delay_msec(LINE_MS)
	for i in pictures:
		picture()
	if hosting != null and hosting.party != null:
		until_told(phones, hosting.party)


## The moment after a won game, watched until it ends by itself.
func watch_moment() -> void:
	eq(hosting.party.phase, Party.Phase.REWARD, "the moment")
	settle(MOMENT_PICTURES)


## The phone asks in the turn it was last told, as its page does.
func tap(phone: JoinClient, what: String) -> void:
	var told_party := phone.party()
	check(told_party != null and phone.ask(what, told_party.turn), "the phone asks " + what)
	settle()


## Every phone that is in says it is ready and the first one starts.
func start_by_phones() -> void:
	for phone in phones:
		if phone.state() != JoinClient.State.PLAYING:
			continue
		tap(phone, "ready")
	tap(phones[0], "start")
	past_goal(hosting.party)
	settle()


## The car ids of the race that is on or showing, first to last, as player numbers: 0 for a computer car.
func places_by_number() -> Array[int]:
	var numbers: Array[int] = []
	for car_id in hosting.race.session.places():
		var number := 0
		for player in hosting.party.players:
			if car_id == "s%d" % player.seat:
				number = player.number
		numbers.append(number)
	return numbers
