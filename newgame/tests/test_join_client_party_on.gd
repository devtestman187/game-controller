## The phone's side while a party is on: the client asks the host again every 3 s by itself, and a typed code goes out
## at once when the host does not know the saved secret. Time is given to step() as numbers.
extends "res://tests/join_client_case.gd"

const FakeSecretFile := preload("res://tests/fake_secret_file.gd")

const CODE_JOIN := '{"v":3,"t":"join","code":"1234"}'

## Every state the client said it changed to.
var changes: Array[int] = []


## Lets the line carry what was said, with no game time passing.
func _pump(player: JoinClient) -> void:
	for i in 40:
		fake.poll()
		player.step(0)
		OS.delay_msec(1)


func _joins() -> int:
	return fake.heard.count(CODE_JOIN)


## A client whose join has just been answered party_on.
func _turned_away() -> JoinClient:
	var player := facing_fake()
	player.state_changed.connect(func(state: JoinClient.State) -> void: changes.append(state))
	fake.say(Message.refused(Message.PARTY_ON))
	_pump(player)
	return player


func _refuses_the_next_ask(player: JoinClient) -> void:
	player.step(3000)
	_pump(player)
	fake.say(Message.refused(Message.PARTY_ON))
	_pump(player)


func test_party_on_is_waited_out_with_a_reason_of_its_own() -> void:
	var player := _turned_away()
	eq(player.state(), JoinClient.State.WAITING, "waiting")
	eq(player.problem(), "party_on", "reason")


func test_it_asks_again_after_3_s_on_a_new_connection() -> void:
	var player := _turned_away()
	player.step(2999)
	_pump(player)
	eq([fake.accepted, _joins()], [1, 1], "not yet")
	player.step(1)
	_pump(player)
	eq([fake.accepted, _joins()], [2, 2], "at 3000 ms")


func test_it_keeps_asking_without_changing_state_until_welcomed() -> void:
	var player := _turned_away()
	_refuses_the_next_ask(player)
	_refuses_the_next_ask(player)
	eq([fake.accepted, _joins()], [3, 3], "asks")
	eq(changes, [JoinClient.State.WAITING] as Array[int], "one change")
	player.step(3000)
	_pump(player)
	fake.say(Message.welcome(2, secret_text()))
	_pump(player)
	eq([player.state(), player.seat(), player.problem()], [JoinClient.State.PLAYING, 2, ""], "in")


func test_close_ends_the_asking() -> void:
	var player := _turned_away()
	player.close()
	player.step(3000)
	_pump(player)
	eq([player.state(), fake.accepted], [JoinClient.State.IDLE, 1], "closed")


func test_full_while_waiting_ends_the_asking() -> void:
	var player := _turned_away()
	player.step(3000)
	_pump(player)
	fake.say(Message.refused(Message.FULL))
	_pump(player)
	player.step(3000)
	_pump(player)
	eq([player.state(), player.problem(), fake.accepted], [JoinClient.State.FAILED, "full", 2], "full")


## A line that just breaks is a lost host, looked for as any other, and the same code asks again.
func test_a_lost_line_while_waiting_is_looked_for() -> void:
	var player := _turned_away()
	player.step(3000)
	_pump(player)
	fake.socket.close()
	_pump(player)
	eq([player.state(), player.problem()], [JoinClient.State.RECONNECTING, ""], "lost")
	player.step(250)
	_pump(player)
	eq(_joins(), 3, "the code again")


func test_coming_back_to_the_app_asks_at_once() -> void:
	var player := _turned_away()
	player.pause()
	player.resume()
	_pump(player)
	eq([fake.accepted, _joins()], [2, 2], "asked")


## A client with a typed code and a secret saved for this host, whose secret join has reached the host.
func _joining_with_a_stale_secret(file: FakeSecretFile) -> JoinClient:
	fake = FakeHost.new()
	eq(fake.listener.listen(0, LOOPBACK), OK, "fake host listens")
	var port := fake.listener.get_local_port()
	file.kept = "ws://127.0.0.1:%d\n%s" % [port, secret_text()]
	var player := new_player()
	player.secret_file = file
	player.state_changed.connect(func(state: JoinClient.State) -> void: changes.append(state))
	eq(player.start(LOOPBACK, port, "1234"), OK, "started")
	check(until(func() -> bool: return fake.heard.size() >= 1), "join arrives")
	eq(fake.heard, ['{"v":3,"t":"join","secret":"%s"}' % secret_text()] as Array[String], "secret first")
	return player


func test_an_unknown_secret_sends_the_typed_code_at_once() -> void:
	var file := FakeSecretFile.new()
	var player := _joining_with_a_stale_secret(file)
	fake.say(Message.refused(Message.UNKNOWN_SECRET))
	_pump(player)
	eq([_joins(), fake.accepted], [1, 1], "code on the same line")
	eq([player.state(), player.problem(), file.kept], [JoinClient.State.JOINING, "", ""], "no question")
	check(not changes.has(JoinClient.State.NEEDS_CODE), "never asked: %s" % [changes])


## A host with no place to wait in closes after its answer.
func test_an_unknown_secret_with_a_close_sends_the_typed_code_on_a_new_line() -> void:
	var player := _joining_with_a_stale_secret(FakeSecretFile.new())
	fake.say(Message.refused(Message.UNKNOWN_SECRET))
	fake.socket.close(1000, "unknown_secret")
	for i in 3:
		_pump(player)
	eq([_joins(), player.state()], [1, JoinClient.State.JOINING], "code sent")
	check(not changes.has(JoinClient.State.NEEDS_CODE), "never asked: %s" % [changes])


func test_during_a_party_the_stale_secret_gives_way_to_waiting() -> void:
	var player := _joining_with_a_stale_secret(FakeSecretFile.new())
	fake.say(Message.refused(Message.UNKNOWN_SECRET))
	_pump(player)
	fake.say(Message.refused(Message.PARTY_ON))
	_pump(player)
	player.step(3000)
	_pump(player)
	eq([player.state(), _joins(), fake.accepted], [JoinClient.State.WAITING, 2, 2], "asks with the code")
