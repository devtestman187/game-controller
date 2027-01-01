## from_app.json, which the iPhone's app writes beside the game: the store to send to, the device, the app's version,
## the battery and the old app's id. Any part may be missing; a missing or damaged file gives nothing. It is read anew
## on each call, as the app writes it again each minute. The project and key are never logged.
extends RefCounted

const SavedJson := preload("res://scripts/party/saved_json.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const SharingPage := preload("res://scripts/party/screens/sharing_page.gd")

const VERSION := 1

## Where the app writes it; tests replace it.
static var default_path := "user://from_app.json"


## At the game's start: whether this build can send crash reports, told to "Data sharing" too, and the app's id taken
## over, so that a phone has one.
static func start() -> bool:
	var held := _held()
	var flag: Variant = held.get("can_crash")
	var can: bool = typeof(flag) == TYPE_BOOL and flag
	SharingPage.can_crash = func() -> bool: return can
	var id: Variant = held.get("id")
	if typeof(id) == TYPE_STRING:
		var text: String = id
		# A bad id changes nothing, and one that cannot be saved is made anew later.
		SharingFile.new().adopt_install(text)
	return can


## {project, key} of the store, or {} without both.
static func target() -> Dictionary:
	var out := _texts(_held(), ["project", "key"])
	if out.size() < 2:
		return {}
	return out


## kind, model, os and screen, as far as they are known.
static func device() -> Dictionary:
	return _texts(_part("device"), ["kind", "model", "os", "screen"])


## The app's version and build, as far as they are known.
static func app() -> Dictionary:
	return _texts(_part("app"), ["version", "build"])


## level (0 to 100), charging, low_power and heat, as far as they are known.
static func battery() -> Dictionary:
	var held := _part("battery")
	var out := _texts(held, ["heat"])
	var level: Variant = held.get("level")
	if typeof(level) == TYPE_FLOAT:
		var number: float = level
		out["level"] = roundi(number)
	for key: String in ["charging", "low_power"]:
		var on: Variant = held.get(key)
		if typeof(on) == TYPE_BOOL:
			out[key] = on
	return out


static func _held() -> Dictionary:
	return SavedJson.read(default_path, VERSION)


static func _part(key: String) -> Dictionary:
	var part: Variant = _held().get(key)
	if not part is Dictionary:
		return {}
	return part


## The values under `keys` that are texts with something in them.
static func _texts(held: Dictionary, keys: Array[String]) -> Dictionary:
	var out := {}
	for key in keys:
		var value: Variant = held.get(key)
		if typeof(value) == TYPE_STRING and value != "":
			out[key] = value
	return out
