## The sweep over a real UDP socket finds a real host on loopback.
extends "res://tests/join_net_case.gd"

const SweepFinder := preload("res://scripts/join/sweep_finder.gd")
const UdpSocket := preload("res://scripts/join/udp_socket.gd")
const FoundHost := preload("res://scripts/join/found_host.gd")


## The device calls itself .2, so the host's .1 is among the addresses swept.
func _interfaces() -> Array:
	return [{"name": "eth0", "friendly": "eth0", "addresses": ["127.0.0.2"]}]


func test_the_sweep_finds_the_hosts_answerer() -> void:
	start()
	var finder := SweepFinder.new(UdpSocket.new(), _interfaces, server.port(), true)
	finder.start()
	check(until(func() -> bool:
		finder.step(TICK_MS)
		return not finder.hosts().is_empty()), "found")
	var found: Array[String] = []
	for host: FoundHost in finder.hosts():
		found.append("%s:%d %s" % [host.address, host.port, host.name])
	eq(found, ["127.0.0.1:%d Computer" % server.port()] as Array[String], "the host")
	finder.stop()
