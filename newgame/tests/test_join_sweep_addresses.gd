## Which adapters are swept and in what order their addresses are asked. Every address is made up.
extends "res://tests/case.gd"

const Sweep := preload("res://scripts/join/sweep_addresses.gd")


func _adapter(name: String, addresses: Array, friendly := "") -> Dictionary:
	return {"name": name, "friendly": friendly if friendly != "" else name, "addresses": addresses}


func _own(interfaces: Array) -> Array:
	return Array(Sweep.own_addresses(interfaces))


func test_wifi_cable_and_hotspot_adapters_are_swept() -> void:
	for name: String in ["en0", "enp3s0", "wlan0", "swlan0", "ap0", "eth0", "bridge100"]:
		eq(_own([_adapter(name, ["192.168.1.20"])]), ["192.168.1.20"], name)


func test_the_windows_names_are_swept() -> void:
	for friendly: String in ["Wi-Fi", "Wi-Fi 2", "Ethernet", "Ethernet 3", "Local Area Connection* 10"]:
		eq(_own([_adapter("7", ["192.168.1.20"], friendly)]), ["192.168.1.20"], friendly)


func test_mobile_vpn_bluetooth_and_virtual_adapters_are_skipped() -> void:
	for name: String in ["rmnet_data0", "ccmni1", "pdp_ip0", "tun0", "utun3", "tap0", "ppp0", "ipsec0", "lo"]:
		eq(_own([_adapter(name, ["10.1.2.3"])]), [], name)
	for friendly: String in ["vEthernet (Default Switch)", "VMware Network Adapter VMnet8",
			"VirtualBox Host-Only Network", "Work VPN", "Bluetooth Network Connection"]:
		eq(_own([_adapter("7", ["10.1.2.3"], friendly)]), [], friendly)


func test_a_skip_word_wins_over_a_kept_name() -> void:
	eq(_own([_adapter("eth1", ["10.1.2.3"], "VirtualBox Ethernet")]), [], "VirtualBox")
	eq(_own([_adapter("7", ["10.1.2.3"], "Ethernet VPN")]), [], "VPN")


func test_only_private_ipv4_addresses_are_taken() -> void:
	var addresses := ["fe80:0:0:0:0:0:0:1", "203.0.113.5", "169.254.3.4", "127.0.0.1", "172.20.0.9"]
	eq(_own([_adapter("wlan0", addresses)]), ["172.20.0.9"], "the private one")
	eq(_own([_adapter("eth0", ["127.0.0.2"])]), [], "loopback by default")
	eq(Array(Sweep.own_addresses([_adapter("eth0", ["127.0.0.2"])], true)), ["127.0.0.2"], "loopback when set")


func test_only_3_adapters_are_swept_likeliest_first() -> void:
	var interfaces := [_adapter("eth0", ["172.16.0.2"]), _adapter("eth1", ["10.0.0.2"]),
		_adapter("wlan0", ["192.168.1.2"]), _adapter("wlan1", ["192.168.2.2"])]
	eq(_own(interfaces), ["192.168.1.2", "192.168.2.2", "10.0.0.2"], "three")


func test_the_order_is_last_good_then_join_number_then_the_rest() -> void:
	var interfaces := [_adapter("eth0", ["10.0.0.5"]), _adapter("wlan0", ["192.168.1.20"])]
	var got := Array(Sweep.targets(interfaces, 37, "192.168.1.9"))
	eq(got.slice(0, 6), ["192.168.1.9", "192.168.1.37", "10.0.0.37", "192.168.1.1", "192.168.1.2",
		"192.168.1.3"], "the first 6")
	# 254 addresses on each of 2 networks, less the device's own on each.
	eq(got.size(), 506, "count")
	var seen := {}
	for address: String in got:
		seen[address] = true
	eq(seen.size(), 506, "no address twice")
	eq([got.has("192.168.1.20"), got.has("10.0.0.5")], [false, false], "never our own")
	eq([got.has("192.168.1.254"), got.has("192.168.1.255"), got.has("192.168.1.0")], [true, false, false], "1-254")
	eq(got[-1], "10.0.0.254", "the other network last")


func test_a_join_number_outside_1_to_254_is_none() -> void:
	var interfaces := [_adapter("wlan0", ["192.168.1.20"])]
	for number: int in [0, -1, 255]:
		eq(Array(Sweep.join_targets(interfaces, number)), [], str(number))
		eq(Sweep.targets(interfaces, number, "")[0], "192.168.1.1", "first with %d" % number)
	eq(Array(Sweep.join_targets(interfaces, 1)), ["192.168.1.1"], "1")
	eq(Array(Sweep.join_targets(interfaces, 254)), ["192.168.1.254"], "254")
	eq(Array(Sweep.join_targets(interfaces, 20)), [], "our own number")


func test_a_last_good_address_that_is_public_or_ours_is_not_asked() -> void:
	var interfaces := [_adapter("wlan0", ["192.168.1.20"])]
	for wrong: String in ["203.0.113.5", "192.168.1.20", "nonsense"]:
		eq(Sweep.targets(interfaces, 0, wrong)[0], "192.168.1.1", wrong)
	eq(Sweep.targets(interfaces, 0, "10.9.9.9")[0], "10.9.9.9", "private, on another network")
	eq(Sweep.targets(interfaces, 0, "10.9.9.9").size(), 254, "with the 253")
