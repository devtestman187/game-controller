## Which addresses a sweep asks, and in what order. `interfaces` has the shape of IP.get_local_interfaces().
## Only Wi-Fi, cable and hotspot adapters are swept: a question sent over mobile data or a VPN would leave the home.
extends RefCounted

const LocalAddress := preload("res://scripts/join/local_address.gd")
const Words := preload("res://scripts/join/finder_words.gd")

## Each adapter is up to 253 more questions a round; a device has one Wi-Fi, a cable and a hotspot.
const MAX_ADAPTERS := 3
## The last number of a device's address in a /24; 0 is the network and 255 is everybody.
const FIRST_HOST := 1
const LAST_HOST := 254
## Name starts for Apple, Android and Linux, compared in lower case. The list is a best guess.
const SWEPT_NAMES: Array[String] = ["en", "wlan", "swlan", "ap", "eth", "bridge"]
## Windows tells an adapter's kind only by its friendly name. "Local Area Connection* n" is its hotspot.
const SWEPT_FRIENDLY: Array[String] = ["wi-fi", "ethernet", "local area connection"]
## Mobile data and tunnels; these win over the swept names.
const SKIPPED_STARTS: Array[String] = ["rmnet", "ccmni", "pdp_ip", "tun", "utun", "tap", "ppp", "ipsec"]
## Virtual adapters and VPNs carry these anywhere in their names.
const SKIPPED_PARTS: Array[String] = ["vethernet", "vmware", "virtualbox", "vpn", "bluetooth"]
## LocalAddress.private_rank values, likeliest first, then loopback's.
const RANKS: Array[int] = [0, 1, 2, -1]


## One private address of each swept adapter, likeliest network first.
static func own_addresses(interfaces: Array, loopback_ok := false) -> PackedStringArray:
	var found: Array[String] = []
	for adapter: Dictionary in interfaces:
		if not _is_swept(str(adapter.get("name", "")), str(adapter.get("friendly", ""))):
			continue
		var addresses: Array = adapter.get("addresses", [])
		for address: String in addresses:
			if Words.is_private(address, loopback_ok):
				found.append(address)
				break
	var out := PackedStringArray()
	for rank in RANKS:
		for address in found:
			if LocalAddress.private_rank(address) == rank and out.size() < MAX_ADAPTERS:
				out.append(address)
	return out


## The join number on each swept network. A number that is no host's (0 for none typed) gives nothing.
static func join_targets(interfaces: Array, join_number: int, loopback_ok := false) -> PackedStringArray:
	var out: Dictionary[String, bool] = {}
	if join_number >= FIRST_HOST and join_number <= LAST_HOST:
		for own in own_addresses(interfaces, loopback_ok):
			out[_on_network_of(own, join_number)] = true
	_drop_own(out, interfaces)
	return PackedStringArray(out.keys())


## Every address to ask, the likely ones first, none twice and never the device's own.
static func targets(interfaces: Array, join_number: int, last_good: String,
		loopback_ok := false) -> PackedStringArray:
	# A dictionary keeps the order of first insertion.
	var out: Dictionary[String, bool] = {}
	if Words.is_private(last_good, loopback_ok):
		out[last_good] = true
	for address in join_targets(interfaces, join_number, loopback_ok):
		out[address] = true
	for own in own_addresses(interfaces, loopback_ok):
		for number in range(FIRST_HOST, LAST_HOST + 1):
			out[_on_network_of(own, number)] = true
	_drop_own(out, interfaces)
	return PackedStringArray(out.keys())


static func _is_swept(name: String, friendly: String) -> bool:
	var lower_name := name.to_lower()
	var lower_friendly := friendly.to_lower()
	for text: String in [lower_name, lower_friendly]:
		if SKIPPED_STARTS.any(func(start: String) -> bool: return text.begins_with(start)):
			return false
		if SKIPPED_PARTS.any(func(part: String) -> bool: return text.contains(part)):
			return false
	return (SWEPT_NAMES.any(func(start: String) -> bool: return lower_name.begins_with(start))
		or SWEPT_FRIENDLY.any(func(start: String) -> bool: return lower_friendly.begins_with(start)))


## The first three numbers of `own` with `number` as the fourth: a /24 is assumed, no mask is known.
static func _on_network_of(own: String, number: int) -> String:
	return "%s.%d" % [own.get_slice(".", 0) + "." + own.get_slice(".", 1) + "." + own.get_slice(".", 2), number]


## Every address of the device, swept adapter or not.
static func _drop_own(out: Dictionary[String, bool], interfaces: Array) -> void:
	for adapter: Dictionary in interfaces:
		var addresses: Array = adapter.get("addresses", [])
		for address: String in addresses:
			out.erase(address)
