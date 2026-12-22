## The 8 seats and the secrets that lead back to them. A gone player's seat waits 6 minutes, so a locked phone or a
## Wi-Fi drop cannot swap players; after that a new player may have it. The secret is remembered still, and brings its player
## back to the same seat, or to the lowest free one when that was given away.
extends RefCounted

const Codec := preload("res://scripts/join/codec.gd")
const Player := preload("res://scripts/join/seat_player.gd")

## How long the seat of a silent or gone player is kept: a 5-minute phone lock and a minute to spare.
const SEAT_KEPT_MS := 360000
## As many secrets as seats; past that, the player gone longest is forgotten.
const REMEMBERED := 8

var _players: Array[Player] = []
var _numbered := 0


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


## Seats a new player under this secret. 0 when every seat is taken or waiting.
func take(connection: int, now_ms: int, secret: String) -> int:
	var player := Player.new()
	player.secret = secret
	player.connection = connection
	player.seat = _lowest_free(now_ms, player)
	if player.seat == 0:
		return 0
	_numbered += 1
	player.number = _numbered
	_players.append(player)
	_forget_the_oldest()
	return player.seat


## Puts a known secret's player, who must not be connected, on this connection. A seat is always left: at most 7
## others are remembered.
func come_back(secret: String, connection: int, now_ms: int) -> int:
	var player := _find(secret)
	if _is_taken(player.seat, now_ms, player):
		player.seat = _lowest_free(now_ms, player)
	player.connection = connection
	return player.seat


func leave(connection: int, now_ms: int) -> void:
	for player in _players:
		if player.connection == connection:
			player.connection = Player.NOWHERE
			player.gone_ms = now_ms


func _find(secret: String) -> Player:
	for player in _players:
		if player.secret == secret:
			return player
	return null


func _is_taken(seat: int, now_ms: int, asking: Player) -> bool:
	for player in _players:
		if player != asking and player.seat == seat:
			if player.connection != Player.NOWHERE or now_ms - player.gone_ms < SEAT_KEPT_MS:
				return true
	return false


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
