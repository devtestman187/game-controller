## Base of the Join page tests: the scene with its Join page open on a loopback port, stepped by the test together
## with a real host (the server alone, or the Host page).
extends "res://tests/join_page_case.gd"

const PlayerPage := preload("res://scripts/join/player_page.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")

var scene: JoinPage
var joiner: PlayerPage


## The Join page on the find view. `setup` is given the scene before Join is pressed.
func open_finding(port: int, size := Vector2i(1280, 800), safe: Variant = null, setup := Callable()) -> void:
	scene = (load("res://scenes/join.tscn") as PackedScene).instantiate()
	scene.port = port
	scene.safe = safe
	if setup.is_valid():
		setup.call(scene)
	await mount(scene, size)
	scene.join_button.pressed.emit()
	await settle()
	joiner = scene.player
	joiner.set_process(false)


## The Join page on the form, reached through "Type it".
func open_join(port: int, size := Vector2i(1280, 800), safe: Variant = null, setup := Callable()) -> void:
	await open_finding(port, size, safe, setup)
	joiner.found_view.type_button.pressed.emit()
	await settle()


func tick(delta_ms: int) -> void:
	if host != null:
		host.picture(delta_ms)
	elif server != null:
		server.step(delta_ms)
	if joiner != null:
		joiner.picture(delta_ms)
	for client in clients:
		client.poll()
	OS.delay_msec(1)


## Both fields filled and the Join button pressed.
func type_in(address: String, code: String) -> void:
	joiner.form.address.text = address
	joiner.form.code.text = code
	joiner.form.button.pressed.emit()


func is_state(wanted: JoinClient.State) -> bool:
	return until(func() -> bool: return joiner.client.state() == wanted)


func seat_me() -> void:
	type_in(LOOPBACK, server.code())
	check(is_state(JoinClient.State.PLAYING), "seated: state %d" % joiner.client.state())


func wrong_code() -> String:
	return "%04d" % ((server.code().to_int() + 1) % 10000)


func says() -> String:
	return joiner.form.message.text


func shown(node_name: String) -> String:
	var label := joiner.play.find_child(node_name, true, false) as Label
	return label.text if label != null else "(no %s)" % node_name
