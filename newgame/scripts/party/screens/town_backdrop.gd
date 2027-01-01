## The plain lawn a page lays under its words while the town behind it builds, and the page's hold on that town: brought
## out with show_over(), put away again when the page is hidden or leaves the tree. The lawn lifts once the town stands.
extends ColorRect

## The town came onto the screen behind this page or left it, so the shell's paper has to make way or come back.
signal changed

const Kit := preload("res://scripts/speed_kit.gd")
const TownGate := preload("res://scripts/party/screens/town_gate.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")

## How long the lawn takes to make way for a town that was waited for: short, but seen as a change and not as a jump.
const FADE_S := 0.4

## Set by the lobby: the big crown hangs in the town it asks for.
var crowned := false
## And what that crown hangs under (house_town.crown_under); 0 on every other page.
var crown_under := 0.0
## The house height the town's camera holds at least (house_town.height_held); 0 on every page but a party for one's end.
var height_held := 0.0
## The lawn was never seen, as the page lies under a picture until the town stands: the town then does not fade in.
var at_once := false
## Whether the town is on the screen behind the page.
var shows := false
## The town has stood under this page: from then on its changes are seen as they happen.
var revealed := false

var _town: TownGate
var _fade: Tween
## Nothing asked since the town came out: what stands may have been built for another page's room.
var _came_out := false


func _init() -> void:
	name = "Lawn"
	color = Kit.GRASS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func attach(town: TownGate) -> void:
	_town = town
	if _town != null:
		_town.view.ahead.done.connect(reveal)
		_town.stood.connect(reveal)


func _exit_tree() -> void:
	show_over(false)
	if _town != null:
		_town.view.ahead.done.disconnect(reveal)
		_town.stood.disconnect(reveal)
		_town = null


func show_over(on: bool) -> void:
	if _town == null or on == shows:
		return
	shows = on
	_came_out = on
	visible = on
	# Taken over from the moment, which showed this very picture: no lawn comes over it again.
	if on and _town.hand_over:
		revealed = true
	_town.hold(self, on)
	if on:
		_set_seen(revealed)
	elif _fade != null:
		# The signs are the next page's now: a fade still running here would write over what that page set.
		_fade.kill()
	changed.emit()


## Has the town built for this page, which keeps `above_px` and `below_px` of the screen for itself; `sides` is what
## its safe area keeps at the left and right.
func ask(lots: Array[ViewLot], above_px: float, below_px: float, sides: Vector2) -> void:
	if _town == null:
		return
	if _came_out and revealed and _town.room() != Vector2(above_px, below_px):
		revealed = false
		_set_seen(false)
	_came_out = false
	_town.view.crown_under = crown_under
	_town.view.height_held = height_held
	if not _town.build(lots, above_px, below_px, sides, crowned) and shows and not revealed:
		revealed = true
		_set_seen(true)


## The town fades in, if it stands and nothing holds it back.
func reveal() -> void:
	if revealed or not shows or not _town.can_be_seen():
		return
	revealed = true
	if at_once:
		_set_seen(true)
		return
	_fade = create_tween().set_parallel()
	_fade.tween_property(self, "modulate:a", 0.0, FADE_S)
	_fade.tween_property(_town.view.signs, "modulate:a", 1.0, FADE_S)


# The town's signs are every page's: each page says anew whether they are seen.
func _set_seen(seen: bool) -> void:
	if _fade != null:
		_fade.kill()
	modulate.a = 0.0 if seen else 1.0
	_town.view.signs.modulate.a = 1.0 if seen else 0.0
