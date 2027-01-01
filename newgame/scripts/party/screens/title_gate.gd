## What the party page does with the street behind its title (title_world.gd): takes over the one it is handed, else
## makes one a piece a picture behind sky-colored paper; lets it rest under other pages, gives it up behind the lobby's
## town and a phone page, and makes the next one when the title returns. It also saves the battery of a phone or tablet
## left alone on the title.
extends RefCounted

const World := preload("res://scripts/title/title_world.gd")
const Title := preload("res://scripts/party/screens/title_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const Step := preload("res://scripts/town/town_step.gd")
const HouseSky := preload("res://scripts/house/house_sky.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const Message := preload("res://scripts/join/message.gd")

## How long the sky takes to make way for a street that was built behind it: seen as a change and not as a jump.
const FADE_S := 0.5
## This long without a touch on the title and the battery is saved.
const IDLE_S := 20.0
## A stick pushed less far than this only rests crooked.
const STICK_DEAD := 0.3

## What makes a page's own street; null for none. Tests replace it.
static var default_world: Callable = func() -> World: return World.new()
## What reads this device's remembered look from its file; null for none. Tests replace it.
static var default_look: Callable = JoinParty.saved_look

## The street; null when there is none. Set before open() to hand one over.
var world: World
var graphics: Graphics
## Whether this device's remembered toy is the one that waves (a phone).
var own_toy := false
## Whether this device saves its battery (phones and tablets).
var saves := false

var _shell: Control
var _title: Title
## True once the street is not wanted: the lobby's town stands or a phone page is up.
var _gone: Callable
## Has the page decide anew whether its paper shows.
var _repaint: Callable
var _area := Rect2()
## What is left to build of a street made here.
var _steps: Array[Step] = []
## The sky-colored paper over a street still being built; null until one is made.
var _sky: ColorRect
var _turn := 0
## What uncovers() said when the paper was last seen to.
var _told := false
## Whether the title was in front at the last look.
var _was_front := false
## This device's remembered toy, null for none, and what tells it from another.
var _own: PlayerLook
var _own_key := ""
## What the street was built in: the color set and the own toy.
var _painted_set := 0
var _painted_own := ""
var _idle_s := 0.0
var _dozing := false


func _init(shell: Control, title: Title, gone: Callable, repaint: Callable) -> void:
	_shell = shell
	_title = title
	_gone = gone
	_repaint = repaint


## In the page's first picture, with the title already on it.
func open() -> void:
	if world != null:
		_take()
	follow()


## Brings the street and the page's paper in line with what the page shows; asked whenever the title comes or goes.
func follow() -> void:
	if _shell.is_inside_tree():
		_bring_in_line()
		_tell()


func _tell() -> void:
	_told = uncovers()
	_repaint.call()


func _bring_in_line() -> void:
	var front := _title.is_visible_in_tree()
	var gone: bool = _gone.call()
	# A look is picked on pages over the title, so it is read as the title comes back.
	if front and not _was_front:
		_read_own()
	_was_front = front
	if world != null and gone:
		_turn = world.turn + 1
		_drop()
	elif world != null and front and (_painted_set != PlayerColors.active() or _painted_own != _own_key):
		_turn = world.turn
		_drop()
	if world == null and front:
		_make()
	if world != null:
		world.resting = not front
		world.visible = front
	if front:
		_title.name_sign.repaint()
	else:
		_idle_s = 0.0
		_doze(false)
	if _sky != null:
		_sky.visible = front and world != null and _sky.modulate.a > 0.0


## One picture: one piece of a street being built, then the sky makes way. The paper's owner sees to every other
## change of it, so here only the street's own is told.
func step(delta_s: float) -> void:
	_bring_in_line()
	if uncovers() != _told:
		_tell()
	if world == null or not world.visible:
		return
	if not _steps.is_empty():
		# What another thread is still making is waited for: running it now would stop the picture.
		if not _steps[0].can_run():
			return
		var piece: Step = _steps.pop_front()
		piece.run.call()
		if _steps.is_empty():
			_built()
	elif _sky != null and _sky.visible:
		_sky.modulate.a = maxf(_sky.modulate.a - delta_s / FADE_S, 0.0)
		_sky.visible = _sky.modulate.a > 0.0


## Whether the page's paper has to make way: a built street shows behind the title.
func uncovers() -> bool:
	return world != null and world.visible and _steps.is_empty()


## Whether work ahead may run: nothing is shown that it could stutter.
func show_over() -> bool:
	return world == null or world.is_show_over()


func lay_out(area: Rect2) -> void:
	_area = area
	if _sky != null:
		_sky.size = _shell.get_viewport_rect().size
	if world != null and _steps.is_empty():
		_lay_out_world()


func pass_time(delta_s: float) -> void:
	if not saves or not _title.is_visible_in_tree():
		_idle_s = 0.0
		_doze(false)
		return
	_idle_s += delta_s
	if _idle_s >= IDLE_S:
		_doze(true)


## Every input event: a touch, key or stick brings all back at once.
func touched(event: InputEvent) -> void:
	var stick := event as InputEventJoypadMotion
	var pushed := stick != null and absf(stick.axis_value) > STICK_DEAD
	if pushed or event is InputEventScreenTouch or event is InputEventScreenDrag or event is InputEventMouseButton \
			or event is InputEventKey or event is InputEventJoypadButton:
		_idle_s = 0.0
		_doze(false)


## The page is going: nothing stays set.
func close() -> void:
	_doze(false)


func _take() -> void:
	if world.get_parent() == null:
		_shell.add_child(world)
	else:
		world.reparent(_shell)
	_turn = world.turn
	# Before the first follow(): the title may stand in front already.
	_read_own()
	_note_paint()
	world.name_sign = _title.name_sign
	_title.name_sign.pose(world.time_s)
	_lay_out_world()


func _make() -> void:
	world = default_world.call()
	if world == null:
		return
	world.turn = _turn
	world.own_look = _own
	world.name_sign = _title.name_sign
	_note_paint()
	_shell.add_child(world)
	_cover_with_sky()
	_steps = world.steps()
	if _steps.is_empty():
		_built()


func _built() -> void:
	_lay_out_world()
	world.begin(false)
	_title.name_sign.pose(INF)


func _drop() -> void:
	_steps.clear()
	_shell.remove_child(world)
	world.queue_free()
	world = null
	_title.name_sign.pose(INF)


## Just over the page's paper, so under the title's name and buttons.
func _cover_with_sky() -> void:
	if _sky == null:
		_sky = ColorRect.new()
		_sky.name = "Sky"
		_sky.color = HouseSky.SKY
		_sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shell.add_child(_sky)
		_shell.move_child(_sky, 1)
		_sky.size = _shell.get_viewport_rect().size
	_sky.modulate.a = 1.0


func _lay_out_world() -> void:
	if _area.has_area():
		world.lay_out(_area, Title.name_rect(_area).end.y, Title.buttons_top(_area))


func _read_own() -> void:
	var kept: Message = default_look.call() if own_toy else null
	_own = null if kept == null else kept.own_look()
	_own_key = "" if _own == null else "%d %s %s %s" % [_own.color, _own.hat, _own.animal, _own.face]


func _note_paint() -> void:
	_painted_set = PlayerColors.active()
	_painted_own = _own_key


func _doze(on: bool) -> void:
	if on == _dozing:
		return
	_dozing = on
	graphics.save_battery(on)
