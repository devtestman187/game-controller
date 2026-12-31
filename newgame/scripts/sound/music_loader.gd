## Loads one piece on a thread, so that no picture waits for it. Tests put a fake in its place.
extends RefCounted

enum State {LOADING, READY, FAILED}


func start(path: String) -> void:
	if ResourceLoader.exists(path):
		ResourceLoader.load_threaded_request(path)


func state(path: String) -> State:
	match ResourceLoader.load_threaded_get_status(path):
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return State.LOADING
		ResourceLoader.THREAD_LOAD_LOADED:
			return State.READY
	return State.FAILED


## The piece once READY; this also lets the loader forget the request.
func take(path: String) -> AudioStream:
	return ResourceLoader.load_threaded_get(path) as AudioStream
