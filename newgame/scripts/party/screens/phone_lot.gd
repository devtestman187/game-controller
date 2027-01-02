## A phone's own lot: this player's trophy house (phone_house.gd) in a picture of its own, behind the party's pages.
## It is built a piece a picture while shown. It is drawn at most every other picture while the prizes move or the
## camera glides up the house, not at all while nothing moves, and never while put away (while the player steers):
## then it is out of the tree and nothing of it is built or drawn.
extends Control

const Message := preload("res://scripts/join/message.gd")
const Names := preload("res://scripts/party/party_names.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Layout := preload("res://scripts/house/house_layout.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const Backdrop := preload("res://scripts/party/screens/phone_backdrop.gd")
const View := preload("res://scripts/party/screens/phone_house.gd")
const Surround := preload("res://scripts/house/house_sky.gd")
const Fall := preload("res://scripts/party/screens/phone_fall.gd")

## How long the camera takes from the foot of the house to its top.
const GLIDE_S := 2.5
## Where the horizon of the camera's look falls, as a share of the height: the plain sky before the house stands.
const HORIZON := 0.27
## Of the pictures that move, every this many is drawn: a phone rests the other.
const DRAW_EVERY := 2
## Under this name the prizes are held still while the own new floor comes in.
const FALL_HOLD := &"phone_fall"

## The own new floor has landed, or its fall was put away: what waits for it may show.
signal celebrate

var view := View.new()
## The house's own world and picture, so that it meets no other light and can be left undrawn.
var picture := SubViewport.new()
## The part of this page, in its own coordinates, that the house and its toy must keep to, clear of the card and the
## buttons; empty for all right of the card's share.
var room := Rect2():
	set(value):
		room = value
		_compare_due = true
## The screen's safe area, in this page's coordinates: the "+" stays whole inside it. Empty while no page says.
var safe_area := Rect2()
## Where the page's buttons start, in its own coordinates: the "+" stays above them. 0 while no page says.
var buttons_top := 0.0
## The columns those buttons take, left to right edge; a "+" clear of them may stand beside them. No width: all.
var buttons_wide := Vector2.ZERO
## How often a new drawing was asked for.
var draws := 0

var _sky := ColorRect.new()
var _lawn := ColorRect.new()
var _shown_picture := TextureRect.new()
var _plus := Fall.new_sign()
## The new floor's coming, from the reward's message until the page moves on; null else.
var _fall: Fall
## Whether the floor of that fall has been seen to land.
var _landed := false
var _lot: ViewLot
## What the house was last asked for, and what stands, as plain values that can be compared.
var _wanted: Array = []
var _standing: Array = []
## Whether those two are the same, and that one of them, the picture's size or the room was set since they were compared.
var _same := false
var _compare_due := true
## Time into the glide; from GLIDE_S on there is none.
var _glide_s := GLIDE_S
## How long the street has been held still.
var _rest_s := 0.0
## Moving pictures since the last drawing.
var _since := 0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.name = "LotPicture"
	picture.own_world_3d = true
	picture.gui_disable_input = true
	picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	picture.add_child(view)
	# Plain sky and lawn until the house stands: the page is never empty.
	_sky.name = "LotSky"
	_sky.color = Surround.SKY
	_lawn.name = "LotLawn"
	_lawn.color = Backdrop.LAWN
	_shown_picture.name = "LotShown"
	_shown_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shown_picture.visible = false
	for node: Control in [_sky, _lawn, _shown_picture]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(node)
	_sky.anchor_bottom = HORIZON
	_lawn.anchor_top = HORIZON
	add_child(_plus)
	view.ahead.done.connect(_stands)
	resized.connect(_start)


## This phone's lot from what the host told it. `won` is null while nothing is told.
static func lot_of(looks: Message, seat: int, wire_name: String, points: int, won: Message) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = Names.from_wire(wire_name)
	lot.look = Heads.own(looks, seat)
	lot.points = points
	if won != null and won.floors != "":
		for written in won.floors.split(Message.WON_MARK):
			lot.entries.append(Entry.of_text(written))
	return lot


## The house follows the lot. With `drop` its newest floor comes in from now, at the time of its `group`, built or not;
## with `down` too it has come already, so it stands at once with all that follows a landing.
func show_lot(lot: ViewLot, drop := false, group := 0, down := false) -> void:
	_lot = lot
	if drop and not lot.entries.is_empty():
		_fall = Fall.new(lot.entries[-1].stars, lot.entries[-1].double, group)
		if down:
			_fall.finish()
		_landed = false
		if dropping():
			_hold_fall()
		set_process(true)
	# A house emptied for a new party: the old picture must not be seen while the bare one is built.
	if lot.entries.is_empty() and not view.floors.is_empty():
		_shown_picture.visible = false
	# The paint key holds the color set too: the same lot is another picture in another set.
	_wanted = [lot.look.paint_key(), lot.look.hat, lot.cheers, lot.champion,
		lot.entries.map(func(entry: Entry) -> String: return entry.text())]
	_compare_due = true
	_start()
	_look_for_landing()


## Whether a new floor is still on its way: nothing celebrates it yet.
func awaiting_landing() -> bool:
	return _fall != null and not _landed


## The lot last asked for; null before the first.
func shown_lot() -> ViewLot:
	return _lot


## Off while the player steers: out of the tree, nothing built. On again, it comes back as it was.
func set_shown(on: bool) -> void:
	visible = on
	if on == (picture.get_parent() == self):
		return
	if not on:
		remove_child(picture)
		set_process(false)
		HousePaint.release(FALL_HOLD)
		return
	add_child(picture)
	_shown_picture.texture = picture.get_texture()
	if is_standing():
		_draw_once()
		set_process(true)
	if dropping():
		_hold_fall()
		set_process(true)
	_start()


## The camera goes once from the foot of the house to its top, starting when the house stands.
func glide() -> void:
	_glide_s = 0.0
	if is_standing():
		_aim()
		set_process(true)


## Whether the camera has still to get to the top of the house; a house without floors has no way to go.
func gliding() -> bool:
	return _glide_s < GLIDE_S and not (is_standing() and view.floors.is_empty())


## Whether the new floor is still coming in.
func dropping() -> bool:
	return _fall != null and not _fall.over()


## The new floor stands at once, and the "+" goes.
func end_fall() -> void:
	if _fall == null:
		return
	_fall.finish()
	_pose()
	_fall = null
	celebrate.emit()
	_plus.visible = false
	HousePaint.release(FALL_HOLD)
	if is_standing() and picture.get_parent() == self:
		_draw_once()


## Ends what plays at once: the floor stands and the camera is at the top.
func finish_drop() -> void:
	end_fall()
	if _glide_s >= GLIDE_S:
		return
	_glide_s = GLIDE_S
	if is_standing():
		_aim()
		_draw_once()


## One picture's time; the engine calls it while something may move.
func advance(delta_s: float) -> void:
	if picture.get_parent() != self:
		return
	if dropping():
		_fall_on(delta_s)
		return
	if not is_standing():
		return
	var still := HousePaint.is_still()
	_rest_s = _rest_s + delta_s if still else 0.0
	# The prizes ease to rest first.
	if _rest_s >= HousePaint.EASE_S:
		return
	if view.floors.is_empty():
		set_process(false)
		return
	if _glide_s < GLIDE_S and not still:
		_glide_s = minf(_glide_s + delta_s, GLIDE_S)
		_aim()
	_since += 1
	if _since >= DRAW_EVERY:
		_draw_once()


## Whether the house stands as it was last asked for. Asked at every picture, so it compares only after a change.
func is_standing() -> bool:
	if _compare_due:
		_compare_due = false
		_same = not _standing.is_empty() and _standing == _asked()
	return _same


func _process(delta: float) -> void:
	advance(delta)


func _ready() -> void:
	set_process(false)


# One picture of the fall: its time runs while the house is still being built too.
func _fall_on(delta_s: float) -> void:
	_fall.advance(delta_s)
	if _fall.over():
		HousePaint.release(FALL_HOLD)
	if not is_standing():
		return
	_pose()
	_look_for_landing()
	_since += 1
	if _since >= DRAW_EVERY or _fall.over():
		_draw_once()


# Once: the floor is down in a house that stands.
func _look_for_landing() -> void:
	if _fall != null and not _landed and _fall.landed() and is_standing():
		_landed = true
		celebrate.emit()


func _hold_fall() -> void:
	if picture.get_parent() == self:
		HousePaint.hold(FALL_HOLD)


# Puts the house, as far as it is built, where the fall has it.
func _pose() -> void:
	if view.toy == null or view.floors.is_empty():
		return
	_fall.pose(view.house, view.toy, view.floors, view.camera.position)
	# A picture put away has no screen to place the "+" on.
	if picture.is_inside_tree():
		var wide := room.end.x if room.has_area() else size.x
		var area := Rect2(0, 0, wide, size.y)
		if safe_area.has_area():
			area = area.intersection(safe_area)
		_fall.buttons = Rect2(buttons_wide.x, buttons_top, buttons_wide.y - buttons_wide.x, size.y - buttons_top)
		_fall.place_sign(_plus, view.camera, view.floors, area)

func _fall_calm() -> void:
	if _fall != null:
		_fall.calm_body = view.calm_body(_lot.look)


func _asked() -> Array:
	return _wanted + [picture.size, room]


func _start() -> void:
	# The steps need the tree and the picture's size.
	if _lot == null or size.x < 1.0 or size.y < 1.0 or not view.is_inside_tree():
		return
	if picture.size != Vector2i(size):
		picture.size = Vector2i(size)
		_compare_due = true
	if is_standing():
		return
	var steps := view.steps(_lot)
	if _fall != null and _lot.cheers:
		steps.append(Step.new("calm toy", func() -> void: _fall_calm()))
	var asked := _asked()
	steps.append(Step.new("stands", func() -> void:
		_standing = asked
		_compare_due = true
		if _fall != null:
			_fall.measure_anew()
		_aim()))
	# What stood stays seen while it is built again: nothing is drawn before the last piece.
	picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.ahead.build(steps)
	# What stood is changed a piece at a time from here: asked for again before the new lot stands, it is built again.
	_standing = []
	_compare_due = true


func _aim() -> void:
	var part := room
	if not part.has_area():
		var left := size.x * Layout.CARD_SHARE
		part = Rect2(left, 0, size.x - left, size.y)
	# The layout keeps its left share for the card: the safe area given to it is made so that the rest is the room.
	var wide := part.size.x / (1.0 - Layout.CARD_SHARE)
	var safe := Rect2(part.end.x - wide, part.position.y, wide, part.size.y)
	view.aim(Vector2(picture.size), safe, smoothstep(0.0, 1.0, _glide_s / GLIDE_S))


func _stands() -> void:
	_shown_picture.visible = true
	if _fall != null:
		_pose()
		_look_for_landing()
	_draw_once()
	set_process(not view.floors.is_empty())


func _draw_once() -> void:
	picture.render_target_update_mode = SubViewport.UPDATE_ONCE
	draws += 1
	_since = 0


func _exit_tree() -> void:
	HousePaint.release(FALL_HOLD)


func _notification(what: int) -> void:
	# A picture put away is nobody's child, so it goes with this page only by hand.
	if what == NOTIFICATION_PREDELETE and picture.get_parent() == null:
		picture.free()
	# The party goes on while the app is away, so on return the camera just stands at the top.
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		finish_drop()
