## The few things the sweep finder does with a UDP socket, over PacketPeerUDP. No call waits. IPv4 only.
extends RefCounted

## Any adapter, on a port the system picks.
const ANY_IPV4 := "0.0.0.0"

var _peer := PacketPeerUDP.new()


func open() -> Error:
	return _peer.bind(0, ANY_IPV4)


func send(address: String, port: int, packet: PackedByteArray) -> Error:
	var error := _peer.set_dest_address(address, port)
	return error if error != OK else _peer.put_packet(packet)


func has_packet() -> bool:
	return _peer.get_available_packet_count() > 0


func take_packet() -> PackedByteArray:
	return _peer.get_packet()


## Of the packet just taken.
func sender() -> String:
	return _peer.get_packet_ip()


func close() -> void:
	_peer.close()
