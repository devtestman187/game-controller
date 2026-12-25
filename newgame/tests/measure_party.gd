## A real window run of the party race: the app's start page, its Host page and four scripted phones on loopback that
## steer as computer drivers would, for one whole race. It prints the picture, rules and render times, the draw calls,
## the bytes a second each way for each phone and the time from a phone's change of side to the rules step that uses
## it, and with --shots=<folder> saves a picture mid race and one of the places.
## godot --path newgame --script res://tests/measure_party.gd [-- --shots=<folder>]
extends SceneTree

const Start := preload("res://scenes/start.tscn")
const StartPage := preload("res://scripts/start.gd")
const NetPage := preload("res://scripts/join/join_page.gd")
const Finder := preload("res://scripts/join/finder.gd")
const FakeFinder := preload("res://scripts/join/fake_finder.gd")
const LastHost := preload("res://scripts/join/last_host_file.gd")
const FakeLastHost := preload("res://tests/fake_last_host_file.gd")
const FakeRaceFile := preload("res://tests/fake_race_file.gd")
const Phone := preload("res://tests/measure_party_phone.gd")
const TimedRace := preload("res://tests/measure_party_race.gd")
const SpeedLog := preload("res://scripts/speed_log.gd")
const JoinClient := preload("res://scripts/join/join_client.gd")
const SecretFile := preload("res://scripts/join/secret_file.gd")
const FakeSecretFile := preload("res://tests/fake_secret_file.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")

const LOOPBACK := "127.0.0.1"
const SIZE := Vector2i(1920, 1080)
const PHONES := 4
## Two and a half times the usual pace, so that the five laps fit in the run.
const CAR_SPEED := 2.5
const MID_RACE_S := 20.0
const LIMIT_S := 105.0

var _shots := ""
var _start: StartPage
var _host: NetPage.HostPage
var _race: TimedRace
var _phones: Array[Phone] = []
var _frame_ms: Array[float] = []
var _render_cpu_ms: Array[float] = []
var _render_gpu_ms: Array[float] = []
var _draws: Array[float] = []
var _last_us := 0
var _owed_ms := 0.0
var _counting := false


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_shots = arg.substr(8)
	create_timer(LIMIT_S).timeout.connect(quit.bind(1))
	NetPage.default_finder = func(_interfaces: Callable) -> Finder: return FakeFinder.new()
	NetPage.default_interfaces = func() -> Array: return []
	NetPage.default_last_host = func() -> LastHost: return FakeLastHost.new()
	JoinClient.default_secret_file = func() -> SecretFile: return FakeSecretFile.new()
	# The scripted phones must not say this device's wished look.
	JoinParty.default_look_path = "res://build/probe/measure_no_look.json"
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_size(SIZE)
	await _open_host()
	await _seat_phones()
	_host.rally.button.pressed.emit()
	if not _host.rally.racing():
		print("MEASURE-PARTY FAIL no race")
		quit(1)
		return
	_setting_lines()
	await _race_through()
	_report()
	RenderingServer.frame_pre_draw.disconnect(_step_phones)
	for phone in _phones:
		phone.close()
	_start.queue_free()
	await process_frame
	quit(0)


func _open_host() -> void:
	_start = Start.instantiate()
	_start.args = PackedStringArray()
	root.add_child(_start)
	_start.open("join")
	await process_frame
	var page: NetPage = _start.current
	page.bind_address = LOOPBACK
	page.port = 0
	# A made-up address, so that no picture shows this PC's own.
	page.addresses = func() -> PackedStringArray: return PackedStringArray(["10.1.2.3"])
	# The whole window counts as safe, as on a TV: a window larger than this PC's screen would else be laid out as if
	# only the part on the screen showed.
	page.safe = Rect2(Vector2.ZERO, SIZE)
	page.host_button.pressed.emit()
	await process_frame
	_host = page.host
	_host.rally.race_file = FakeRaceFile.new('{"car_speed":%.2f}' % CAR_SPEED)
	_race = TimedRace.new(_host.server.send_race)
	_host.rally.race = _race
	# After every _process, so a phone's message waits for the host's next picture, as one from another device would.
	RenderingServer.frame_pre_draw.connect(_step_phones)


func _seat_phones() -> void:
	for i in PHONES:
		var phone := Phone.new()
		_phones.append(phone)
		phone.client.start(LOOPBACK, _host.server.port(), _host.server.code())
		while phone.client.seat() == 0:
			await process_frame


func _step_phones() -> void:
	var now := Time.get_ticks_usec()
	var passed_ms: float = 0.0 if _last_us == 0 else (now - _last_us) / 1000.0
	if _counting and passed_ms > 0.0:
		_frame_ms.append(passed_ms)
	_last_us = now
	# Whole ms, the rest waits, so that the phones' time does not run slow.
	_owed_ms += passed_ms
	var whole := int(_owed_ms)
	_owed_ms -= whole
	for phone in _phones:
		phone.step(whole, _race)


func _setting_lines() -> void:
	var lights := root.find_children("*", "DirectionalLight3D", true, false)
	var shadowed := lights.filter(func(l: DirectionalLight3D) -> bool: return l.shadow_enabled).size()
	print("SETTINGS window=%s view=%s screen=%s vsync=%d max_fps=%d refresh=%.1f renderer=%s" % [
		DisplayServer.window_get_size(), root.get_visible_rect().size, DisplayServer.screen_get_size(),
		DisplayServer.window_get_vsync_mode(), Engine.max_fps, DisplayServer.screen_get_refresh_rate(),
		RenderingServer.get_current_rendering_method()])
	print("SETTINGS msaa_3d=%d scaling_3d_mode=%d scaling_3d_scale=%.2f sun_lights=%d with_shadows=%d" % [
		root.msaa_3d, root.scaling_3d_mode, root.scaling_3d_scale, lights.size(), shadowed])


func _race_through() -> void:
	var rid := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var from := Time.get_ticks_msec()
	var shot_mid := false
	for phone in _phones:
		phone.start_counting()
	_counting = true
	while not _race.session.race_over():
		await RenderingServer.frame_post_draw
		_render_cpu_ms.append(RenderingServer.viewport_get_measured_render_time_cpu(rid))
		_render_gpu_ms.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		_draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		if not shot_mid and (Time.get_ticks_msec() - from) / 1000.0 > MID_RACE_S:
			shot_mid = true
			_save("p6-race-mid")
			# Saving takes the PC a moment; that gap is not a picture's.
			_last_us = 0
	_counting = false
	print("RACE seconds=%.1f" % ((Time.get_ticks_msec() - from) / 1000.0))
	for phone in _phones:
		phone.stop_counting()
	for i in 30:
		await RenderingServer.frame_post_draw
	_save("p6-race-places")


func _save(name: String) -> void:
	if _shots != "":
		var picture := root.get_texture().get_image()
		picture.save_png("%s/%s-%dx%d.png" % [_shots, name, picture.get_width(), picture.get_height()])


func _line(name: String, values: Array[float]) -> void:
	var s := SpeedLog.stats(values)
	print("MEASURE %s n=%d avg=%.3f p95=%.3f max=%.3f" % [name, s.frames, s.avg_ms, s.p95_ms, s.max_ms])


func _report() -> void:
	_line("picture_interval_ms", _frame_ms)
	_line("render_cpu_ms", _render_cpu_ms)
	_line("render_gpu_ms", _render_gpu_ms)
	_line("rules_ms", _race.rules_ms)
	_line("draw_calls", _draws)
	for i in _phones.size():
		print("PHONE %d %s" % [i + 1, _phones[i].bytes_line()])
	var delays: Array[float] = []
	for phone in _phones:
		delays.append_array(phone.delays_ms)
	_line("press_to_rules_ms", delays)
