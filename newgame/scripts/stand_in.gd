## Stand-in for the real game's work each picture: a busy loop on the main thread, and one 300-byte message out and
## one back over the device's own loopback, decoded on arrival at both ends.
extends RefCounted

const SIZE := 300
const HOST := "127.0.0.1"

var sent := 0
var received := 0
var bytes_out := 0
var bytes_back := 0

var _phone := PacketPeerUDP.new()
var _screen := PacketPeerUDP.new()
var _trip_usec := 0


## Keeps the calling thread busy for this long, by the clock.
static func busy(ms: float) -> void:
	var until := Time.get_ticks_usec() + int(ms * 1000.0)
	while Time.get_ticks_usec() < until:
		pass


static func encode(seq: int, sent_usec: int) -> PackedByteArray:
	var text := '{"seq":%d,"sent_usec":%d,"pad":"' % [seq, sent_usec]
	return (text + "x".repeat(SIZE - text.length() - 2) + '"}').to_ascii_buffer()


## {seq, sent_usec}, or empty when the packet is not one of these messages.
static func decode(packet: PackedByteArray) -> Dictionary:
	if packet.size() != SIZE:
		return {}
	var data: Variant = JSON.parse_string(packet.get_string_from_ascii())
	if not data is Dictionary:
		return {}
	var fields: Dictionary = data
	if not fields.has("seq") or not fields.has("sent_usec"):
		return {}
	return {"seq": int(fields.seq), "sent_usec": int(fields.sent_usec)}


func open() -> bool:
	if _screen.bind(0, HOST) != OK or _phone.bind(0, HOST) != OK:
		return false
	return _phone.set_dest_address(HOST, _screen.get_local_port()) == OK


## Once a picture: one message out, answer whatever has arrived, take in whatever has come back.
func exchange() -> void:
	var out := encode(sent, Time.get_ticks_usec())
	if _phone.put_packet(out) == OK:
		sent += 1
		bytes_out += out.size()
	while _screen.get_available_packet_count() > 0:
		var message := decode(_screen.get_packet())
		if message.is_empty():
			continue
		_screen.set_dest_address(_screen.get_packet_ip(), _screen.get_packet_port())
		_screen.put_packet(encode(message.seq, message.sent_usec))
	while _phone.get_available_packet_count() > 0:
		var packet := _phone.get_packet()
		var reply := decode(packet)
		if reply.is_empty():
			continue
		received += 1
		bytes_back += packet.size()
		_trip_usec += Time.get_ticks_usec() - int(reply.sent_usec)


## Average time there and back, in ms.
func trip_ms() -> float:
	return _trip_usec / 1000.0 / received if received else 0.0


func close() -> void:
	_phone.close()
	_screen.close()
