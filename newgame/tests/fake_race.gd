## A race whose shown numbers a test sets. The cars stay the real ones, so a test can move them.
extends "res://scripts/race/race_session.gd"

var countdown_s := 0.0
var last_call_s := 0.0
var lap_shown := 1
var bolts_shown := 0
var order: Array[String] = ["cpu1", "cpu2", "cpu3", "you"]


func countdown_left_s() -> float:
	return countdown_s


func last_call_left_s() -> float:
	return last_call_s


func lap() -> int:
	return lap_shown


func bolts() -> int:
	return bolts_shown


func places() -> Array[String]:
	return order
