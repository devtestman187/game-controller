## A join client takes its secret file when it first needs it, so one built before the tests swap the file's maker (a
## member of a test file is) never holds the device's own file.
extends "res://tests/join_client_case.gd"

const SecretFile := preload("res://scripts/join/secret_file.gd")
const FakeSecretFile := preload("res://tests/fake_secret_file.gd")


func test_the_secret_file_is_made_at_first_use_not_with_the_client() -> void:
	var before := JoinClient.default_secret_file
	var early := FakeSecretFile.new()
	var late := FakeSecretFile.new()
	late.kept = "ws://127.0.0.1:1\n" + secret_text()
	JoinClient.default_secret_file = func() -> SecretFile: return early
	var client := JoinClient.new()
	JoinClient.default_secret_file = func() -> SecretFile: return late
	eq(client.start("127.0.0.1", 1), OK, "started")
	eq(client.secret_file == late, true, "the maker in place at the first use")
	# The seat's secret was read from that file: it is what a join would send.
	eq(client._secret, "0123456789abcdef0123456789abcdef", "secret read")
	client.close()
	client.free()
	JoinClient.default_secret_file = before
