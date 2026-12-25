## The 8 seats and the secrets that lead back to them, of which only the SHA-256 is held. In a lobby (joining open) a
## gone player's seat waits 30 s; while a party is on (joining closed) it waits until the party ends. A lapsed player's
## secret is remembered still, and brings them back to the same seat, or to the lowest free one when that was given away.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const Player := preload("res://scripts/join/seat_player.gd")

## How long a lobby keeps the seat of a silent or gone player: a short Wi-Fi drop must not swap players, and a player
## who walked off must not hold up the party.
const SEAT_KEPT_MS := 30000
## As many secrets as seats; past that, the player gone longest is forgotten.
const REMEMBERED := 8

## How many players may hold a seat at once, 1 to Codec.SEATS.
var cap := Codec.SEATS:
	set(players):
		cap = clampi(players, 1, Codec.SEATS)

var _players: Array[Player] = []
var _numbered := 0
var _closed := false


## The number of the player on this connection, or 0.
func number_of(connection: int) -> int:
	for player in _players:
		if connection != Player.NOWHERE and player.connection == connection:
			return player.number
	return 0


func knows(secret: String) -> bool:
	return _find(secret) != null


## The connection this secret's player is on now, or Player.NOWHERE.
func connection_of(secret: String) -> int:
	var player := _find(secret)
	return player.connection if player != null else Player.NOWHERE


## Seats a new player under this secret. 0 when the cap is reached by players here or waiting.
func take(connection: int, now_ms: int, secret: String) -> int:
	var player := Player.new()
	player.secret_hash = secret.sha256_text()
	player.connection = connection
	if _is_full(now_ms, player):
		return 0
	player.seat = _lowest_free(now_ms, player)
	_numbered += 1
	player.number = _numbered
	_players.append(player)
	_forget_the_oldest()
	return player.seat


## Puts a known secret's player, who must not be connected, on this connection. A player who lost their seat counts
## against the cap like a new one: 0, and nothing changes, when it is reached.
func come_back(secret: String, connection: int, now_ms: int) -> int:
	var player := _find(secret)
	if not _holds(player, now_ms):
		if _is_full(now_ms, player):
			return 0
		if _is_taken(player.seat, now_ms, player):
			player.seat = _lowest_free(now_ms, player)
	player.connection = connection
	return player.seat


func leave(connection: int, now_ms: int) -> void:
	for player in _players:
		if player.connection == connection:
			player.connection = Player.NOWHERE
			player.gone_ms = now_ms


func is_closed() -> bool:
	return _closed


## Start: the players of these numbers are the party, whatever their 30 s say, and everybody else is forgotten.
func close_joining(numbers: Array[int]) -> void:
	_players = _players.filter(func(player: Player) -> bool: return numbers.has(player.number))
	_closed = true


## Back to the lobby from a party: the party's players are these numbers, and the seat of anyone else who is away is let
## go at once, not after the lobby's 30 s. A player still on a connection stays, and joining is not closed by this.
func keep_only(numbers: Array[int]) -> void:
	_players = _players.filter(func(player: Player) -> bool: return numbers.has(player.number) or player.connection != Player.NOWHERE)


func open_joining() -> void:
	_closed = false


## The players who hold a seat, as copies with only what is saved: number, seat and the secret's hash.
func saved_players(now_ms: int) -> Array[Player]:
	var out: Array[Player] = []
	for player in _holders(now_ms):
		out.append(_copy(player))
	return out


## The highest player number given so far.
func numbered() -> int:
	return _numbered


## Puts a saved party back, everyone away and joining closed, so no seat lapses before its phone is heard. False, and
## nothing changes, when a seat or number cannot be.
func restore(players: Array[Player], highest_number: int, now_ms: int) -> bool:
	var seats: Dictionary[int, bool] = {}
	var numbers: Dictionary[int, bool] = {}
	for player in players:
		if player.seat < 1 or player.seat > Codec.SEATS or player.number < 1:
			return false
		seats[player.seat] = true
		numbers[player.number] = true
	if seats.size() != players.size() or numbers.size() != players.size():
		return false
	_players.clear()
	_numbered = maxi(_numbered, highest_number)
	for saved in players:
		var player := _copy(saved)
		player.gone_ms = now_ms
		_players.append(player)
		_numbered = maxi(_numbered, player.number)
	_closed = true
	return true


func _copy(player: Player) -> Player:
	var copy := Player.new()
	copy.secret_hash = player.secret_hash
	copy.number = player.number
	copy.seat = player.seat
	return copy


func _find(secret: String) -> Player:
	var secret_hash := secret.sha256_text()
	for player in _players:
		if player.secret_hash == secret_hash:
			return player
	return null


func _holds(player: Player, now_ms: int) -> bool:
	return _closed or player.connection != Player.NOWHERE or now_ms - player.gone_ms < SEAT_KEPT_MS


func _holders(now_ms: int) -> Array[Player]:
	var out: Array[Player] = []
	for player in _players:
		if _holds(player, now_ms):
			out.append(player)
	return out


func _is_full(now_ms: int, asking: Player) -> bool:
	var others := 0
	for player in _holders(now_ms):
		if player != asking:
			others += 1
	return others >= cap


func _is_taken(seat: int, now_ms: int, asking: Player) -> bool:
	for player in _holders(now_ms):
		if player != asking and player.seat == seat:
			return true
	return false


## Only asked when fewer than the cap hold a seat, so one is free.
func _lowest_free(now_ms: int, asking: Player) -> int:
	for seat in range(1, Codec.SEATS + 1):
		if not _is_taken(seat, now_ms, asking):
			return seat
	return 0


func _forget_the_oldest() -> void:
	if _players.size() <= REMEMBERED:
		return
	var oldest: Player = null
	for player in _players:
		if player.connection == Player.NOWHERE and (oldest == null or player.gone_ms < oldest.gone_ms):
			oldest = player
	_players.erase(oldest)
