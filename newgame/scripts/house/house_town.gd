## The big screen's town of trophy houses, from plain data (town_view_lot.gd): for each taken lot a house with its
## newest floor apart, the toy on its roof and the writing on its foundation; a free place shows a pale foundation in the lobby and nothing after it. It is built as
## a list of small steps, and a house that stands keeps what it has: one more entry builds one more floor.
extends Node3D

## A lot was built or changed by a step.
signal lot_stood(index: int, holder: Node3D)

const House := preload("res://scripts/house/house.gd")
const HouseFree := preload("res://scripts/house/house_free.gd")
const HousePale := preload("res://scripts/house/house_pale.gd")
const HouseFloor := preload("res://scripts/house/house_floor.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const Signs := preload("res://scripts/house/house_signs.gd")
const CrownSky := preload("res://scripts/house/house_crown_sky.gd")
const Writing := preload("res://scripts/house/house_writing.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Ahead := preload("res://scripts/town/town_ahead.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const GoalLine := preload("res://scripts/house/house_goal_line.gd")
const Daylight := preload("res://scripts/house/house_light.gd")

## More than this share of the screen's height kept over the layout's button means a button of the page's own.
const OWN_BUTTON_SHARE := 0.06
## A holder's meta: what stands in it, set by its last step.
const STANDS := "stands"

var camera := Camera3D.new()
var signs := Signs.new()
## Holds the writings: the moment after a game hides them by this alpha while a page's fade writes theirs.
var veil := Control.new()
var ahead := Ahead.new()
## Set by a page that leaves the crown no room over the houses, to the foot of what hangs there (px): it hangs under
## that instead (house_crown_sky.gd). 0: it hangs over the houses and the camera steps back for it.
var crown_under := 0.0
## Set by the end page of a party for one: the camera holds at least this house height, where its crown hangs.
var height_held := 0.0
## Goes up each time the camera is aimed anew, as every building of the town does where it matters.
var aims := 0

var _hung := Vector2.ZERO
var _kit := Kit.new()
var _toys := Toy.new(_kit)
var _built := Node3D.new()
## Whether whoever asked last wants the big crown in the sky.
var crown_asked := false
## What the last steps() was asked, for the camera and the writings.
var _lots: Array[ViewLot] = []
var _above_px := 0.0
var _below_px := 0.0
## What the standing writings say.
var _signed: Array = []
## What show_pale, lift_toys and lower_crown were last told: what is built later takes it too.
var _pale_grown := 0.0
var _pale_alpha := 1.0
var _lift := 0.0
var _crown_share := 0.0
var _crown_lot := 0


func _init() -> void:
	_built.name = "Built"
	add_child(_built)
	camera.name = "Camera"
	camera.fov = Layout.FOV_DEG
	add_child(camera)
	Daylight.add(self)
	var over := CanvasLayer.new()
	over.name = "Over"
	add_child(over)
	veil.name = "Veil"
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(veil)
	signs.name = "Signs"
	signs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.add_child(signs)
	ahead.name = "Ahead"
	add_child(ahead)


func _ready() -> void:
	camera.make_current()


## Builds it all at once. `lots` in street order; `above_px` and `below_px` are kept free for what the page puts there.
func show_town(lots: Array[ViewLot], above_px: float, below_px: float) -> void:
	ahead.run_now(steps(lots, above_px, below_px))


## Builds or changes the town one piece a picture; `ahead.done` says when it stands.
func prepare(lots: Array[ViewLot], above_px: float, below_px: float) -> void:
	ahead.build(steps(lots, above_px, below_px))


## The steps from what stands to these lots, to be run in order while in the tree; none when it all stands.
func steps(lots: Array[ViewLot], above_px: float, below_px: float) -> Array[Step]:
	_lots = lots.slice(0, Layout.HOUSES_MOST)
	_above_px = above_px
	_below_px = below_px
	var out: Array[Step] = []
	if not _built.has_node("Surroundings"):
		out.append_array(Surround.steps(_built, _kit))
	var line_wrong := not is_equal_approx(GoalLine.height_in(_built), _crown_at())
	if camera.transform != _eye() or _crown_wrong() or Vector2(crown_under, tallest()) != _hung or line_wrong:
		out.append(Step.new("aim", _aim, true))
	for i in Layout.HOUSES_MOST:
		var holder := _holder(i)
		var pale := i < _lots.size() and _lots[i].free and _lots[i].unplayed
		if pale and not HouseFree.stands(_built, i, _houses(), spot_of(i)):
			out.append(Step.new("free", HouseFree.put.bind(_built, i, _houses(), spot_of(i)), true))
		elif not pale and _built.has_node(HouseFree.node_name(i)) and (i >= _lots.size() or _lots[i].free):
			out.append(Step.new("unfree", HouseFree.drop.bind(_built, i), true))
		if i >= _lots.size() or _lots[i].free:
			if holder != null:
				out.append(Step.new("gone", _free.bind(holder), true))
		elif holder == null or holder.get_meta(STANDS, []) != _key(_lots[i], i):
			out.append_array(_lot_steps(i, _lots[i]))
	var said := _said()
	if said != _signed or not out.is_empty():
		# Not known until the list has run: one thrown out before its end must write them again.
		_signed = []
		out.append(Step.new("writing", _write.bind(said), true))
	return out


## The big crown in the sky over the street, for the start of a party; the camera steps back to hold it.
func show_crown(on: bool) -> void:
	crown_asked = on
	if _built.has_node("Surroundings"):
		_aim()
		_write(_said())


func house_of(index: int) -> House:
	var holder := _holder(index)
	return null if holder == null else holder.get_node_or_null("House") as House


func toy_of(index: int) -> Node3D:
	var holder := _holder(index)
	return null if holder == null else holder.get_node_or_null("Toy") as Node3D


func writing_of(index: int) -> Writing:
	return signs.writing_of(index)


func pale_of(index: int) -> HousePale:
	var holder := _holder(index)
	return null if holder == null else holder.get_node_or_null("Pale") as HousePale


## Every lot's pale floors: `grown` of them stand, the last one part grown, seen by `alpha`.
func show_pale(grown: float, alpha: float) -> void:
	_pale_grown = grown
	_pale_alpha = alpha
	for i in Layout.HOUSES_MOST:
		var pale := pale_of(i)
		if pale != null:
			pale.show_pale(grown, alpha)
			_flag_by_pale(i)


# The flag would poke into the first pale floor, so it is away while they stand.
func _flag_by_pale(index: int) -> void:
	var house := house_of(index)
	var pale := pale_of(index)
	if house != null:
		house.show_flag(pale == null or not pale.visible)


## A shine over every lot's pale floors, its middle `at` over their foot; house_last.NO_SHINE for none.
func shine_pale(at: float) -> void:
	for i in Layout.HOUSES_MOST:
		var pale := pale_of(i)
		if pale != null:
			pale.shine(at)


## Every toy stands this far over its roof.
func lift_toys(height: float) -> void:
	_lift = height
	for i in Layout.HOUSES_MOST:
		var toy := toy_of(i)
		if toy != null:
			toy.position = house_of(i).toy_spot() + Vector3(0, _lift, 0)
	_place_crown()


## The big crown's way from its sky (0) onto the head of the toy on lot `lot` (1), half as large there.
func lower_crown(share: float, lot: int) -> void:
	_crown_share = clampf(share, 0.0, 1.0)
	_crown_lot = lot
	_place_crown()


## HouseSizes.height of the tallest house asked for with its pale floors; a bare foundation and roof when there is none.
func tallest() -> float:
	var out := maxf(Sizes.height([] as Array[HouseFloor]), height_held)
	for lot in _lots:
		if not lot.free:
			out = maxf(out, Sizes.height(Entry.floors(lot.entries)) + lot.pale * HousePale.HIGH)
	return out


## Where the camera stands for the whole row as the town is now; the moment after a game starts and ends there.
func row_eye() -> Transform3D:
	return _eye()


## The places the row is laid out for: every lot while a free one is shown (the lobby), else only the taken ones.
func _houses() -> int:
	return clampi(_lots.size() if _shows_free() else _taken_before(_lots.size()), 1, Layout.HOUSES_MOST)


func _shows_free() -> bool:
	return _lots.any(func(lot: ViewLot) -> bool: return lot.free and lot.unplayed)


func _taken_before(index: int) -> int:
	return _lots.slice(0, index).filter(func(lot: ViewLot) -> bool: return not lot.free).size()


## Where the lot's house stands; a free lot's is not read once the party has played.
func spot_of(index: int) -> Vector3:
	var at := index if _shows_free() else mini(_taken_before(index), _houses() - 1)
	return Layout.places(_houses())[at]


# The layout keeps its own title plate and button free; a page that asks for more gets that much more.
func _eye() -> Transform3D:
	var view := get_viewport().get_visible_rect().size
	var top := maxf(0.0, _above_px - Layout.PLATE_PX.y * view.y / Layout.SCREEN_HIGH_PX)
	var bottom := _bottom_px()
	var safe := Rect2(signs.sides.x, top, view.x - signs.sides.x - signs.sides.y, view.y - top - bottom)
	var held := _held()
	if crown_asked and crown_under == 0.0:
		return Surround.start_camera(_houses(), _sky_height(), view, safe, held)
	var fit := func(more: float) -> Transform3D:
		return (Layout.over if held else Layout.row).call(_houses(), tallest(), view, safe.grow_side(SIDE_TOP, -more))
	return CrownSky.roomy(fit, crown_under if crown_asked else 0.0, Layout.places(_houses()), tallest(), view)


# What the page keeps free at the bottom beyond the layout's own button.
func _bottom_px() -> float:
	var s := get_viewport().get_visible_rect().size.y / Layout.SCREEN_HIGH_PX
	return maxf(0.0, _below_px - (Layout.BUTTON_PX.y + Layout.BUTTON_EDGE_PX.y) * s)


# A page that keeps much more than the layout's button (a phone's inset is less) has a taller button of its own
# there, which no house may stand beside and no writing under.
func _held() -> bool:
	return _bottom_px() > get_viewport().get_visible_rect().size.y * OWN_BUTTON_SHARE


func _crown_wrong() -> bool:
	var surround := _built.get_node_or_null("Surroundings")
	if surround == null:
		return crown_asked
	return (surround.get_node("Crown") as Node3D).visible != crown_asked


func _aim() -> void:
	aims += 1
	camera.transform = _eye()
	var surround := _built.get_node("Surroundings") as Node3D
	Surround.show_crown(surround, crown_asked, _sky_height())
	GoalLine.put(_built, _crown_at())
	_hung = Vector2(crown_under, tallest())
	if crown_asked and crown_under > 0.0:
		CrownSky.hang(surround.get_node("Crown") as Node3D, camera, crown_under, Layout.places(_houses()), tallest())
	else:
		_place_crown()


# Where the crown is now: in the sky, or on its way onto its lot's toy; without a house there it stays in the sky.
func _place_crown() -> void:
	var surround := _built.get_node_or_null("Surroundings") as Node3D
	# A lobby hangs it under its card, where _aim() put it.
	if surround == null or crown_under > 0.0:
		return
	# A lot past the row's end may still hold the house of a longer row, until its own step takes it away.
	var house := house_of(_crown_lot) if _crown_lot < _lots.size() and not _lots[_crown_lot].free else null
	var onto := Vector3.ZERO
	if house != null:
		onto = spot_of(_crown_lot) + house.toy_spot() + Vector3(0, _lift + Surround.HEAD_HIGH, 0)
	Surround.lower_crown(surround, 0.0 if house == null else _crown_share, _sky_height(), onto)


# The height to build up to, where a page asks for one; else 0.
func _crown_at() -> float:
	var out := 0.0
	for lot in _lots:
		out = maxf(out, lot.crown_at)
	return out


# The height the sky's crown hangs over: the tallest house, or so high that the crown's foot is on the goal line.
func _sky_height() -> float:
	return maxf(tallest(), _crown_at() - Layout.TOY_HIGH - Surround.CROWN_GAP)


func _holder(index: int) -> Node3D:
	return _built.get_node_or_null("Lot%d" % index) as Node3D


func _free(holder: Node3D) -> void:
	_built.remove_child(holder)
	holder.free()
	_place_crown()


func _key(lot: ViewLot, index: int) -> Array:
	var won := lot.entries.map(func(entry: Entry) -> String: return entry.text())
	return [lot.look.paint_key(), lot.look.hat, lot.here, lot.cheers, won, lot.pale, lot.pale_golden, _houses(),
		spot_of(index), lot.champion]


func _lot_steps(index: int, lot: ViewLot) -> Array[Step]:
	var holder := _holder(index)
	if holder == null:
		holder = Node3D.new()
		holder.name = "Lot%d" % index
		holder.visible = false
		var made := House.new()
		made.name = "House"
		holder.add_child(made)
		_built.add_child(holder)
	(holder.get_node("House") as House).flag_apart = lot.pale > 0
	# The toy's parts come first: nothing may lie between the house growing and the toy moving up onto it.
	var out := _toys.town_steps(lot.look, lot.cheers, not lot.here)
	(holder.get_node("House") as House).gold_flag = lot.champion
	var grown := (holder.get_node("House") as House).steps(Entry.floors(lot.entries), lot.look, _houses(), true)
	var commit: Step = grown.pop_back()
	out.append_array(grown)
	var pale_commit := HousePale.stand_in(holder, lot, _houses(), out)
	if signs.writing_of(index) == null:
		out.append(Step.new("sign", signs.make.bind(index, lot)))
	var key := _key(lot, index)
	out.append(Step.new("lot", func() -> void:
		if commit != null:
			commit.run.call()
		if pale_commit != null:
			pale_commit.run.call()
		_finish(holder, index, lot, key), true))
	return out


# The last step of a lot: the toy takes its place on the house as it now is, and all of it is shown.
func _finish(holder: Node3D, index: int, lot: ViewLot, key: Array) -> void:
	var toy := _toys.stand_on(holder, lot)
	holder.position = spot_of(index)
	var roof := (holder.get_node("House") as House).toy_spot()
	toy.position = roof + Vector3(0, _lift, 0)
	var pale := holder.get_node_or_null("Pale") as HousePale
	if pale != null and lot.pale <= 0:
		holder.remove_child(pale)
		pale.free()
	elif pale != null:
		pale.position = Vector3(0, roof.y, 0)
		pale.show_pale(_pale_grown, _pale_alpha)
	_flag_by_pale(index)
	holder.visible = true
	HouseFree.drop(_built, index)
	holder.set_meta(STANDS, key)
	_place_crown()
	lot_stood.emit(index, holder)


func _said() -> Array:
	var out: Array = [get_viewport().get_visible_rect().size, _above_px, _below_px, signs.sides, crown_asked,
		PlayerColors.active(), _lots.size()]
	for lot in _lots:
		out.append([] if lot.free else [lot.name, lot.points, lot.ready, lot.here, lot.entries.size(), lot.unplayed])
	return out


func _write(said: Array) -> void:
	var front := Vector3(0, 0, Sizes.DEEP * 0.5)
	var feet: Array[Vector2] = []
	var tops: Array[Vector2] = []
	for i in _lots.size():
		feet.append(camera.unproject_position(spot_of(i) + front))
		tops.append(camera.unproject_position(spot_of(i) + front + Vector3(0, Sizes.BASE_HIGH, 0)))
	var half := Vector3((Sizes.width(_houses()) + Sizes.BASE_MORE) * 0.5, 0, 0)
	var wide := camera.unproject_position(front + half).x - camera.unproject_position(front - half).x
	var low := 0.0 if _writes_down_to_the_edge() else get_viewport().get_visible_rect().size.y - _bottom_px()
	signs.place(_lots, feet, tops, wide, low)
	_signed = said


func _writes_down_to_the_edge() -> bool:
	return _held() or crown_asked and _lots.any(func(lot: ViewLot) -> bool: return lot.unplayed)
