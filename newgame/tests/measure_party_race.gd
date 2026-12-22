## The host's party race with a clock on it, for measure_party.gd: what the rules steps of each picture cost, and when
## a side a phone changed to is first handed to them.
extends "res://scripts/join/host_race.gd"

var rules_ms: Array[float] = []

var _from_us := 0
## By car id: the side waited for, when the phone changed to it and where its delay goes.
var _waiting: Dictionary[String, Steer.Kind] = {}
var _since_us: Dictionary[String, int] = {}
var _into: Dictionary[String, Array] = {}


## A phone changed its side. A change that is replaced before it arrives is not counted.
func pressed(id: String, held: Steer.Kind, into: Array[float]) -> void:
	_waiting[id] = held
	_since_us[id] = Time.get_ticks_usec()
	_into[id] = into


func _hand_inputs() -> void:
	super()
	var now := Time.get_ticks_usec()
	for id: String in _waiting.keys():
		if session._held.get(id) == _waiting[id]:
			_into[id].append((now - _since_us[id]) / 1000.0)
			_waiting.erase(id)
	_from_us = Time.get_ticks_usec()


# The first phone told comes straight after the rules steps.
func _tell(phone: Phone) -> void:
	if _from_us > 0:
		rules_ms.append((Time.get_ticks_usec() - _from_us) / 1000.0)
		_from_us = 0
	super(phone)
