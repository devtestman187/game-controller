## A made-up picture engine, by default one that offers MetalFX Spatial: no PC has it.
extends "res://scripts/gpu.gd"

var _driver: String
var _method: String
var _supported: bool


func _init(driver_name: String = "metal", method_name: String = "mobile", supported: bool = true) -> void:
	_driver = driver_name
	_method = method_name
	_supported = supported


func driver() -> String:
	return _driver


func method() -> String:
	return _method


func has_metalfx_spatial() -> bool:
	return _supported
