## A dictionary with a limit: each entry says what it costs, and once the costs are over the limit those used longest
## ago are dropped. Dropping only frees the place here: whoever still shows a picture or mesh holds it.
extends RefCounted

## In the order of last use, the longest unused first.
var _values: Dictionary[Variant, Variant] = {}
var _costs: Dictionary[Variant, int] = {}
var _most: int
var _held := 0


func _init(most: int) -> void:
	_most = most


## What a mesh of ours takes: a corner has a position, a normal and a color, 24 bytes in the renderer's buffers.
static func mesh_bytes(mesh: ArrayMesh) -> int:
	var corners := 0
	for i in mesh.get_surface_count():
		corners += mesh.surface_get_array_len(i)
	return corners * 24


## Whether it is kept. Asking counts as use: who asks is about to need it.
func has(key: Variant) -> bool:
	if not _values.has(key):
		return false
	var value: Variant = _values[key]
	_values.erase(key)
	_values[key] = value
	return true


## The value, now the newest; null when it is not kept.
func take(key: Variant) -> Variant:
	return _values[key] if has(key) else null


## The newest entry stays even when it alone is over the limit: its caller is about to use it.
func put(key: Variant, value: Variant, cost: int) -> void:
	drop(key)
	_values[key] = value
	_costs[key] = cost
	_held += cost
	while _held > _most and _values.size() > 1:
		drop(_oldest())


func drop(key: Variant) -> void:
	var cost: int = _costs.get(key, 0)
	_held -= cost
	_values.erase(key)
	_costs.erase(key)


func clear() -> void:
	_values.clear()
	_costs.clear()
	_held = 0


func size() -> int:
	return _values.size()


func held() -> int:
	return _held


func _oldest() -> Variant:
	for key: Variant in _values:
		return key
	return null
