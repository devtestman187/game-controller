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

## How long the camera takes from the foot of the house to its top.
const GLIDE_S := 2.5
## Where the horizon of the camera's look falls, as a share of the height: the plain sky before the house stands.
const HORIZON := 0.27
## Of the pictures that move, every this many is drawn: a phone rests the other.
const DRAW_EVERY := 2

var view := View.new()
## The house's own world and picture, so that it meets no other light and can be left undrawn.
var picture := SubViewport.new()
## The part of this page, in its own coordinates, that the house and its toy must keep to, clear of the card and the
## buttons; empty for all right of the card's share.
var room := Rect2()
## How often a new drawing was asked for.
var draws := 0

var _sky := ColorRect.new()
var _lawn := ColorRect.new()
var _shown_picture := TextureRect.new()
var _lot: ViewLot
## What the house was last asked for, and what stands, as plain values that can be compared.
var _wanted: Array = []
var _standing: Array = []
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


## The house follows the lot. A floor that falls in is not played yet: `_drop` asks for it, and the house just stands.
func show_lot(lot: ViewLot, _drop := false) -> void:
	_lot = lot
	# The paint key holds the color set too: the same lot is another picture in another set.
	_wanted = [lot.look.paint_key(), lot.look.hat, lot.cheers, lot.champion,
		lot.entries.map(func(entry: Entry) -> String: return entry.text())]
	_start()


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
		return
	add_child(picture)
	_shown_picture.texture = picture.get_texture()
	if is_standing():
		_draw_once()
		set_process(true)
	_start()


## The camera goes once from the foot of the house to its top, starting when the house stands.
func glide() -> void:
	_glide_s = 0.0
	if is_standing():
		_aim()
		set_process(true)


## No floor falls in yet.
func dropping() -> bool:
	return false


## Ends what plays at once: the camera stands at the top.
func finish_drop() -> void:
	if _glide_s >= GLIDE_S:
		return
	_glide_s = GLIDE_S
	if is_standing():
		_aim()
		_draw_once()


## One picture's time; the engine calls it while something may move.
func advance(delta_s: float) -> void:
	if picture.get_parent() != self or not is_standing():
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


## Whether the house stands as it was last asked for.
func is_standing() -> bool:
	return not _standing.is_empty() and _standing == _asked()


func _process(delta: float) -> void:
	advance(delta)


func _ready() -> void:
	set_process(false)


func _asked() -> Array:
	return _wanted + [picture.size, room]


func _start() -> void:
	# The steps need the tree and the picture's size.
	if _lot == null or size.x < 1.0 or size.y < 1.0 or not view.is_inside_tree():
		return
	if picture.size != Vector2i(size):
		picture.size = Vector2i(size)
	if is_standing():
		return
	var steps := view.steps(_lot)
	var asked := _asked()
	steps.append(Step.new("stands", func() -> void:
		_standing = asked
		_aim()))
	# What stood stays seen while it is built again: nothing is drawn before the last piece.
	picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.ahead.build(steps)
	# What stood is changed a piece at a time from here: asked for again before the new lot stands, it is built again.
	_standing = []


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
	_draw_once()
	set_process(not view.floors.is_empty())


func _draw_once() -> void:
	picture.render_target_update_mode = SubViewport.UPDATE_ONCE
	draws += 1
	_since = 0


func _notification(what: int) -> void:
	# A picture put away is nobody's child, so it goes with this page only by hand.
	if what == NOTIFICATION_PREDELETE and picture.get_parent() == null:
		picture.free()
	# The party goes on while the app is away, so on return the camera just stands at the top.
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		finish_drop()
