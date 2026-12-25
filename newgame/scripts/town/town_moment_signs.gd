## The flat signs stay with their lots while the camera moves: each is shifted by how far its spot in the town has
## moved on the screen since the camera stood still.
extends RefCounted

const Layout := preload("res://scripts/town/town_layout.gd")
const Signs := preload("res://scripts/town/town_signs.gd")


class Held:
	var sign: Control
	var spot: Vector3
	var at: Vector2
	var seen: Vector2


var _held: Array[Held] = []


## With the camera standing where the signs were placed.
func _init(signs: Signs, layout: Layout, eye: Camera3D) -> void:
	for i in layout.count:
		var lot := layout.lots[i]
		var spots: Dictionary[String, Vector3] = {"Card": lot.card, "More": lot.card,
			"Away": lot.toy + Vector3.UP * Signs.CHEST_UNITS * lot.toy_scale,
			"Crown": lot.toy + Vector3.UP * Signs.TOY_HIGH_UNITS * lot.toy_scale}
		for kind in spots:
			var sign := signs.get_node_or_null("%s%d" % [kind, i]) as Control
			if sign == null:
				continue
			var held := Held.new()
			held.sign = sign
			held.spot = spots[kind]
			held.at = sign.position
			held.seen = eye.unproject_position(held.spot)
			_held.append(held)


func follow(eye: Camera3D) -> void:
	for held in _held:
		held.sign.position = held.at + (eye.unproject_position(held.spot) - held.seen).round()
