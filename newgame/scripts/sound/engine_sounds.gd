## Every racer's engine on the "Effects" bus: it is shown the race each picture and only reads it. The loops load ahead
## on a thread, and one that is not there yet is left out.
extends Node

const MusicLoader := preload("res://scripts/sound/music_loader.gd")
const EffectFiles := preload("res://scripts/sound/effect_files.gd")
const EffectsList := preload("res://scripts/sound/effects_list.gd")
const List := preload("res://scripts/sound/engine_list.gd")
const EngineCar := preload("res://scripts/sound/engine_car.gd")
const EngineLoop := preload("res://scripts/sound/engine_loop.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Limits := preload("res://scripts/limits.gd")
const AskAhead := preload("res://scripts/sound/ask_ahead.gd")

const BUS := "Effects"
## Each of N engines is N to this power as loud as one alone: four together are 3 dB above one.
const CROWD_POWER := -0.25
## Float slack for sums of picture times.
const SLACK := 0.0001

var loader := MusicLoader.new()

var _cars: Array[EngineCar] = []
## By engine type, its loops by step; null until a file has come.
var _loops: Dictionary[String, Array] = {}
var _waiting: Array[String] = []
var _ahead: AskAhead
var _making: Dictionary[String, EngineLoop] = {}
var _session: RaceSession
var _volume := 0
var _paused := false
var _leaving := false
var _away := false
## 1 while the hosts talk, 0 when not.
var _talk := 0.0


func _init() -> void:
	_ahead = AskAhead.new(_start)
	# The places are there from the start: a car taken before load_ahead() finds its loops as they come.
	for type: String in List.TYPE_OF.values():
		var loops: Array = []
		loops.resize(List.STEPS.size())
		_loops[type] = loops
	for i in Limits.RACE_CARS:
		var engine := EngineCar.new()
		_cars.append(engine)
		for player in engine.players:
			player.bus = BUS
			add_child(player)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		set_away(true)
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		set_away(false)


func _process(delta: float) -> void:
	step(delta)


func _exit_tree() -> void:
	for path: String in _making:
		_place(path, _making[path].take())
	_making.clear()


## Asks for every loop, a few a picture; step() goes on and collects them as they come.
func load_ahead() -> void:
	var wanted: Array[String] = []
	for type: String in List.TYPE_OF.values():
		wanted.append_array(List.paths(type))
	_ahead.add(wanted)


func _start(path: String) -> void:
	_waiting.append(path)
	loader.start(path)


## How many loops are being made into raw samples.
func making() -> int:
	return _making.size()


## One picture of a race; any number of times in one is the same. `for_one`: the screen shows one player's own car.
## `resume_left_ms`: what is left of the count that holds the race after a pause.
func follow(session: RaceSession, for_one: bool, resume_left_ms: int, paused: bool) -> void:
	var fresh := session != _session
	if fresh:
		_take_up(session)
	_leaving = false
	_paused = paused
	var standing := resume_left_ms > 0 or session.countdown_left_s() > 0.0
	for i in _cars.size():
		var engine := _cars[i]
		if engine.car == null:
			continue
		var others := for_one and i > 0
		engine.target = 0.0 if standing else List.place_of(engine.car.speed / engine.car.cruise)
		engine.done = others or engine.car.finished or session.race_over()
		if others:
			engine.fade = 0.0
		if fresh:
			engine.place = engine.target
			engine.fade = 0.0 if engine.done else 1.0
		# After a pause the cars stand for the count: they are not heard slowing down into it.
		if paused:
			engine.place = 0.0
	if paused:
		_silence()


## No race is on the screen: the engines fade.
func leave() -> void:
	_session = null
	_leaving = true


func stop_all() -> void:
	_session = null
	for engine in _cars:
		engine.drop()


## While the hosts talk (`talk_share` 0 to 1) the engines go down as the other effects do.
func under_talk(talk_share: float) -> void:
	_talk = talk_share


## The sounds' loudness in percent: at 0 the engines are off.
func set_volume(percent: int) -> void:
	_volume = percent
	if percent == 0:
		_silence()


func set_away(away: bool) -> void:
	_away = away
	for engine in _cars:
		for player in engine.players:
			player.stream_paused = away


func sounding(car_id: String) -> Array[AudioStreamPlayer]:
	for engine in _cars:
		if engine.car != null and engine.car.id == car_id:
			return engine.sounding()
	return []


func step(delta_s: float) -> void:
	_collect()
	if _away:
		return
	var nearer := 1.0 - exp(-delta_s / List.EASE_S)
	var engines := 0.0
	for engine in _cars:
		if engine.car == null:
			continue
		engine.place += (engine.target - engine.place) * nearer
		var going := engine.done or _leaving
		engine.fade = maxf(0.0, engine.fade - delta_s / List.FADE_S) if going else 1.0
		engines += engine.fade
	var db := EffectsList.ENGINE_DB + EffectsList.EFFECTS_UNDER_TALK_DB * _talk
	var each := db_to_linear(db) * pow(maxf(engines, 1.0), CROWD_POWER)
	var may_start := List.STARTS_A_PICTURE
	for engine in _cars:
		if engine.car == null or engine.fade <= SLACK or _paused or _volume == 0:
			engine.silence()
		else:
			may_start -= engine.sound(each * engine.fade, may_start)


func _take_up(session: RaceSession) -> void:
	_session = session
	var seen: Dictionary[String, int] = {}
	for i in _cars.size():
		if i >= session.players.size():
			_cars[i].drop()
			continue
		var player := session.players[i]
		var earlier: int = seen.get(player.animal, 0)
		seen[player.animal] = earlier + 1
		var type := List.type_of(player.animal)
		var car := session.sim.cars[player.id]
		_cars[i].take(car, type, _loops[type], List.SEAT_PITCH[earlier])


func _silence() -> void:
	for engine in _cars:
		engine.silence()


## A file that has come is turned into raw samples beside the pictures and put in its place when that is done.
func _collect() -> void:
	_ahead.next_picture()
	for path: String in _making.keys():
		if _making[path].done():
			_place(path, _making[path].take())
			_making.erase(path)
	for path: String in _waiting.duplicate():
		var state := loader.state(path)
		if state == MusicLoader.State.LOADING:
			continue
		_waiting.erase(path)
		if state == MusicLoader.State.FAILED:
			push_warning("cannot load the sound " + path)
			continue
		var taken := loader.take(path)
		if taken is AudioStreamOggVorbis:
			_making[path] = EngineLoop.new(taken)
		else:
			EffectFiles.loop_whole(taken)
			_place(path, taken)


func _place(path: String, loop: AudioStream) -> void:
	var name := path.get_file().get_basename()
	loop.resource_name = name
	var type := name.get_slice("-", 1)
	_loops[type][name.get_slice("-", 2).to_int() - 1] = loop
