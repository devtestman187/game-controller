## The phone remembers the look wished (color and hat), says it after every welcome, and keeps the host's last looks.
extends "res://tests/join_client_case.gd"

const JoinParty := preload("res://scripts/join/join_party.gd")

const PlayerLook := preload("res://scripts/player_look.gd")

const PARTY_3 := '{"v":7,"t":"look","color":3,"hat":"party","animal":"dog","face":"smile"}'
const NO_HAT_3 := '{"v":7,"t":"look","color":3,"hat":"none","animal":"dog","face":"smile"}'
## "Max" is 4D 61 78 in UTF-8; its base64, worked out by hand.
const MAX_HELLO := '{"v":7,"t":"hello","name":"TWF4"}'


func _welcomed(player: JoinClient) -> void:
	fake.say(Message.welcome(1, secret_text()))
	check(reaches(player, JoinClient.State.PLAYING), "seated")


## What the fake host heard, joins, pings and the share (test_stats_phone.gd's) aside, after a quiet moment.
func _said() -> Array[String]:
	for i in 40:
		tick(5)
	var said: Array[String] = []
	for packet in fake.heard:
		if not ['"t":"join"', '"t":"ping"', '"t":"share"'].any(func(t: String) -> bool: return packet.contains(t)):
			said.append(packet)
	return said


## The host drops the line, the client joins again and is welcomed; only what follows that welcome is heard.
func _welcomed_again(player: JoinClient) -> void:
	fake.socket.close()
	check(reaches(player, JoinClient.State.RECONNECTING), "notices")
	check(reaches(player, JoinClient.State.JOINING), "joins again")
	fake.heard.clear()
	_welcomed(player)


func _write(text: String) -> void:
	var file := FileAccess.open(JoinParty.default_look_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_a_wish_made_while_seated_is_sent_at_once() -> void:
	var player := facing_fake()
	_welcomed(player)
	eq(player.wish_look(3, "party"), OK, "wished")
	eq(_said(), [PARTY_3] as Array[String], "said once")


func test_a_remembered_look_is_said_after_an_app_restart() -> void:
	eq(new_player().wish_look(3, "party"), OK, "wished on the first run")
	var player := facing_fake()
	eq(_said(), [] as Array[String], "nothing before the welcome")
	_welcomed(player)
	eq(_said(), [PARTY_3] as Array[String], "said after the welcome")


func test_the_look_follows_every_welcome() -> void:
	var player := facing_fake()
	check(player.set_player_name("Max"), "name taken")
	eq(player.wish_look(3, "party"), OK, "wished before the welcome")
	eq(_said(), [] as Array[String], "nothing before the welcome")
	_welcomed(player)
	eq(_said(), [MAX_HELLO, PARTY_3] as Array[String], "after the first welcome")
	_welcomed_again(player)
	eq(_said(), [MAX_HELLO, PARTY_3] as Array[String], "after the second welcome")


func test_nothing_is_said_without_a_wish() -> void:
	var player := facing_fake()
	_welcomed(player)
	eq(_said(), [] as Array[String], "nothing said")


## The first row is a good file, so a reader that never reads cannot pass the others.
func test_only_a_whole_good_file_is_a_wish() -> void:
	var files: Dictionary[String, Array] = {
		'{"color":3,"hat":"party","version":1}': [PARTY_3],
		"not json": [],
		'{"color":3,"hat":"party","version":2}': [],
		'{"color":3,"hat":"party"}': [],
		# A hat nobody can wish (the crown is the leader's sign) or none at all is no hat, and the color is kept.
		'{"color":3,"hat":"crown","version":1}': [NO_HAT_3],
		'{"color":3,"hat":"tophat","version":1}': [NO_HAT_3],
		'{"color":3,"hat":5,"version":1}': [NO_HAT_3],
		'{"color":3,"version":1}': [NO_HAT_3],
		'{"color":8,"hat":"party","version":1}': [],
		'{"color":-1,"hat":"party","version":1}': [],
		'{"color":2.5,"hat":"party","version":1}': [],
		'{"color":"3","hat":"party","version":1}': [],
		'{"hat":"party","version":1}': [],
	}
	for text: String in files:
		_write(text)
		var player := facing_fake()
		_welcomed(player)
		eq(_said(), Array(files[text], TYPE_STRING, "", null), text)
		eq(player.state(), JoinClient.State.PLAYING, "still seated: " + text)
		eq(player.problem(), "", "no error: " + text)
		player.close()
		fake.listener.stop()


## 8 colors, 0 to 7.
func test_a_wish_the_host_could_not_read_changes_nothing() -> void:
	var player := facing_fake()
	_welcomed(player)
	eq(player.wish_look(0, "none"), OK, "the lowest color")
	eq(player.wish_look(7, "none"), OK, "the highest color")
	eq(player.wish_look(-1, "none"), ERR_INVALID_PARAMETER, "below 0")
	eq(player.wish_look(8, "none"), ERR_INVALID_PARAMETER, "past the last color")
	eq(player.wish_look(3, "tophat"), ERR_INVALID_PARAMETER, "unknown hat")
	eq(_said().size(), 2, "only the good ones said")
	_welcomed_again(player)
	eq(_said(), ['{"v":7,"t":"look","color":7,"hat":"none","animal":"dino","face":"smile"}'] as Array[String],
		"the last good one kept")


func test_a_wish_that_cannot_be_saved_is_reported_and_still_said() -> void:
	JoinParty.default_look_path = run_path("no_such_folder/look.json")
	var player := facing_fake()
	_welcomed(player)
	var error := player.wish_look(3, "party")
	check(error != OK and error != ERR_INVALID_PARAMETER, "the write's error: got %d" % error)
	eq(_said(), [PARTY_3] as Array[String], "said at once")
	_welcomed_again(player)
	eq(_said(), [PARTY_3] as Array[String], "and after the next welcome")


func test_the_hosts_last_looks_are_kept_and_signalled() -> void:
	var player := facing_fake()
	_welcomed(player)
	var colors: Array[int] = []
	player.looks_received.connect(func(message: Message) -> void: colors.append(message.color))
	check(player.looks() == null, "none yet")
	fake.say(Message.looks(PlayerLook.new(1, "bow"), "-2------"))
	fake.say(Message.looks(PlayerLook.new(3, "party"), "-2-5----"))
	check(until(func() -> bool: return colors.size() >= 2), "both arrive")
	eq(colors, [1, 3] as Array[int], "signals")
	var last := player.looks()
	check(last != null, "kept")
	if last != null:
		eq([last.color, last.hat, last.heads], [3, "party", "-2-5----"], "the last one")
	check(player.party() == null, "looks are not a party message")


func test_looks_before_the_welcome_are_not_kept() -> void:
	var player := facing_fake()
	fake.say(Message.looks(PlayerLook.new(1, "bow"), "-2------"))
	for i in 40:
		tick(5)
	check(player.looks() == null, "not kept")
	eq(player.state(), JoinClient.State.JOINING, "still joining")


func test_a_new_welcome_starts_without_looks() -> void:
	var player := facing_fake()
	_welcomed(player)
	fake.say(Message.looks(PlayerLook.new(1, "bow"), "-2------"))
	check(until(func() -> bool: return player.looks() != null), "arrives")
	_welcomed_again(player)
	check(player.looks() == null, "none until the host says it")


func test_a_join_to_another_host_shows_no_old_looks() -> void:
	var player := facing_fake()
	_welcomed(player)
	fake.say(Message.looks(PlayerLook.new(1, "bow"), "-2------"))
	check(until(func() -> bool: return player.looks() != null), "arrives")
	eq(player.start(LOOPBACK, 1), OK, "another host")
	check(player.looks() == null, "gone at once")
