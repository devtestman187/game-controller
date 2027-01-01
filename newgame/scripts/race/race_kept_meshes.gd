## The race picture's meshes that are the same for every race: the whale's fountain, the cars' bodies, wheels and keys,
## the shapes round a driver and the dirt. Each is made once and kept, so that a race's first picture only looks it up.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const KeptFew := preload("res://scripts/kept_few.gd")

## The most bytes of meshes kept. One color set's eight vehicles in eight colors take most of it, so that people who
## try many looks push the oldest bodies out. A race's own are the last used, and so the last to go.
const MOST_BYTES := 2 * 1024 * 1024

## Times a mesh was made.
static var builds := 0

static var _kept := KeptFew.new(MOST_BYTES)
static var _kit: Kit


## The kit whose material the kept meshes wear: one for all, as a mesh is kept longer than the picture that asked.
static func kit() -> Kit:
	if _kit == null:
		_kit = Kit.new()
	return _kit


static func has(key: Variant) -> bool:
	return _kept.has(key)


## The mesh of this key: `make` is called only when none is kept.
static func mesh(key: Variant, make: Callable) -> ArrayMesh:
	var found: ArrayMesh = _kept.take(key)
	if found == null:
		builds += 1
		found = make.call()
		_kept.put(key, found, KeptFew.mesh_bytes(found))
	return found


## Bytes of the kept meshes.
static func held() -> int:
	return _kept.held()


## Drops the kept meshes, so that a test sees what gets made from then on.
static func forget() -> void:
	_kept.clear()
	builds = 0
