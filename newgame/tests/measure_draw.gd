## Where the script time of one picture of the big screen's race goes: four cars driven by the computer, 60 s of race
## after Go in exact 1/60 s pictures, microseconds per part. It runs the drawing's own steps one by one, so it also
## measures older drawing code.
## godot --headless --path newgame --script res://tests/measure_draw.gd
extends SceneTree

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const PartyHud := preload("res://scripts/race/race_party_hud.gd")
const Frame := preload("res://scripts/race/race_party_frame.gd")
const Spread := preload("res://scripts/race/race_spread.gd")

const SIZE := Vector2i(1920, 1080)
const STEP_S := 1.0 / 60.0
const PICTURES := 3600
## The share of the pictures that are under the p95 time.
const HIGH_SHARE := 0.95
## The parts of a picture, in the order they run; "room" is a second run of a piece of "part", not counted twice.
const PARTS: Array[String] = ["run_for", "poses", "cars","faces", "part", "pieces", "hud", "effects", "whole", "room"]

var _session: RaceSession
var _view: PartyView
var _hud: PartyHud
var _times: Dictionary[String, PackedInt64Array] = {}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_mount()
	await process_frame
	await process_frame
	_hud.lay_out(Rect2(Vector2.ZERO, Vector2(SIZE)))
	_view.show_session(_session)
	while _session.countdown_left_s() > 0.0:
		_session.run_for(STEP_S)
		_view.update(STEP_S)
		_hud.refresh(_session, STEP_S)
	for i in PICTURES:
		_picture()
	_report()
	quit(0)


func _mount() -> void:
	var options := Options.new()
	options.laps = 100
	var seats: Array[RacePlayer] = []
	for i in RaceSession.MAX_PLAYERS:
		seats.append(RacePlayer.new("p%d" % i, i))
	_session = RaceSession.new(options, 1, seats)
	for seat in seats:
		_session.set_away(seat.id, true)
	var viewport := SubViewport.new()
	viewport.size = SIZE
	root.add_child(viewport)
	_view = PartyView.new(true)
	viewport.add_child(_view)
	_hud = PartyHud.new()
	viewport.add_child(_hud)
	for part in PARTS:
		_times[part] = PackedInt64Array()


func _picture() -> void:
	var marks: Array[int] = [Time.get_ticks_usec()]
	_session.run_for(STEP_S)
	marks.append(Time.get_ticks_usec())
	# Older drawing code has no poses to work out.
	var poses: Object = _view.get("_poses")
	if poses != null:
		poses.call("update", STEP_S, _session)
	marks.append(Time.get_ticks_usec())
	# Older drawing code takes the rules' world where today's takes the session.
	_view._cars.call("place", _session if _session.get("blend") != null else _session.sim)
	marks.append(Time.get_ticks_usec())
	for body: Node3D in _view.cars.values():
		_view._turn_face(body)
	marks.append(Time.get_ticks_usec())
	_view._part_cars(PartyView.ASIDE_WIDTHS_PER_S * STEP_S)
	marks.append(Time.get_ticks_usec())
	_view._pieces.place(_session.sim, "")
	marks.append(Time.get_ticks_usec())
	_hud.refresh(_session, STEP_S)
	marks.append(Time.get_ticks_usec())
	# Older drawing code has no effects round the drivers.
	var effects: Object = _view.get("_effects")
	if effects != null:
		effects.call("update", STEP_S, poses, _view.camera, _hud.ranking.covered())
	marks.append(Time.get_ticks_usec())
	for i in marks.size() - 1:
		_times[PARTS[i]].append(marks[i + 1] - marks[i])
	_times["whole"].append(marks[-1] - marks[0])
	_times["room"].append(_room_us())


func _room_us() -> int:
	var from := Time.get_ticks_usec()
	var most := Spread.MOST * PartyView.HEAD_UNITS * PartyView.CAR_SCALE * PartyView.DRIVER_SCALE
	for id: String in _view.cars:
		Frame.room(_view.camera.transform, Vector2(SIZE), _view._drawn_outline(id), most)
	return Time.get_ticks_usec() - from


func _report() -> void:
	for part in PARTS:
		var times := _times[part].duplicate()
		times.sort()
		print("%-8s median %6d us   p95 %6d us" % [part, times[times.size() >> 1],
			times[int(times.size() * HIGH_SHARE)]])
	print("race over: %s, race time %.1f s" % [_session.race_over(), _session.sim.time_s])
