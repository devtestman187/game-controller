## The phone looks for a lost host for 30 s of the time given to step(), however the tries fail, and keeps its secret.
extends "res://tests/join_client_case.gd"

const FakeSecretFile := preload("res://tests/fake_secret_file.gd")

const STEP_MS := 100

var file := FakeSecretFile.new()


func _pump(player: JoinClient) -> void:
	for i in 40:
		fake.poll()
		player.step(0)
		OS.delay_msec(1)


## A seated client whose line has just broken.
func _lost() -> JoinClient:
	var player := facing_fake()
	player.secret_file = file
	fake.say(Message.welcome(1, secret_text()))
	_pump(player)
	eq(player.state(), JoinClient.State.PLAYING, "seated")
	fake.socket.close()
	_pump(player)
	eq(player.state(), JoinClient.State.RECONNECTING, "lost")
	return player


## Steps with the host answering nothing, until given up or `limit_ms` passed. The time it took.
func _hang(player: JoinClient, limit_ms: int) -> int:
	var passed := 0
	while player.state() != JoinClient.State.FAILED and passed < limit_ms:
		player.step(STEP_MS)
		passed += STEP_MS
		OS.delay_msec(1)
	return passed


func test_tries_that_hang_end_after_30_s() -> void:
	var player := _lost()
	eq(_hang(player, 60000), 30000, "game ms")
	eq(player.problem(), "lost", "reason")


## Tries that break at once: the waits 250, 500, 1000, 2000 and 8 x 3000 are 27750 ms, 12 tries. The 13th wait is
## cut off 2250 ms in.
func test_tries_that_fail_fast_also_end_after_30_s() -> void:
	var player := _lost()
	var waits: Array[int] = [250, 500, 1000, 2000, 3000, 3000, 3000, 3000, 3000, 3000, 3000, 3000]
	for wait: int in waits:
		player.step(wait)
		_pump(player)
		eq(player.state(), JoinClient.State.JOINING, "a try after %d ms" % wait)
		fake.socket.close()
		_pump(player)
	player.step(2249)
	eq(player.state(), JoinClient.State.RECONNECTING, "29999 ms")
	player.step(1)
	eq([player.state(), player.problem()], [JoinClient.State.FAILED, "lost"], "30000 ms")


func test_the_secret_outlives_giving_up() -> void:
	var player := _lost()
	_hang(player, 60000)
	var port := fake.listener.get_local_port()
	eq(file.kept, "ws://127.0.0.1:%d\n%s" % [port, secret_text()], "kept")
	fake.heard.clear()
	eq(player.start(LOOPBACK, port), OK, "a later join")
	check(until(func() -> bool: return fake.heard.size() >= 1), "join arrives")
	eq(fake.heard.slice(0, 1), ['{"v":4,"t":"join","secret":"%s"}' % secret_text()] as Array[String], "the seat")


func test_a_welcome_gives_the_next_loss_its_own_30_s() -> void:
	var player := _lost()
	player.step(20000)
	_pump(player)
	fake.say(Message.welcome(1, secret_text()))
	_pump(player)
	eq(player.state(), JoinClient.State.PLAYING, "back")
	fake.socket.close()
	_pump(player)
	eq(_hang(player, 60000), 30000, "game ms")
