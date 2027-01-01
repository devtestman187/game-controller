## Where the script time of one picture of the big screen's race goes: four cars driven by the computer, 60 s of race
## after Go in exact 1/60 s pictures, microseconds per part. It runs the drawing's own steps one by one, so it also
## measures older drawing code. Then the same again at the drawing's busiest (the lines that begin with "busy"): the
## whale celebrating, and a winner, a gain, a knock taken and a knock given all showing at once. Last, "won " has the
## winner alone celebrating. "stars" is the whole search for the winner's stars' places as the cars turn.
## godot --headless --path newgame --script res://tests/measure_draw.gd
extends SceneTree

const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const PartyHud := preload("res://scripts/race/race_party_hud.gd")
const ScreenRoom := preload("res://scripts/race/race_screen_room.gd")
const Spread := preload("res://scripts/race/race_spread.gd")
const DriverState := preload("res://scripts/race/race_driver_state.gd")
const Acts := preload("res://scripts/race/race_whale_acts.gd")
const Effects := preload("res://scripts/race/race_effects.gd")
const WinStars := preload("res://scripts/race/race_win_stars.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")

const SIZE := Vector2i(1920, 1080)
const STEP_S := 1.0 / 60.0
const PICTURES := 3600
## The share of the pictures that are under the p95 time.
const HIGH_SHARE := 0.95
## The parts of a picture, in the order they run; "room" is a second run of a piece of "part" and "stars" one of a
## piece of "effects", neither counted twice.
const PARTS: Array[String] = ["run_for", "whale", "poses", "cars", "faces", "part", "boxes", "pieces", "hud",
	"effects", "whole", "room"]
const BUSY := "busy "
const WON := "won "
## What the four drivers show in the busy pictures, in grid order.
const BUSY_KINDS: Array[DriverState.Kind] = [DriverState.Kind.WIN, DriverState.Kind.GAIN, DriverState.Kind.BUMPED,
	DriverState.Kind.BUMP]
## How long each of them has been showing: past the pop and well before the shortest one ends.
const BUSY_SINCE_S := 0.2
## The celebration is held within this much of its start, so that it never ends.
const BUSY_WHALE_S := 3.9

var _session: RaceSession
var _view: PartyView
var _hud: PartyHud
var _times: Dictionary[String, PackedInt64Array] = {}
## A second search beside the effects' own, fed the same: asked twice, theirs would find every place still free.
var _stars := WinStars.new(Effects.WIN_AT, DriverMesh.WIN_HANDS.size())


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
		_picture("", i)
	_report("")
	for i in PICTURES:
		_picture(BUSY, i)
	_report(BUSY)
	_report_shown()
	for i in PICTURES:
		_picture(WON, i)
	_report(WON)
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
	_view = PartyView.new()
	viewport.add_child(_view)
	_hud = PartyHud.new()
	viewport.add_child(_hud)
	for part in PARTS:
		_times[part] = PackedInt64Array()
		_times[BUSY + part] = PackedInt64Array()
		_times[WON + part] = PackedInt64Array()
	_times[BUSY + "stars"] = PackedInt64Array()
	_times[WON + "stars"] = PackedInt64Array()


func _picture(busy: String, i: int) -> void:
	if not busy.is_empty():
		_make_busy(busy, i)
	var marks: Array[int] = [Time.get_ticks_usec()]
	_session.run_for(STEP_S)
	marks.append(Time.get_ticks_usec())
	# Older drawing code has no whale.
	if _view.has_method("_move_whale"):
		_view.call("_move_whale", STEP_S)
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
	_part_and_write()
	marks.append(Time.get_ticks_usec())
	_view._screen.box_cars()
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
	for part in marks.size() - 1:
		_times[busy + PARTS[part]].append(marks[part + 1] - marks[part])
	_times[busy + "whole"].append(marks[-1] - marks[0])
	_times[busy + "room"].append(_room_us())
	if not busy.is_empty():
		_times[busy + "stars"].append(_stars_us())


# Parting the cars ends with their one write; older drawing code writes them as it places and parts them.
func _part_and_write() -> void:
	var moves := _view._screen.moves(PartyView.ASIDE_WIDTHS_PER_S * STEP_S)
	for id in moves:
		_view._cars.shift(id, moves[id])
	if _view._cars.has_method("write"):
		_view._cars.call("write")


# Holds the whale in its celebration and each driver in a reaction of their own, so that every shape is out.
func _make_busy(busy: String, i: int) -> void:
	var ids: Array = _view.cars.keys()
	var poses: Object = _view.get("_poses")
	for car in ids.size():
		var state: DriverState = poses.call("of", ids[car])
		state.kind = BUSY_KINDS[car] if busy == BUSY or car == 0 else DriverState.Kind.PLAIN
		state.since_s = BUSY_SINCE_S
	var whale: Object = _view.get("_whale")
	if whale != null:
		var acts: Acts = whale.get("_acts")
		acts.winner = ids[0]
		acts.kind = Acts.Kind.CELEBRATION
		acts.at_s = fmod(i * STEP_S, BUSY_WHALE_S)


# The winner's stars' own search for free places, with the hands the effects have just put on the screen.
func _stars_us() -> int:
	var effects: Effects = _view.get("_effects")
	var winner: Node3D = _view.cars.values()[0]
	var driver := (winner.get_node("Driver") as Node3D).global_transform
	var head := driver * Effects.HEAD_MIDDLE
	var half_px := Effects.HEAD_HALF * driver.basis.get_scale().x * effects._focal / effects._depth(head)
	var size := Effects.SIZE[Effects.Shape.WIN_STARS]
	var sizes := Vector3(half_px, size * (1.0 + Effects.PULSE) * half_px, (size * Effects.ROOM + Effects.BOB) * half_px)
	var middle := _view.camera.unproject_position(head)
	_stars.hands = effects._win.hands
	_stars.screen = effects._win.screen
	_stars.keep_off = effects._win.keep_off
	var from := Time.get_ticks_usec()
	_stars.lay(middle, sizes)
	return Time.get_ticks_usec() - from


func _room_us() -> int:
	var from := Time.get_ticks_usec()
	var most := Spread.MOST * ScreenRoom.HEAD_UNITS * PartyView.CAR_SCALE * PartyView.DRIVER_SCALE
	for id: String in _view.cars:
		_view._screen._outlined_room(id, most)
	return Time.get_ticks_usec() - from


func _report(busy: String) -> void:
	var parts: Array[String] = PARTS.duplicate()
	if not busy.is_empty():
		parts.append("stars")
	for part in parts:
		var times := _times[busy + part].duplicate()
		times.sort()
		print("%-13s median %6d us   p95 %6d us" % [busy + part, times[times.size() >> 1],
			times[int(times.size() * HIGH_SHARE)]])
	print("race over: %s, race time %.1f s" % [_session.race_over(), _session.sim.time_s])


# What the last busy picture had out, so that a reader sees it was busy.
func _report_shown() -> void:
	var effects: Effects = _view.get("_effects")
	var whale: Object = _view.get("_whale")
	var drops := 0
	if whale != null:
		var places: Array = whale.get("drop_places")
		drops = places.size()
	print("shown: arrows %d, stars %d, puffs %d, whale drops %d" % [
		effects.arrows.multimesh.visible_instance_count, effects.stars.multimesh.visible_instance_count,
		effects.puffs.multimesh.visible_instance_count, drops])
