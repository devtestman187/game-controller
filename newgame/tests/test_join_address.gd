## Which of a device's addresses the host page asks players to type. All addresses here are made up.
extends "res://tests/case.gd"

const LocalAddress := preload("res://scripts/join/local_address.gd")


func _pick(found: Array) -> String:
	return LocalAddress.pick(PackedStringArray(found))


func test_skips_loopback_link_local_and_ipv6() -> void:
	eq(_pick(["127.0.0.1", "::1", "fe80::1", "169.254.3.4", "10.1.2.3"]), "10.1.2.3", "picked")


func test_home_range_comes_before_the_other_private_ranges() -> void:
	eq(_pick(["172.20.1.1", "10.1.2.3", "192.168.77.5"]), "192.168.77.5", "192.168 first")
	eq(_pick(["172.20.1.1", "10.1.2.3"]), "10.1.2.3", "then 10")


func test_172_range_ends_at_16_and_31() -> void:
	eq(_pick(["172.16.0.1"]), "172.16.0.1", "lowest")
	eq(_pick(["172.31.255.254"]), "172.31.255.254", "highest")
	eq(_pick(["172.15.0.1"]), "", "just under")
	eq(_pick(["172.32.0.1"]), "", "just over")


func test_no_private_address_gives_nothing() -> void:
	eq(_pick(["203.0.113.9", "::1", "not.an.ip", "10.1.2"]), "", "public or bad only")
	eq(_pick([]), "", "none at all")
