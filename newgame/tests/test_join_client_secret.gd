## The phone keeps its seat's secret in a file with the host's address: it outlives the app, goes only to that host
## and is forgotten when the host does not know it.
extends "res://tests/join_client_case.gd"

const SecretFile := preload("res://scripts/join/secret_file.gd")
const FakeSecretFile := preload("res://tests/fake_secret_file.gd")

## Its own file in the build folder, so the device's real one is never touched.
const TEST_DIR := "res://build/join-client-secret-test"
const TEST_PATH := TEST_DIR + "/secret.txt"


func unmount() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)
	super()


func _init() -> void:
	super()
	DirAccess.make_dir_recursive_absolute(TEST_DIR)


func test_the_file_keeps_a_secret_for_one_address() -> void:
	SecretFile.new(TEST_PATH).write("ws://192.168.1.2:5000", secret_text())
	var again := SecretFile.new(TEST_PATH)
	eq(again.read("ws://192.168.1.2:5000"), "0123456789abcdef0123456789abcdef", "same address")
	eq(again.read("ws://192.168.1.3:5000"), "", "another address")
	eq(again.read("ws://192.168.1.2:5001"), "", "another port")
	again.forget("ws://192.168.1.3:5000")
	eq(again.read("ws://192.168.1.2:5000").length(), 32, "another host's refusal forgets nothing")
	again.forget("ws://192.168.1.2:5000")
	eq(SecretFile.new(TEST_PATH).read("ws://192.168.1.2:5000"), "", "forgotten")


## 31 characters, a letter that is not hex, a capital, a sign: none of them is a secret.
func test_a_broken_file_holds_no_secret() -> void:
	var file := FakeSecretFile.new()
	for bad: String in ["0".repeat(31), "0".repeat(31) + "g", "A".repeat(32), "-" + "0".repeat(31), "0".repeat(33)]:
		file.kept = "ws://192.168.1.2:5000\n" + bad
		eq(file.read("ws://192.168.1.2:5000"), "", "refused: " + bad)
	for bad: String in ["", "ws://192.168.1.2:5000", "nonsense"]:
		file.kept = bad
		eq(file.read("ws://192.168.1.2:5000"), "", "refused file: " + bad)


## The second client is a new app: only the file knows the seat. It is given a wrong code, which must not be used.
func test_a_restarted_app_comes_back_to_its_seat_with_the_secret_not_the_code() -> void:
	start()
	var first := new_player()
	first.secret_file = SecretFile.new(TEST_PATH)
	eq(first.start(LOOPBACK, server.port(), server.code()), OK, "started")
	check(reaches(first, JoinClient.State.PLAYING), "seated")
	seated()
	first.close()
	check(until(func() -> bool: return events.has("gone 1")), "left")
	var restarted := new_player()
	restarted.secret_file = SecretFile.new(TEST_PATH)
	eq(restarted.start(LOOPBACK, server.port(), wrong_code()), OK, "started again")
	check(reaches(restarted, JoinClient.State.PLAYING), "seated again: state %d" % restarted.state())
	eq(restarted.seat(), 1, "same seat")


func test_the_secret_is_sent_only_to_its_own_address() -> void:
	var file := FakeSecretFile.new()
	file.kept = "ws://127.0.0.1:1\n" + secret_text()
	fake = FakeHost.new()
	eq(fake.listener.listen(0, LOOPBACK), OK, "fake host listens")
	var player := new_player()
	player.secret_file = file
	eq(player.start(LOOPBACK, fake.listener.get_local_port()), OK, "started")
	check(reaches(player, JoinClient.State.NEEDS_CODE), "asks for the code: state %d" % player.state())
	# The person types the code, so that this host hears something from the phone.
	check(player.submit_code("1234"), "code typed")
	check(until(func() -> bool: return fake.heard.size() >= 1), "the join arrives")
	for packet in fake.heard:
		check(not packet.contains(secret_text()), "secret sent elsewhere")


func test_a_secret_the_host_does_not_know_is_forgotten() -> void:
	fake = FakeHost.new()
	eq(fake.listener.listen(0, LOOPBACK), OK, "fake host listens")
	var port := fake.listener.get_local_port()
	var file := FakeSecretFile.new()
	file.kept = "ws://127.0.0.1:%d\n%s" % [port, secret_text()]
	var player := new_player()
	player.secret_file = file
	eq(player.start(LOOPBACK, port), OK, "started")
	check(until(func() -> bool: return fake.heard.size() >= 1), "join arrives")
	eq(fake.heard, ['{"v":3,"t":"join","secret":"%s"}' % secret_text()] as Array[String], "joins with the secret")
	fake.say(Message.refused(Message.UNKNOWN_SECRET))
	check(reaches(player, JoinClient.State.NEEDS_CODE), "asks for the code")
	eq(file.kept, "", "file emptied")


func test_a_welcome_is_saved_with_the_address() -> void:
	var player := facing_fake()
	var file := FakeSecretFile.new()
	player.secret_file = file
	fake.say(Message.welcome(2, secret_text()))
	check(reaches(player, JoinClient.State.PLAYING), "seated")
	eq(file.kept, "ws://127.0.0.1:%d\n%s" % [fake.listener.get_local_port(), secret_text()], "kept")


## The harness swaps the device's file for one in memory, for every client it makes.
func test_no_test_client_gets_the_real_file() -> void:
	check(new_player().secret_file is FakeSecretFile, "faked")
