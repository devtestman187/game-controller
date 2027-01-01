## The host's side of the party race: which phone has which car, what each car is told, who drives it while its phone
## is gone, and what each phone is sent. No nodes and no clock: the page passes on who joined, left and pressed, and the
## time of each picture. It must hear of every phone from the start of hosting, race or not.
extends RefCounted

## What happened in a picture's rule steps, for whoever listens; the session's own list stays for its taker.
signal happened(events: Array[RallySimEvent])

const RallySimEvent := preload("res://scripts/rally/rally_sim_event.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Options := preload("res://scripts/race/race_options.gd")
const Steer := preload("res://scripts/rally/steer.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Message := preload("res://scripts/join/message.gd")
const Phone := preload("res://scripts/join/host_race_phone.gd")
const Entry := preload("res://scripts/join/host_race_entry.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Limits := preload("res://scripts/limits.gd")

## A car goes straight this long after its phone's last input, so that a lost release leaves no car turning.
const STRAIGHT_MS := 500
## At most 10 messages a second to a phone.
const GAP_MS := 100
## Told again this often when nothing changes, so that a phone that missed it is soon right.
const REPEAT_MS := 1000
## For step(): no exact time is given, so the picture lasted its whole milliseconds.
const AS_WHOLE_MS := -1.0

## The race that runs or whose places show, for drawing; null when there is none.
var session: RaceSession
## While on, no time passes for the race; the phones are still heard and told. A new race and "Back" end it.
var paused := false

## Takes (seat: int, message: Message) and returns false when the link took nothing.
var _send: Callable
## By the player's number, which stays with a player whatever seat they come back to.
var _phones: Dictionary[int, Phone] = {}
var _now_ms := 0
## The message a phone's facts are written into to see whether they changed. Once handed to the link it is the link's and
## the phone's: the next one is new.
var _next: Message
## A race was started and nothing has happened since: no picture, no phone come or gone, no Back.
var _untouched := false


func _init(send: Callable) -> void:
	_send = send


func joined(seat: int, player: int) -> void:
	_untouched = false
	var phone: Phone = _phones.get(player)
	if phone == null:
		phone = Phone.new()
		_phones[player] = phone
	phone.seat = seat
	phone.connected = true
	phone.forget_link()


func gone(seat: int) -> void:
	_untouched = false
	for player: int in _phones.keys():
		var phone := _phones[player]
		if phone.connected and phone.seat == seat:
			phone.connected = false
			phone.away = true
			phone.forget_link()
			if phone.car == "":
				_phones.erase(player)


## `x` is -1, 0 or 1; any other value changes nothing.
func input(seat: int, x: float) -> void:
	var phone := _on(seat)
	if phone == null or (x != -1.0 and x != 0.0 and x != 1.0):
		return
	phone.held = Steer.from_dx(int(x))
	phone.fresh = true


## The id of this player's car in the race that is on, or "" for none.
func car_of(player: int) -> String:
	var phone: Phone = _phones.get(player)
	return "" if phone == null else phone.car


## A new race, also for "Again". Who plays is the roster, whether their phone is here or not; without one, the first
## connected seats. False, and nothing changes, with nobody to play, with a roster longer than the track has cars, or
## when called a second time at once (a double press), which would put another race in the first one's place.
func start(options: Options, race_seed: int, roster: Array[Entry] = []) -> bool:
	if _untouched or roster.size() > RaceSession.MAX_PLAYERS:
		return false
	if roster.is_empty() and not _phones.values().any(func(p: Phone) -> bool: return p.connected):
		return false
	_clear_cars()
	var seated := _connected() if roster.is_empty() else _rostered(roster)
	seated.sort_custom(func(a: Phone, b: Phone) -> bool: return a.seat < b.seat)
	var players := _give_cars(seated.slice(0, RaceSession.MAX_PLAYERS))
	var scores: Dictionary[String, float] = {}
	for entry in roster:
		scores[car_of(entry.number)] = float(entry.points)
	paused = false
	session = RaceSession.new(options, race_seed, players, scores)
	_untouched = true
	return true


func _connected() -> Array[Phone]:
	var out: Array[Phone] = []
	for phone: Phone in _phones.values():
		if phone.connected:
			out.append(phone)
	return out


# A player whose phone is not here gets one kept for them: the stand-in drives until that number is back.
func _rostered(roster: Array[Entry]) -> Array[Phone]:
	var out: Array[Phone] = []
	for entry in roster:
		var phone: Phone = _phones.get(entry.number)
		if phone == null:
			phone = Phone.new()
			phone.connected = false
			_phones[entry.number] = phone
		if not phone.connected:
			phone.seat = entry.seat
			phone.away = true
		phone.look = entry.look
		out.append(phone)
	return out


## "Back": no race, and every phone waits.
func stop() -> void:
	_untouched = false
	paused = false
	session = null
	_clear_cars()


## A picture's time in seconds: the exact one where it is given.
static func seconds_of(delta_ms: int, exact_s: float) -> float:
	return delta_ms / 1000.0 if exact_s < 0.0 else exact_s


## One picture: what was heard since the last one counts from now, the race moves on and the phones are told.
func step(delta_ms: int, exact_s := AS_WHOLE_MS) -> void:
	_untouched = false
	_now_ms += delta_ms
	for phone: Phone in _phones.values():
		if phone.fresh:
			phone.fresh = false
			phone.heard_ms = _now_ms
			phone.away = false
	if session != null and not paused:
		_hand_inputs()
		var events := session.run_for(seconds_of(delta_ms, exact_s))
		if not events.is_empty():
			happened.emit(events)
	for phone: Phone in _phones.values():
		if phone.connected:
			_tell(phone)


func _on(seat: int) -> Phone:
	for phone: Phone in _phones.values():
		if phone.connected and phone.seat == seat:
			return phone
	return null


func _clear_cars() -> void:
	for player: int in _phones.keys():
		var phone := _phones[player]
		phone.car = ""
		phone.look = null
		phone.away = false
		if not phone.connected:
			_phones.erase(player)


# A roster names each look. Without one, a seat within the race's colors keeps its own, so it is the same race after
# race; the others take the lowest left.
func _give_cars(seated: Array[Phone]) -> Array[RacePlayer]:
	var free: Array[int] = []
	# A race has a color a car, fewer than the messages take.
	for color in Limits.RACE_CARS:
		if not seated.any(func(p: Phone) -> bool: return PlayerLook.of_seat(p.seat).color == color):
			free.append(color)
	var players: Array[RacePlayer] = []
	for phone in seated:
		phone.car = "s%d" % phone.seat
		var own := phone.look
		if own == null:
			own = PlayerLook.of_seat(phone.seat)
			if own.color >= Limits.RACE_CARS:
				own = PlayerLook.of_color(free.pop_front())
		phone.color = own.color
		players.append(RacePlayer.new(phone.car, own.color, own.hat, own.animal, own.face))
	return players


func _hand_inputs() -> void:
	for phone: Phone in _phones.values():
		if phone.car != "":
			session.set_away(phone.car, phone.away)
			var held := phone.held if _now_ms - phone.heard_ms < STRAIGHT_MS else Steer.Kind.NONE
			session.set_input(phone.car, held)


# Nothing is queued: a message the link did not take is made anew from the race as it then stands.
func _tell(phone: Phone) -> void:
	if _now_ms - phone.tried_ms < GAP_MS:
		return
	var message := _message_for(phone)
	if _says_the_same(message, phone.sent) and _now_ms - phone.sent_ms < REPEAT_MS:
		return
	phone.tried_ms = _now_ms
	_next = null
	if _send.call(phone.seat, message):
		phone.sent = message
		phone.sent_ms = _now_ms


# Field by field and not as text: this is asked in every picture, and text is made only of what is sent.
static func _says_the_same(message: Message, sent: Message) -> bool:
	if sent == null:
		return false
	for field: String in Codec.FIELDS[Message.RACE]:
		if message.get(field) != sent.get(field):
			return false
	return true


## Every field of a race message is written each time: the one before may have been worked out for another phone.
func _message_for(phone: Phone) -> Message:
	if _next == null:
		_next = Message.new()
	var message := _next
	message.type = Message.RACE
	if session == null or phone.car == "":
		# A waiting phone has no place or lap; these are the least the codec takes.
		message.phase = Message.PHASE_WAIT
		message.place = 1
		# The cars of the race that is on: more than 1 tells the phone that one runs without it.
		message.of = 1 if session == null else session.sim.cars.size()
		message.lap = 0
		message.laps = 1
		message.bolts = 0
		message.color = PlayerLook.of_seat(phone.seat).color % Limits.RACE_CARS
		return message
	message.phase = _phase()
	message.place = session.step_place_of(phone.car)
	message.of = session.sim.cars.size()
	message.lap = mini(session.lap_of(phone.car), Codec.RACE_MAX_LAPS)
	message.laps = mini(session.sim.settings.laps, Codec.RACE_MAX_LAPS)
	message.bolts = mini(session.bolts_of(phone.car), Codec.RACE_MAX_BOLTS)
	message.color = phone.color
	return message


func _phase() -> String:
	if session.race_over():
		return Message.PHASE_DONE
	return Message.PHASE_COUNT if session.countdown_left_s() > 0.0 else Message.PHASE_RACE
