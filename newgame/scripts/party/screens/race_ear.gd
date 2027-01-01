## A sound gate's ear at the hosted race. It hears each of the host's pictures right after it was made, so that a sound
## comes with what the screen shows, and hears a picture once. Whoever holds it asks follow() every picture.
extends RefCounted

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Result := preload("res://scripts/party/party_result.gd")
const OnScreen := preload("res://scripts/party/game_on_screen.gd")

## Told the race's events, and with the host each picture of a race that is on the screen.
var _events: Callable
var _picture: Callable
## The host listened to, and whether its picture was heard since the last follow().
var _host: HostPage
var _heard := false


func _init(events: Callable, picture: Callable) -> void:
	_events = events
	_picture = picture


## Whether the host's race is on the screen, in the game or under its results. A host that made no picture since the
## last call is heard here.
func follow(host: HostPage) -> bool:
	_listen_to(host)
	var heard := _heard
	_heard = false
	if not _raced(host):
		return false
	if not heard:
		_picture.call(host)
	return true


func _listen_to(host: HostPage) -> void:
	if host == _host:
		return
	_host = host
	_heard = false
	# A host that comes back is still connected.
	if not host.stepped.is_connected(_on_stepped):
		host.party_host.race.happened.connect(_events)
		host.stepped.connect(_on_stepped.bind(host))


func _on_stepped(host: HostPage) -> void:
	if host == _host and _raced(host):
		_heard = true
		_picture.call(host)


static func _raced(host: HostPage) -> bool:
	return host.party_host.race.session != null and OnScreen.kind(host.party_host.party) == Result.Game.RALLY
