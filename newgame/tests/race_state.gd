## A race's whole state as bytes, so that two races can be compared bit for bit: places, times, clocks, every car and
## every computer and stand-in driver.
extends RefCounted

const RaceSession := preload("res://scripts/race/race_session.gd")

## Deep enough for a car's edges and a driver's parts; what lies further down is track data, which no race changes.
const DEPTH := 4


static func of(session: RaceSession) -> PackedByteArray:
	var times := {}
	for id: String in session.sim.cars.keys():
		times[id] = _plain(session.times_of(id), DEPTH)
	return var_to_bytes({
		"clock": session.sim.time_s,
		"countdown": session.countdown_left_s(),
		"last call": session.last_call_left_s(),
		"over": session.race_over(),
		"places": session.places(),
		"times": times,
		"cars": _plain(session.sim.cars, DEPTH),
		"drivers": _plain(session.drivers, DEPTH),
		"stand-ins": _plain(session._stand_ins, DEPTH),
	})


static func _plain(value: Variant, depth: int) -> Variant:
	if value is RandomNumberGenerator:
		var random: RandomNumberGenerator = value
		return random.state
	if value is Dictionary:
		var out := {}
		var dictionary: Dictionary = value
		for key: Variant in dictionary.keys():
			out[key] = _plain(dictionary[key], depth)
		return out
	if value is Array:
		var list: Array = value
		return list.map(func(item: Variant) -> Variant: return _plain(item, depth))
	if value is Object:
		var object: Object = value
		return _fields(object, depth - 1)
	return null if value is Callable else value


static func _fields(object: Object, depth: int) -> Dictionary:
	var out := {}
	if depth < 0 or object == null:
		return out
	for property: Dictionary in object.get_property_list():
		if int(property.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			var name: String = property.name
			out[name] = _plain(object.get(name), depth)
	return out
