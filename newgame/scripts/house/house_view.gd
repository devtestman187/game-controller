## A row of houses as the screen sees it: where the camera stands for it, and where the writings under the houses go.
## Plain values of the town at the moment of asking; house_town.gd makes one each time it needs an answer.
extends RefCounted

const Layout := preload("res://scripts/house/house_layout.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const HouseCrown := preload("res://scripts/house/house_crown.gd")
const Signs := preload("res://scripts/house/house_signs.gd")
const CrownSky := preload("res://scripts/house/house_crown_sky.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## More than this share of the screen's height kept over the layout's button means a button of the page's own.
const OWN_BUTTON_SHARE := 0.06

## The places the row is laid out for, its tallest house and the height the sky's crown hangs over.
var houses := 1
var tallest := 0.0
var sky_height := 0.0
var screen := Vector2.ZERO
## What the page keeps free above and below, and at the left (x) and right (y).
var above_px := 0.0
var below_px := 0.0
var sides := Vector2.ZERO
var crown_asked := false
var crown_under := 0.0


# The layout keeps its own title plate and button free; a page that asks for more gets that much more.
func eye() -> Transform3D:
	var top := maxf(0.0, above_px - Layout.PLATE_PX.y * screen.y / Layout.SCREEN_HIGH_PX)
	var safe := Rect2(sides.x, top, screen.x - sides.x - sides.y, screen.y - top - bottom_px())
	var held := _held()
	if crown_asked and crown_under == 0.0:
		return HouseCrown.start_camera(houses, sky_height, screen, safe, held)
	var fit := func(more: float) -> Transform3D:
		return (Layout.over if held else Layout.row).call(houses, tallest, screen, safe.grow_side(SIDE_TOP, -more))
	return CrownSky.roomy(fit, crown_under if crown_asked else 0.0, Layout.places(houses), tallest, screen)


## What the page keeps free at the bottom beyond the layout's own button.
func bottom_px() -> float:
	var s := screen.y / Layout.SCREEN_HIGH_PX
	return maxf(0.0, below_px - (Layout.BUTTON_PX.y + Layout.BUTTON_EDGE_PX.y) * s)


## Puts each lot's writing under its house, at `spots`, as `camera` sees it.
func write(signs: Signs, camera: Camera3D, lots: Array[ViewLot], spots: Array[Vector3]) -> void:
	var front := Vector3(0, 0, Sizes.DEEP * 0.5)
	var feet: Array[Vector2] = []
	var tops: Array[Vector2] = []
	for spot in spots:
		feet.append(camera.unproject_position(spot + front))
		tops.append(camera.unproject_position(spot + front + Vector3(0, Sizes.BASE_HIGH, 0)))
	var half := Vector3((Sizes.width(houses) + Sizes.BASE_MORE) * 0.5, 0, 0)
	var wide := camera.unproject_position(front + half).x - camera.unproject_position(front - half).x
	var to_the_edge := _held() or crown_asked and lots.any(func(lot: ViewLot) -> bool: return lot.unplayed)
	signs.place(lots, feet, tops, wide, 0.0 if to_the_edge else screen.y - bottom_px())


## What `box`, placed by `place`, covers on the camera's screen.
static func seen(camera: Camera3D, box: AABB, place := Transform3D.IDENTITY) -> Rect2:
	var out := Rect2(camera.unproject_position(place * box.get_endpoint(0)), Vector2.ZERO)
	for i in range(1, 8):
		out = out.expand(camera.unproject_position(place * box.get_endpoint(i)))
	return out


# A page that keeps much more than the layout's button (a phone's inset is less) has a taller button of its own
# there, which no house may stand beside and no writing under.
func _held() -> bool:
	return bottom_px() > screen.y * OWN_BUTTON_SHARE
