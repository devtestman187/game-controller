## Steer as today's Dart rules have it: the signs and the gamepad mapping.
extends "res://tests/rally/rally_case.gd"

const Steer := preload("res://scripts/rally/steer.gd")


func test_steer_maps_to_its_sign() -> void:
	eq(Steer.sign_of(Steer.Kind.LEFT), -1, "left")
	eq(Steer.sign_of(Steer.Kind.NONE), 0, "none")
	eq(Steer.sign_of(Steer.Kind.RIGHT), 1, "right")


func test_a_gamepad_dx_steers_by_its_sign() -> void:
	eq(Steer.from_dx(-1), Steer.Kind.LEFT, "-1")
	eq(Steer.from_dx(0), Steer.Kind.NONE, "0")
	eq(Steer.from_dx(1), Steer.Kind.RIGHT, "1")
	eq(Steer.from_dx(-5), Steer.Kind.LEFT, "-5")
	eq(Steer.from_dx(7), Steer.Kind.RIGHT, "7")
