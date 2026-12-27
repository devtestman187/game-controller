## The code that only the title's toys and drivers need, the animals' heads for the most part. It is read on a thread
## while the street is built, so that the title stands no later for it: nothing the title preloads may bring it.
extends RefCounted

## The drivers' script, which preloads the toys' head too: one path, so that one thread reads all they share.
const CODE := "res://scripts/title/title_drivers.gd"

## Held for the run once taken.
static var _code: GDScript
## Asked for on a thread and not yet taken.
static var _asked := false


static func ask() -> void:
	if _code == null and not _asked:
		_asked = ResourceLoader.load_threaded_request(CODE) == OK


## Whether take() would not stop the picture.
static func is_in() -> bool:
	return not _asked or ResourceLoader.load_threaded_get_status(CODE) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## The drivers' script; waits for the thread if it must, and reads it here if it was never asked for.
static func take() -> GDScript:
	if _code == null:
		_code = (ResourceLoader.load_threaded_get(CODE) if _asked else load(CODE)) as GDScript
		_asked = false
	return _code
