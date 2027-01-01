## Where the big crown of a party's start and end stands over the trophy houses: up in the sky, on its way down or on a
## toy's head. It is the surroundings' node "Crown" with its "Light" (house_sky.gd); under a page's card it hangs
## another way (house_crown_sky.gd).
extends RefCounted

const TownCrown := preload("res://scripts/town/town_crown.gd")
const Layout := preload("res://scripts/house/house_layout.gd")

## The crown is this much larger than on a toy, and its foot this far over the toys' heads.
const SCALE := 3.2
const GAP := 0.3
## Down on a toy's head it is this share of that, and the head's top is this far over the toy's feet.
const LOW_SIZE := 0.5
const HEAD_HIGH := TownCrown.HEAD_TOP
## What the start's camera holds over the houses, so that the crown is under the title plate.
const HELD_OVER := 4.8


## Shows or hides it over the middle house; `tallest` is HouseSizes.height of the tallest house.
static func show(surround: Node3D, shown: bool, tallest: float) -> void:
	lower(surround, 0.0, tallest, Vector3.ZERO)
	(surround.get_node("Crown") as Node3D).visible = shown


## The crown on its way from its sky (share 0) to where its foot rests on a toy's head (`onto`, share 1), smaller as
## it comes down.
static func lower(surround: Node3D, share: float, tallest: float, onto: Vector3) -> void:
	drop(surround.get_node("Crown") as Node3D, share, tallest, onto)


## lower() for this one crown: where there are several, each has its own way.
static func drop(holder: Node3D, share: float, tallest: float, onto: Vector3) -> void:
	var foot := Vector3(0, tallest + Layout.TOY_HIGH + GAP, 0).lerp(onto, share)
	put(holder, foot, lerpf(1.0, LOW_SIZE, share))


## A crown with its foot at `foot`, `size` times as large as it hangs in the sky.
static func put(holder: Node3D, foot: Vector3, size: float) -> void:
	holder.scale = Vector3.ONE * size
	holder.position = foot - Vector3(0, TownCrown.FOOT * SCALE * size, 0)
	# A lobby may have cut its light smaller (house_crown_sky.gd).
	var light := holder.get_node("Light") as Node3D
	light.scale = Vector3.ONE
	light.position = Vector3.ZERO


## Layout.crowned with room for the crown over the houses, for the start of a party; Layout.over when `held`, over a
## page's own button.
static func start_camera(houses: int, tallest: float, view: Vector2, safe: Rect2, held := false) -> Transform3D:
	if held:
		return Layout.over(houses, tallest + HELD_OVER, view, safe)
	return Layout.crowned(houses, tallest + HELD_OVER, view, safe)
