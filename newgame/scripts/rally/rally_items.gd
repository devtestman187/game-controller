## The item world of a race: where each item sits and the rabbit. Items are taken per car (rally_car_items.gd).
extends RefCounted

const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const RallyRabbit := preload("res://scripts/rally/rally_rabbit.gd")
const RallyVec := preload("res://scripts/rally/rally_vec.gd")
const ItemSpec := preload("res://scripts/rally/rally_item_spec.gd")

var track: RallyTrack
var rabbit: RallyRabbit
## The Car size setting (1 to 0.5): every item's hit reach and the rabbit's half-length scale by it.
var car_size: float
## World position of each item, in track item order.
var positions: Array[RallyVec] = []
## The hazards setting: false takes the puddles, cones and shields off the track.
var hazards: bool


func _init(on_track: RallyTrack, crossing: RallyRabbit, size := 1.0, with_hazards := true) -> void:
	track = on_track
	rabbit = crossing
	car_size = size
	hazards = with_hazards
	for spec in track.items:
		positions.append(track.point_beside(spec.progress, spec.lateral))


## True when the item at this index is on the track in this race.
func is_present(index: int) -> bool:
	return hazards or track.items[index].kind in [ItemSpec.Kind.PAD, ItemSpec.Kind.BOLT]
