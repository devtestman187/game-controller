## The lobby of "Play here": the town with the player's lot and the free ones, Start under it, Settings and Back in the
## corners and the player's own toy, which opens the picking page. No phone can join, so there is no join card.
extends "res://scripts/party/screens/lobby_page.gd"

signal toy_chosen
## The Settings page over this one was closed; the name or the colors may be others now.
signal settings_closed

const AloneToy := preload("res://scripts/party/screens/alone_toy.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

var _toy := AloneToy.make()


func _init() -> void:
	super()
	_toy.pressed.connect(toy_chosen.emit)
	add_child(_toy)


func show_host(host: HostPage, town: TownGate) -> void:
	super(host, town)
	_card.visible = false


func lay_out(area: Rect2) -> void:
	super(area)
	AloneToy.place(_toy, area)


func show_toy(look: PlayerLook) -> void:
	AloneToy.show_look(_toy, look)


func focus_toy() -> void:
	_toy.grab_focus()


## While another page stands over this one: the town is built as the party now is, where it is not drawn, so that it
## stands when the lobby comes.
func build_ahead() -> void:
	_town.set_backstage(true)
	_seen.forget()
	_build_town(_host.party_host.party)


## With no card, the town has all the room under the corner button; a newest reward's empty sky may reach behind it.
func _build_town(party: Party) -> void:
	if not _area.has_area() or not _seen.differs(party, _area, Rect2(), get_viewport_rect().size):
		return
	var high := get_viewport_rect().size.y
	var above := maxf(0.0, Parts.corner_rect(_area).end.y - high * EMPTY_SKY)
	var below := high - Parts.main_rect(_area).position.y
	var lots := TownGate.lots_of(party)
	lot_lists += 1
	_town.welcome(lots, _lawn.revealed)
	_lawn.ask(lots, above, below, TownGate.sides_of(_area, get_viewport_rect().size.x))


func focus_settings() -> void:
	super()
	settings_closed.emit()


## The toy stands left of Start; up from it is Back, up from Start is Settings, and down from Settings is the toy.
func _link_focus() -> void:
	super()
	_settings.focus_neighbor_bottom = _settings.get_path_to(_toy)
	_start.focus_neighbor_left = _start.get_path_to(_toy)
	Focus.neighbors(_toy, _toy, _back, _start, _toy)
	Focus.ring([_settings, _back, _toy, _start])
