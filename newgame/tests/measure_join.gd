## The pass run of the join line: the real host and 8 real players on loopback in one process, joined by code, one
## input from each player and one state to each seat every picture.
## godot --headless --path newgame --script res://tests/measure_join.gd -- [--seconds=N]
## PASS (exit code 0) only if 8 are seated and nothing is lost either way: inputs are counted at the host, states at
## the player. Exit code 1 otherwise.
extends SceneTree

const HostServer := preload("res://scripts/join/host_server.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const LinkStats := preload("res://scripts/join/link_stats.gd")
const Message := preload("res://scripts/join/message.gd")
const SecretFile := preload("res://scripts/join/secret_file.gd")
const FakeSecretFile := preload("res://tests/fake_secret_file.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")

const LOOPBACK := "127.0.0.1"
const PLAYERS := 8
const PICTURES_A_SECOND := 60
const DEFAULT_SECONDS := 60
## The longest run that still ends inside the 120 s a test run may take.
const MAX_SECONDS := 90
const JOIN_LIMIT_MS := 5000
## Over the run itself: joining, the two tails and a slow PC.
const SPARE_MS := 20000
## After the last input, half a second of states to answer it, then half a second for those states to arrive.
const TAIL_PICTURES := 30


## One seat's player, and what was counted at both ends.
class Seated:
	var client := JoinClient.new()
	var stats: LinkStats
	var inputs_sent := 0
	var inputs_at_host := 0
	var states_sent := 0
	var states_got := 0
	var not_sent := 0
	var drops := 0
	## The last input the host applied: the ack of its next state.
	var applied := 0


var _server := HostServer.new()
var _players: Array[Seated] = []
var _seats: Dictionary[int, Seated] = {}
var _seconds := DEFAULT_SECONDS
var _deadline_ms := 0
var _stepped_ms := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			_seconds = clampi(arg.get_slice("=", 1).to_int(), 1, MAX_SECONDS)
	var limit_ms := _seconds * 1000 + SPARE_MS
	_deadline_ms = Time.get_ticks_msec() + limit_ms
	# Ends the run if a script error stops the loop below.
	create_timer(limit_ms / 1000.0).timeout.connect(quit.bind(1))
	# No run touches the device's own seat file or reads its wished look.
	JoinClient.default_secret_file = func() -> SecretFile: return FakeSecretFile.new()
	JoinParty.default_look_path = "res://build/probe/measure_no_look.json"
	_run.call_deferred()


func _run() -> void:
	var passed := _join() and _play()
	if passed:
		passed = _judge()
	print("MEASURE-JOIN %s seconds=%d players=%d" % ["PASS" if passed else "FAIL", _seconds, _seats.size()])
	for player in _players:
		player.client.close()
		player.client.free()
	_server.close()
	_server.free()
	quit(0 if passed else 1)


func _join() -> bool:
	_server.player_input.connect(_on_input)
	if _server.start(LOOPBACK, 0) != OK:
		print("host did not start")
		return false
	for i in PLAYERS:
		var player := Seated.new()
		player.client.state_received.connect(_on_state.bind(player))
		player.client.state_changed.connect(_on_change.bind(player))
		_players.append(player)
		player.client.start(LOOPBACK, _server.port(), _server.code())
	_stepped_ms = Time.get_ticks_msec()
	var until_ms := _stepped_ms + JOIN_LIMIT_MS
	while _seats.size() < PLAYERS and Time.get_ticks_msec() < until_ms:
		_step()
		OS.delay_msec(1)
	print("seated %d of %d" % [_seats.size(), PLAYERS])
	return _seats.size() == PLAYERS


## The host and then each player take the time that has passed, as their frames would.
func _step() -> void:
	var now := Time.get_ticks_msec()
	var delta := now - _stepped_ms
	_stepped_ms = now
	_server.step(delta)
	for player in _players:
		player.client.step(delta)
		if player.client.seat() > 0 and player.stats == null:
			player.stats = LinkStats.new(player.client.seat())
			_seats[player.client.seat()] = player


func _play() -> bool:
	var pictures := _seconds * PICTURES_A_SECOND
	var start_ms := Time.get_ticks_msec()
	for picture in pictures + 2 * TAIL_PICTURES:
		var due := start_ms + picture * 1000 / PICTURES_A_SECOND
		while Time.get_ticks_msec() < due:
			OS.delay_msec(1)
		if Time.get_ticks_msec() > _deadline_ms:
			print("over the deadline at picture %d" % picture)
			return false
		_picture(picture < pictures, picture < pictures + TAIL_PICTURES)
		if picture == pictures - 1:
			print("played %d pictures in %.1f s" % [pictures, (Time.get_ticks_msec() - start_ms) / 1000.0])
	return true


func _picture(send_inputs: bool, send_states: bool) -> void:
	_server.step(0)
	if send_states:
		for seat: int in _seats:
			var player := _seats[seat]
			if _server.send_state(seat, player.states_sent + 1, player.applied):
				player.states_sent += 1
			else:
				player.not_sent += 1
	_step()
	var now := Time.get_ticks_msec()
	for player in _players:
		if send_inputs:
			var seq := player.client.send_input(0.5, -0.5, 1)
			if seq > 0:
				player.inputs_sent += 1
				player.stats.sent(seq, now)
			else:
				player.not_sent += 1
		player.stats.step(now)


func _on_input(seat: int, message: Message) -> void:
	var player: Seated = _seats.get(seat)
	if player != null:
		player.inputs_at_host += 1
		player.applied = message.seq


func _on_state(_seq: int, ack: int, player: Seated) -> void:
	player.states_got += 1
	player.stats.answered(ack, Time.get_ticks_msec())


## A player who leaves their seat during the run would hide what was lost by coming back.
func _on_change(state: JoinClient.State, player: Seated) -> void:
	if player.stats != null and state != JoinClient.State.PLAYING and state != JoinClient.State.IDLE:
		player.drops += 1
		player.stats.cut()


func _judge() -> bool:
	var passed := true
	var total := {"sent": 0, "at_host": 0, "states": 0, "got": 0, "answered": 0, "lost": 0, "flying": 0}
	var pictures := _seconds * PICTURES_A_SECOND
	for seat in range(1, PLAYERS + 1):
		var player := _seats[seat]
		player.stats.finish(Time.get_ticks_msec())
		var run := player.stats.run
		print("PLAYER seat=%d inputs_sent=%d inputs_at_host=%d states_sent=%d states_got=%d not_sent=%d drops=%d" % [
			seat, player.inputs_sent, player.inputs_at_host, player.states_sent, player.states_got, player.not_sent,
			player.drops])
		passed = passed and player.inputs_sent == pictures and player.inputs_at_host == player.inputs_sent \
			and player.states_got == player.states_sent and run.received == player.inputs_sent \
			and player.not_sent == 0 and player.drops == 0
		total.sent += player.inputs_sent
		total.at_host += player.inputs_at_host
		total.states += player.states_sent
		total.got += player.states_got
		total.answered += run.received
		total.lost += run.lost
		total.flying += player.stats.flying()
	print("TOTAL inputs_sent=%d inputs_at_host=%d states_sent=%d states_got=%d answered=%d lost=%d flying=%d" % [
		total.sent, total.at_host, total.states, total.got, total.answered, total.lost, total.flying])
	return passed
