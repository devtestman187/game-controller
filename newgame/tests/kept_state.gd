## What the game keeps for the run so as not to build it twice, as it is now. A time measurement puts it back before
## each go, so that every go does the same work as the first one (most of these stores have no public way to fill them).
extends RefCounted

const HousePrizes := preload("res://scripts/house/house_prizes.gd")
const HousePrize := preload("res://scripts/house/house_prize.gd")
const HouseFree := preload("res://scripts/house/house_free.gd")
const HouseSight := preload("res://scripts/house/house_sight.gd")
const HouseCups := preload("res://scripts/house/house_cups.gd")
const HouseStatue := preload("res://scripts/house/house_statue.gd")
const TownCrown := preload("res://scripts/town/town_crown.gd")
const TownToy := preload("res://scripts/town/town_toy.gd")
const ToyMeshes := preload("res://scripts/toys/toy_meshes.gd")
const Faces := preload("res://scripts/toys/faces.gd")
const Head := preload("res://scripts/toys/head_picture.gd")
const DollHead := preload("res://scripts/toys/doll_head.gd")
const HeadMesh := preload("res://scripts/toys/head_mesh.gd")
const Heads := preload("res://scripts/toys/heads.gd")
const WorkerMeshes := preload("res://scripts/shape/worker_meshes.gd")
const TrayFit := preload("res://scripts/shape/shape_tray_fit.gd")
const KeptFew := preload("res://scripts/kept_few.gd")
const SharingGate := preload("res://scripts/party/screens/sharing_gate.gd")
const HeardNames := preload("res://scripts/stats/heard_names.gd")
const StatsGate := preload("res://scripts/stats/stats_gate.gd")
const TitleSeen := preload("res://scripts/stats/title_seen.gd")

var _stores: Array[Dictionary] = []
var _held: Array[Dictionary] = []
## Kept prizes are changed by being measured: those that were not yet.
var _unmeasured: Array[HousePrize] = []
## The crown's mesh, kept by itself; null when none has been built.
var _crown: ArrayMesh = TownCrown._built
## "Later" to "Data sharing", which lasts for the run.
var _later: bool = SharingGate.later_said
## The app's stats gate; none unless the app or a test made one.
var _stats_gate: Node = StatsGate.current
var _title_seen: Control = TitleSeen.page if is_instance_valid(TitleSeen.page) else null
var _setup_seen: Control = TitleSeen.setup if is_instance_valid(TitleSeen.setup) else null


func _init() -> void:
	_stores = [HouseStatue._data, Faces._built, Head._jobs, DollHead._wings, TrayFit._scales, TownToy._trunks,
		HeadMesh._tops, Heads._kept, HouseFree._foundations, HouseSight._kept, HeardNames._names]
	for store in _limited():
		_stores.append_array([store._values, store._costs] as Array[Dictionary])
	for store in _stores:
		_held.append(store.duplicate())
	for prize: HousePrize in HousePrizes._raw._values.values():
		if not prize.turn.is_measured():
			_unmeasured.append(prize)


func restore() -> void:
	TownCrown._built = _crown
	SharingGate.later_said = _later
	StatsGate.current = _stats_gate
	# A page kept here may have been freed since.
	TitleSeen.page = _title_seen if is_instance_valid(_title_seen) else null
	TitleSeen.setup = _setup_seen if is_instance_valid(_setup_seen) else null
	for i in _stores.size():
		_stores[i].clear()
		_stores[i].merge(_held[i])
	for prize in _unmeasured:
		# As HouseTurn.of() and stood() leave it: measured from the first corner again.
		prize.turn._done = 0
		prize.turn._piece = 0
		prize.turn._backs.clear()
		prize.turn._swings.clear()
	for store in _limited():
		store._held = 0
		for cost: int in store._costs.values():
			store._held += cost


## Nothing kept, as when the game has just started.
func empty() -> void:
	TownCrown._built = null
	SharingGate.later_said = false
	for store in _stores:
		store.clear()
	for store in _limited():
		store.clear()


func _limited() -> Array[KeptFew]:
	return [HousePrizes._raw, HousePrizes._places, HousePrizes._lefts, HouseCups._built, TownToy._built,
		ToyMeshes._built, ToyMeshes._pieces, DollHead._heads, Head._painted, WorkerMeshes._built, HouseStatue._ahead]
