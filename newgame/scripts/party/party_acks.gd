## The states a party's phones are sent, so that their link numbers mean something: which input was applied last, at
## most every GAP_MS and only when there is a newer one. A phone that sends none is sent none.
extends RefCounted

const HostServer := preload("res://scripts/join/host_server.gd")

## Two states a second: the race's ten messages a second may not grow by more.
const GAP_MS := 500


class Phone:
	var applied := 0
	var told := 0
	## The states sent on this connection, which the phone orders them by.
	var number := 0
	var waited_ms := 0


var _server: HostServer
var _phones: Dictionary[int, Phone] = {}


func _init(server: HostServer) -> void:
	_server = server


func came(seat: int) -> void:
	_phones[seat] = Phone.new()


func gone(seat: int) -> void:
	_phones.erase(seat)


func applied(seat: int, input: int) -> void:
	var phone: Phone = _phones.get(seat)
	if phone != null:
		phone.applied = input


## Right after the step that applied the inputs, so that the acked one's round trip holds no wait of the host's.
func step(delta_ms: int) -> void:
	for seat: int in _phones:
		var phone := _phones[seat]
		phone.waited_ms += delta_ms
		if phone.waited_ms >= GAP_MS and phone.applied > phone.told:
			phone.waited_ms = 0
			phone.told = phone.applied
			phone.number += 1
			_server.send_state(seat, phone.number, phone.applied)
