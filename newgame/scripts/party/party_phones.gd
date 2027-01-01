## The party's side of the phones: who came and went, the names they say and what they ask, and what each is told.
## No sockets and no clock: the host passes on what it heard and the time of each picture.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const Asks := preload("res://scripts/party/party_asks.gd")
const Names := preload("res://scripts/party/party_names.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Reward := preload("res://scripts/party/party_reward.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Moment := preload("res://scripts/house/house_moment.gd")
const Phone := preload("res://scripts/party/party_phone.gd")
const Told := preload("res://scripts/party/party_told.gd")
const News := preload("res://scripts/party/party_news.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const Codec := preload("res://scripts/join/codec.gd")
const Checks := preload("res://scripts/join/party_checks.gd")
const Message := preload("res://scripts/join/message.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## At most 10 messages a second to a phone.
const GAP_MS := 100
## Players are numbered from 1.
const NO_NUMBER := 0

## How many messages were made, so a test can tell that none is made when nothing changed.
var made := 0
## How often a lot's text was built, so a test can tell that none is built in a picture that changed nothing.
var lots_looked := 0
## How often a phone's news was compared field by field, so a test can tell that a picture with nothing new compares
## nothing.
var compared := 0
## The player color set every phone is told: the big screen's "Colorblind mode".
var colors := 0

var _party: Party
## Takes (player: int, message: Message) and returns false when the link took nothing.
var _send: Callable
## By player number; one that is gone leaves with its player.
var _phones: Dictionary[int, Phone] = {}
var _now_ms := 0
var _news := News.new()
## Goes up with every picture in which the party's news differed.
var _version := 0
## The party's phase at the last picture.
var _phase := Party.Phase.LOBBY
## Called when a new party begins: with these phones, on "Play again" and on "New party".
var _new_party: Callable


func _init(party: Party, send: Callable, new_party := Callable()) -> void:
	_party = party
	_send = send
	_new_party = new_party
	if _new_party.is_valid():
		_new_party.call()


## A phone was welcomed: in the lobby its player joins or is back, during a party a known player is back.
func came(seat: int, number: int) -> void:
	if _party.phase == Party.Phase.LOBBY:
		_party.join(seat, number)
	else:
		_party.set_here(number, true)
	var player := _party.player(number)
	if player == null:
		return
	# By the seat, which the phone is told too, so that it shows the same name.
	if player.name == "":
		player.name = Names.unique(Names.nameless(seat), _other_names(player))
	var phone: Phone = _phones.get(number)
	if phone == null:
		phone = Phone.new()
		phone.tried_ms = _now_ms - GAP_MS
		_phones[number] = phone
	phone.welcome(seat)


func gone(seat: int) -> void:
	for number: int in _phones:
		var phone := _phones[number]
		if phone.connected and phone.seat == seat:
			phone.connected = false
			_party.set_here(number, false)


## In the lobby only. A refused name, and one with no free number left, keeps the old one.
func named(number: int, name: String) -> void:
	var player := _party.player(number)
	if player == null or _party.phase != Party.Phase.LOBBY:
		return
	var cleaned := Names.clean(name)
	if cleaned == "":
		return
	var free := Names.unique(cleaned, _other_names(player))
	if free != "":
		player.name = free


## A request only: the party's rules judge it. An unknown word does nothing, and neither does a number below 1, which
## would stand for the big screen.
func asked(number: int, what: String, turn: int) -> void:
	# The words are in the order of Asks.What.
	var at := Message.WHATS.find(what)
	if number < 1 or at < 0:
		return
	Asks.take(_party, number, at as Asks.What, turn)


## A wished look, its animal the color's own when none is named; the party's rules judge it, and take one in the lobby
## only. It is answered even if it changed nothing: the phone's page already shows the pick, so it has to learn what it
## has.
func looked(number: int, color: int, hat: String, animal := "", face := PlayerLook.FACES[0]) -> void:
	var phone: Phone = _phones.get(number)
	if phone == null:
		return
	_party.wish(number, PlayerLook.new(color, hat, animal, face), not phone.told_looks)
	phone.looks = null


## One picture: every phone whose news changed is sent one message, at most once in GAP_MS. The party's news goes
## first, then a changed lot, then the looks. In the moment the lot goes ahead of the news, so a phone has its new
## reward before the news that shows it.
func step(delta_ms: int) -> void:
	_now_ms += delta_ms
	var back_in_lobby := _party.phase == Party.Phase.LOBBY and _phase != Party.Phase.LOBBY
	var left_the_end := _phase == Party.Phase.END and _party.phase != Party.Phase.END
	if (back_in_lobby or left_the_end) and _new_party.is_valid():
		_new_party.call()
	_phase = _party.phase
	if _news.changed(_party, colors):
		_version += 1
	var lapsed := NO_NUMBER
	for number: int in _phones:
		var phone := _phones[number]
		if not phone.connected and _party.player(number) == null:
			lapsed = number
			continue
		if back_in_lobby:
			phone.looks = null
		# A phone that is owed looks is asked whatever the party's news says.
		if phone.settled == _version and phone.looks != null:
			continue
		var player := _party.player(number)
		if phone.connected and player != null and _now_ms - phone.tried_ms >= GAP_MS:
			_tell_one(player, phone)
	# One a picture, as the store is not changed while it is walked. A phone that comes back after that is a new one.
	if lapsed != NO_NUMBER:
		_phones.erase(lapsed)


# A phone is settled only by a picture in which there was nothing to try for it: what the link did not take, and what
# waits behind the message that went now, is asked about again.
func _tell_one(player: Player, phone: Phone) -> void:
	if _party.phase == Party.Phase.REWARD and _tell_lot(player, phone):
		return
	if not _tell(player, phone) and not _tell_lot(player, phone) and not _tell_looks(player, phone):
		phone.settled = _version


# False when the lot has not changed, so nothing was tried.
func _tell_lot(player: Player, phone: Phone) -> bool:
	var count := player.rewards.size()
	var now := Vector3i(_party.turn, count, player.entries.size())
	if now == phone.lot_seen:
		return false
	var newest: PackedStringArray = []
	for reward: Reward in player.rewards.slice(maxi(count - Checks.LOT_NEWEST, 0)):
		newest.append(reward.text())
	var floors: PackedStringArray = []
	for entry: Entry in player.entries:
		floors.append(entry.text())
	lots_looked += 1
	var won := Message.WON_MARK.join(newest)
	var all_floors := Message.WON_MARK.join(floors)
	var group := _group_of(player)
	var text := "" if count == 0 and all_floors == "" else "%d %s %s %d" % [count, won, all_floors, group]
	if text == phone.lot_text:
		phone.lot_seen = now
		return false
	made += 1
	phone.tried_ms = _now_ms
	if _send.call(player.number, Message.lot(count, won, all_floors, group)):
		phone.lot_text = text
		phone.lot_seen = now
	return true


# Which group the player's newest floor falls in on the big screen; 0 where no moment plays or comes. The results page
# counts too: the phone is told its lot there, and it is not sent again when the moment starts.
func _group_of(player: Player) -> int:
	var moment := _party.phase == Party.Phase.RESULTS or _party.phase == Party.Phase.REWARD
	if not moment or _party.last_result == null or player.entries.is_empty():
		return 0
	var stars: Array[int] = []
	for other in _party.players:
		stars.append(0 if other.entries.is_empty() else other.entries[-1].stars)
	return Moment.group_of(stars, player.entries[-1].stars)


# Nothing is queued: a message the link did not take is made anew from the party as it then stands.
# False when there is no news, so nothing was tried.
func _tell(player: Player, phone: Phone) -> bool:
	if _says_the_same(player, phone):
		return false
	var message := _message_for(player)
	phone.tried_ms = _now_ms
	if _send.call(player.number, message):
		phone.sent = message
		phone.sent_who = Told.value("who", _party, player)
	return true


# False when the looks are the ones it has, so nothing was tried.
func _tell_looks(player: Player, phone: Phone) -> bool:
	var last := phone.looks
	if last != null and last.color == player.look.color and last.hat == player.look.hat \
			and last.animal == player.look.animal and last.face == player.look.face \
			and Looks.says(last.heads, _party.players) and Looks.says_toys(last.animals, last.faces, _party.players) \
			and Looks.says_picks(last.picks, _party.players, _party.pick_of):
		return false
	made += 1
	var message := Message.looks(player.look, Looks.heads(_party.players), Looks.picks(_party.players, _party.pick_of),
			Looks.animals(_party.players), Looks.faces(_party.players))
	phone.tried_ms = _now_ms
	if _send.call(player.number, message):
		phone.looks = message
		phone.told_looks = true
	return true


# Field by field: this is asked in every picture, and a message is made only of what is to be sent.
func _says_the_same(player: Player, phone: Phone) -> bool:
	if phone.sent == null:
		return false
	compared += 1
	for field: String in Codec.FIELDS[Message.PARTY]:
		var sent: Variant = phone.sent_who if field == "who" else phone.sent.get(field)
		if _value(field, player) != sent:
			return false
	return true


func _message_for(player: Player) -> Message:
	made += 1
	var message := Message.party()
	for field: String in Codec.FIELDS[Message.PARTY]:
		var value: Variant = _value(field, player)
		if field == "who":
			var name: String = value
			value = Names.to_wire(name)
		message.set(field, value)
	return message


# The color set is the screen's and not the party's, so the party's reader does not know it.
func _value(field: String, player: Player) -> Variant:
	return colors if field == "colors" else Told.value(field, _party, player)


func _other_names(player: Player) -> Array[String]:
	var names: Array[String] = []
	for other in _party.players:
		if other != player:
			names.append(other.name)
	return names

