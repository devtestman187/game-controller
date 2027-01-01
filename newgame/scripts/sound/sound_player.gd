## What the players of effects, engines, music and the hosts' lines share: their time, the app going to the background,
## a bus under "Master" and letting go of a voice.
extends Node


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		set_away(true)
	elif what in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN]:
		set_away(false)


func _process(delta: float) -> void:
	step(delta)


## One picture's time passes; each player's own.
func step(_delta_s: float) -> void:
	pass


## The app goes to the background or comes back; each player's own.
func set_away(_away_now: bool) -> void:
	pass


## The bus's number; the first to ask for it makes it.
static func bus_of(bus_name: String) -> int:
	var bus := AudioServer.get_bus_index(bus_name)
	if bus < 0:
		AudioServer.add_bus()
		bus = AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, bus_name)
		AudioServer.set_bus_send(bus, "Master")
	return bus


## Stops a voice of this player's and lets it go; null is none. It leaves the tree with the picture, not at once: the
## app's way to the background is told to the whole tree, which lets no child be taken out meanwhile.
func free_voice(voice: AudioStreamPlayer) -> void:
	if voice == null:
		return
	voice.stop()
	voice.queue_free()
