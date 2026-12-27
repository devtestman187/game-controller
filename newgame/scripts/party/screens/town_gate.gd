## Owns the big screen's one town. It makes the town's lots from the party (nothing else does), and has the town built
## a piece a picture: only for a change, and not at all while the town is put away. A page asks with build(); when that
## says true it may wait for view.ahead.done and then ask is_standing(), but it shows its words without the town too.
extends Node

const Party := preload("res://scripts/party/party.gd")
const Rewards := preload("res://scripts/party/party_rewards.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Limits := preload("res://scripts/limits.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Step := preload("res://scripts/town/town_step.gd")
const HouseTown := preload("res://scripts/house/house_town.gd")
const HousePaint := preload("res://scripts/house/house_paint.gd")
const Drop := preload("res://scripts/town/town_drop.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const HouseGoal := preload("res://scripts/house/house_goal.gd")

## A town stands. When a newer look waits, its building starts right after this, so `ahead.done` is not said for it.
signal stood

## In what _values() says: how many entries stand before the lots', and where a taken lot's entry has its look (color,
## hat, animal and face, in a row).
const ROOM_VALUES := 5
const LOOK_AT := 2
const LOOK_VALUES := 4

## The town itself: a page takes `ahead.done` from it.
var view := HouseTown.new()
## Who joins falls onto their lot.
var drop := Drop.new()
## On while the reward's page gives its picture to the page after it.
var hand_over := false

## Where the town is built while another picture is on the screen: its own world, so that its light meets no other,
## and never drawn. Null until first used.
var _backstage: SubViewport
var _lots: Array[ViewLot] = []
var _above_px := 0.0
var _below_px := 0.0
var _sides := Vector2.ZERO
var _crown := false
## Whether what was asked last still counts: not after a cancel.
var _asking := false
## What was asked last, and what the steps queued or run are for, as plain values that can be compared.
var _wanted: Array = []
var _built_for: Array = []
var _built_screen := Vector2.ZERO
## The last of the queued steps has run.
var _standing := false
## The lots that had a player when the shown page last asked, and whether that still holds.
var _taken: Array[int] = []
var _taken_known := false
var _holders: Array[Object] = []
## This gate's own name for holding the prizes still.
var _hold_name := StringName("town_gate %d" % get_instance_id())


func _init() -> void:
	add_child(view)
	add_child(drop)
	view.lot_stood.connect(drop.land)


func _notification(what: int) -> void:
	# A town asked for before the gate was in the tree starts now.
	if what == NOTIFICATION_POST_ENTER_TREE:
		_start()
	# A town put away is nobody's child, so it goes with the gate only by hand.
	elif what == NOTIFICATION_PREDELETE and view.get_parent() == null:
		view.free()


# The paint is one for every town: a gate closed under Pause must not leave the next one at rest.
func _exit_tree() -> void:
	HousePaint.release(_hold_name)


## Under Pause: the prizes ease to rest while the houses go on processing, so that none stops in mid air.
func rest(on: bool) -> void:
	if on:
		HousePaint.hold(_hold_name)
	else:
		HousePaint.release(_hold_name)


## Alone, the crown is the height to build up to: it hangs there, over its gold line. Every page before the end asks
## this of its lots; more players have no such height.
static func ask_crown(lots: Array[ViewLot], party: Party) -> void:
	if party.players.size() != 1:
		return
	for lot in lots:
		if not lot.free:
			lot.crown_at = HouseGoal.crown_height(party.length)


## The party's lots in seat order, one for each seat up to the party's size or the highest seat taken; an empty seat is
## a free lot. A win's lot is a place in this list.
static func lots_of(party: Party) -> Array[ViewLot]:
	var count := Limits.PARTY_PLAYERS
	for player in party.players:
		count = maxi(count, player.seat)
	var out: Array[ViewLot] = []
	for i in count:
		var lot := ViewLot.new()
		lot.seat = i + 1
		lot.free = true
		lot.unplayed = party.phase == Party.Phase.LOBBY
		out.append(lot)
	var best := party.champions()
	# The result, not `rewarded`, which is for the results and the reward alone.
	var winners: Array = [] if party.last_result == null else Rewards.earned(party.last_result).keys()
	for player in party.players:
		var lot := out[player.seat - 1]
		lot.free = false
		lot.name = player.name
		lot.look = player.look.copy()
		lot.points = player.points
		lot.rewards = player.rewards.duplicate()
		lot.entries = player.entries.duplicate()
		lot.here = player.here
		lot.ready = party.phase == Party.Phase.LOBBY and player.ready
		lot.leads = player.points > 0 and best.has(player.number)
		lot.champion = party.phase == Party.Phase.END and best.has(player.number)
		lot.cheers = winners.has(player.number)
	return out


## What a page keeps free of the town's signs at the left (x) and right (y), for its safe area on a screen this wide.
static func sides_of(area: Rect2, wide: float) -> Vector2:
	return Vector2(area.position.x, wide - area.end.x)


## Has the town built to these lots; asking again for the same changes nothing. True while there is something to wait
## for. `crown`: the big crown hangs in the sky.
func build(lots: Array[ViewLot], above_px: float, below_px: float, sides := Vector2.ZERO, crown := false) -> bool:
	_lots = lots
	_above_px = above_px
	_below_px = below_px
	_sides = sides
	_crown = crown
	_wanted = _values(lots, above_px, below_px, sides, crown)
	_asking = true
	_start()
	return not is_standing()


## Whether build() with these would change the town from what was asked last.
func would_change(lots: Array[ViewLot], above_px: float, below_px: float, sides: Vector2, crown := false) -> bool:
	return not _asking or _wanted != _values(lots, above_px, below_px, sides, crown)


## For the results, over a standing game: the town, shown nowhere, goes where it can be built without being drawn, or
## comes out of there. A town on the screen stays where it is.
func set_backstage(on: bool) -> void:
	var at := view.get_parent()
	if not on:
		if at != null and at == _backstage:
			_backstage.remove_child(view)
		return
	if at != null:
		return
	if _backstage == null:
		_backstage = SubViewport.new()
		_backstage.own_world_3d = true
		_backstage.render_target_update_mode = SubViewport.UPDATE_DISABLED
		_backstage.gui_disable_input = true
		add_child(_backstage)
	# The screen's size, which the town's places and words are worked out from.
	_backstage.size = Vector2i(get_viewport().get_visible_rect().size)
	_backstage.add_child(view)
	_start()


## Whether the town stands as it was last asked for.
func is_standing() -> bool:
	return _standing and (not _asking or _wanted == _built_for)


## Whether a town stands that is at most some looks behind what was last asked: good enough to be seen.
func can_be_seen() -> bool:
	return _standing and (not _asking or _wanted == _built_for or _only_looks_differ())


## Whether pieces of the town are being built, a picture each; a town put away builds none.
func is_building() -> bool:
	return view.is_inside_tree() and view.ahead.is_processing()


## Told the lots by a page that watches who joins, before they are built. A player on a lot that was free when it last
## asked drops onto it, if the town is seen (`seen`: not still coming up). The first asking after the town was put away
## only takes note.
func welcome(lots: Array[ViewLot], seen: bool) -> void:
	var taken: Array[int] = []
	for i in lots.size():
		if not lots[i].free:
			taken.append(i)
			if seen and _taken_known and not _taken.has(i):
				drop.expect(i)
	_taken = taken
	_taken_known = true


## For get ready, a game and its countdown: the town leaves the tree, so nothing of it is drawn, moved or built, and
## comes back as it was.
func set_shown(on: bool) -> void:
	if on == (view.get_parent() == self):
		return
	if on:
		set_backstage(false)
		add_child(view)
		# A moment that ended while the town was away could not aim it.
		if _standing and not view.posed:
			view.aim_if_due()
		_start()
	else:
		drop.finish()
		_taken_known = false
		remove_child(view)


## A page's own saying that it shows the town behind it, or no longer does. One page may come up before the last one is
## hidden, so the town is put away only when no page shows it.
func hold(page: Object, on: bool) -> void:
	_holders.erase(page)
	if on:
		_holders.append(page)
	set_shown(not _holders.is_empty())


## What the town is built, or being built, to keep free above and below, as (above, below); (-1, -1) for none.
func room() -> Vector2:
	return Vector2(-1, -1) if _built_for.is_empty() else Vector2(_built_for[0], _built_for[1])


## Gives up what is not built yet; `ahead.done` lets go whoever waits.
func cancel() -> void:
	_asking = false
	view.ahead.cancel()


func _start() -> void:
	# The town's steps need the screen's size, so they are made only with the town in the tree.
	if not _asking or not view.is_inside_tree():
		return
	var screen := view.get_viewport().get_visible_rect().size
	if _wanted == _built_for and screen == _built_screen:
		return
	# A phone may send another look at every picture: the town being built is finished first, or none would ever stand.
	if not _standing and view.ahead.left() > 0 and screen == _built_screen and _only_looks_differ():
		return
	view.signs.sides = _sides
	view.show_crown(_crown)
	var steps := view.steps(_lots, _above_px, _below_px)
	var last := Step.new("stands", _stands)
	last.dropped = _forget
	steps.append(last)
	# This throws out any list that waits, and with it what that one was for.
	view.ahead.build(steps)
	_built_for = _wanted
	_built_screen = screen
	_standing = false


# The last step: whoever waits for a town sees this one, then a look that came meanwhile is taken.
func _stands() -> void:
	_standing = true
	stood.emit()
	_start()


# The queued steps were thrown out before the last of them: the town is only partly changed.
func _forget() -> void:
	_built_for = []
	_standing = false


# Whether what was asked last differs from what the steps are for in players' looks alone.
func _only_looks_differ() -> bool:
	if _built_for.size() != _wanted.size():
		return false
	for i in _wanted.size():
		if _wanted[i] == _built_for[i]:
			continue
		if i < ROOM_VALUES:
			return false
		var now: Array = _wanted[i]
		var built: Array = _built_for[i]
		if now.size() != built.size():
			return false
		for at in now.size():
			if (at < LOOK_AT or at >= LOOK_AT + LOOK_VALUES) and now[at] != built[at]:
				return false
	return true


static func _values(lots: Array[ViewLot], above_px: float, below_px: float, sides: Vector2, crown: bool) -> Array:
	# The color set too: the same lots are another town in another set.
	var out: Array = [above_px, below_px, sides, PlayerColors.active(), crown]
	for lot in lots:
		if lot.free:
			out.append([lot.seat])
			continue
		var won := lot.entries.map(func(entry: ViewLot.Entry) -> String: return entry.text())
		out.append([lot.seat, lot.name, lot.look.color, lot.look.hat, lot.look.animal, lot.look.face, lot.points, won,
			lot.here, lot.ready, lot.cheers, lot.unplayed, lot.pale, lot.pale_golden, lot.crown_at, lot.champion])
	return out
