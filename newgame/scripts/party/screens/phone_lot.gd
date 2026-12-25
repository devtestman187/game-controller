## A phone's own lot: the town with this player's one lot, in a picture of its own. It is built a piece a picture while
## shown, and drawn only while something changes: a still lot costs no drawing. Put away (while the player steers), it
## leaves the tree, so nothing of it is built or drawn. A winner's newest reward drops onto it.
extends Control

const Message := preload("res://scripts/join/message.gd")
const Names := preload("res://scripts/party/party_names.gd")
const Heads := preload("res://scripts/party/screens/player_heads.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Step := preload("res://scripts/town/town_step.gd")
const TownView := preload("res://scripts/town/town_view.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const Drop := preload("res://scripts/party/screens/phone_drop.gd")

## How low the "+2" sign may reach, as a share of the screen's height: over the main button on every phone.
const MORE_LOWEST := 0.7

var view := TownView.new()
## The town's own world and picture, so that it meets no other light and can be left undrawn.
var picture := SubViewport.new()
## Shares of the height the town is framed clear of, above and below.
var above_share := 0.0
var below_share := 0.0
## How often a new drawing was asked for.
var draws := 0

var _lawn := ColorRect.new()
var _shown_picture := TextureRect.new()
var _lot: ViewLot
## What the town was last asked for, and what stands, as plain values that can be compared.
var _wanted: Array = []
var _standing: Array = []
## The reward falling; null while the lot is still.
var _drop: Drop


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.name = "LotPicture"
	picture.own_world_3d = true
	picture.gui_disable_input = true
	picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	picture.add_child(view)
	# Plain lawn until the town stands: the page is never empty.
	_lawn.color = Kit.GRASS
	_shown_picture.name = "LotShown"
	_shown_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_shown_picture.visible = false
	for node: Control in [_lawn, _shown_picture]:
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(node)
	view.ahead.done.connect(_stands)
	view.signs.child_entered_tree.connect(_fade_card)
	resized.connect(_start)


## This phone's lot from what the host told it. `won` is null while nothing is won.
static func lot_of(looks: Message, seat: int, wire_name: String, points: int, won: Message) -> ViewLot:
	var lot := ViewLot.new()
	lot.seat = seat
	lot.name = Names.from_wire(wire_name)
	lot.look = Heads.own(looks, seat)
	lot.points = points
	if won == null or won.won == "":
		return lot
	for entry in won.won.split(Message.WON_MARK):
		lot.rewards.append(ViewLot.Reward.of_text(entry))
	# Only the newest are told. The rest are never seen, only counted for the "+2" sign, so copies stand for them.
	while lot.rewards.size() < won.count:
		lot.rewards.push_front(lot.rewards[0])
	return lot


## With `drop` the newest reward falls onto the lot, else it stands there at once. A drop goes on while the lot asked
## for stays the same, and ends with the first that differs.
func show_lot(lot: ViewLot, drop := false) -> void:
	# The paint key holds the color set too: the same lot is another picture in another set.
	var wanted := [lot.seat, lot.name, lot.look.paint_key(), lot.look.hat, lot.points, lot.leads, lot.champion, lot.cheers,
		lot.rewards.map(func(reward: ViewLot.Reward) -> String: return reward.text())]
	if _drop != null and wanted != _wanted:
		_drop.close()
		_drop = null
		set_process(false)
	_lot = lot
	_wanted = wanted
	if drop and _drop == null:
		_drop = Drop.new()
		# Built over even if it stands already, for the drop's own steps.
		_standing = []
		set_process(true)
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
		return
	add_child(picture)
	_shown_picture.texture = picture.get_texture()
	_start()


## Whether a reward is falling onto the lot, or about to.
func dropping() -> bool:
	return _drop != null


## Ends a drop at once: the lot stands as after it.
func finish_drop() -> void:
	if _drop != null:
		advance(Drop.END_S)


## One step of the drop; the engine calls it each picture while one runs. A lot put away stands still.
func advance(delta_s: float) -> void:
	if _drop == null or picture.get_parent() != self:
		return
	_drop.advance(delta_s)
	# A lot still being built is finished by its last step, in _stands.
	if _drop.is_over() and is_standing():
		_drop.close()
		_drop = null
		set_process(false)
		_draw_once()


func _process(delta: float) -> void:
	advance(delta)


func _ready() -> void:
	set_process(_drop != null)


## Whether the town stands as it was last asked for.
func is_standing() -> bool:
	return not _standing.is_empty() and _standing == _wanted + [picture.size]


## A phone says its player's name and points once, on the page's own card; the lot's small one is never seen (a big
## screen keeps it). The signs show it again each time they are written, so it is faded out from the start, which no
## writing undoes, and hidden once the town stands.
func _fade_card(node: Node) -> void:
	if node.name.begins_with("Card"):
		(node as CanvasItem).modulate = Color.TRANSPARENT


func _tidy_signs() -> void:
	for node in view.signs.get_children():
		var sign := node as Control
		if sign.name.begins_with("Card"):
			sign.visible = false
		elif sign.name.begins_with("More"):
			# The "+2" sign stood in the hidden card's row, where the button now is.
			sign.position.y = minf(sign.position.y, size.y * MORE_LOWEST - sign.size.y)


func _start() -> void:
	# The town's steps need the picture's size, so they are made only in the tree.
	if _lot == null or size.x < 1.0 or size.y < 1.0 or not view.is_inside_tree():
		return
	if picture.size != Vector2i(size):
		picture.size = Vector2i(size)
	if is_standing():
		return
	var lots: Array[ViewLot] = [_lot]
	var steps := view.steps(lots, size.y * above_share, size.y * below_share)
	# Kept drawn while it builds, so that a shader's first use falls in these pictures. Before a drop the last picture
	# stays, so that the new reward is not seen before it falls.
	picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _drop != null:
		steps.append_array(_drop.steps(view, _lot))
		if _shown_picture.visible:
			picture.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var asked := _wanted + [picture.size]
	steps.append(Step.new("stands", func() -> void: _standing = asked))
	view.ahead.build(steps)
	# What stood is changed a piece at a time from here: asked for again before the new lot stands, it is built again.
	_standing = []


# One last drawing of the town as it stands, then none.
func _stands() -> void:
	# The near trees are left out on a phone: with them the richest lot is over a phone's triangles.
	var trees := view.get_node_or_null("Built/Trees") as Node3D
	if trees != null:
		trees.visible = false
	_tidy_signs()
	_shown_picture.visible = true
	if _drop == null:
		_draw_once()
		return
	picture.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# A drop whose time ran out while the lot was built ends here.
	advance(0.0)


func _draw_once() -> void:
	picture.render_target_update_mode = SubViewport.UPDATE_ONCE
	draws += 1


func _notification(what: int) -> void:
	# A picture put away is nobody's child, so it goes with this page only by hand.
	if what == NOTIFICATION_PREDELETE and picture.get_parent() == null:
		picture.free()
	# The party goes on while the app is away, so on return the reward just stands there.
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		finish_drop()
