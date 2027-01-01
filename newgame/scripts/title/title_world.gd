## The street behind the title: four towers with their toys, the crown, and the show on it. One clock moves everything
## (title_acts.gd says what happens when), so it can be handed from one page to another in the middle of it.
extends Node3D

const Step := preload("res://scripts/town/town_step.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const HouseSky := preload("res://scripts/house/house_sky.gd")
const Sizes := preload("res://scripts/house/house_sizes.gd")
const TitleName := preload("res://scripts/title/title_name.gd")
const TitleActs := preload("res://scripts/title/title_acts.gd")
const TitleStreet := preload("res://scripts/title/title_street.gd")
const TitleToys := preload("res://scripts/title/title_toys.gd")
const TitleCars := preload("res://scripts/title/title_cars.gd")
const TitleShow := preload("res://scripts/title/title_show.gd")
const TitleCamera := preload("res://scripts/title/title_camera.gd")
const TitleAhead := preload("res://scripts/title/title_ahead.gd")

## The dragon has landed and the cheer is over. Once for each begin(true).
signal show_over

## How long the show at the app's start takes.
const SHOW_S := TitleActs.SHOW_S
## Where the name and the buttons are taken to be until a page says, as shares of the screen.
const NAME_FOOT := 0.22
const BUTTONS_TOP := 0.84
## The town's daylight (town_view.gd, which is not loaded here: it brings the signs and the rally with it; a test
## holds these equal to its own).
const SUN_COLOR := Color("#fff2da")
const SUN_ENERGY := 0.62
const AIR_COLOR := Color("#e8eeff")
const AIR_ENERGY := 0.5
## How high the toys reach over their roofs: standing, and hopping with their arms up.
const TOY_HIGH := 3.5
const CHEER_HIGH := 4.6
## The towers' outer half width, and how far a car reaches toward us from its lane.
const TOWER_HALF := 2.7
const CAR_NEAR_SIDE := 0.8
## The crown's size by the name's height, its gap after the name, and where it hangs with no name.
const CROWN_PER_NAME := 0.95
const CROWN_GAP := 0.62
const CROWN_ALONE := Vector2(0.74, 0.55)

## The name it moves; the page owns and places it. Null for none.
var name_sign: TitleName
## This device's own toy, which is the one that waves; null for none remembered. Set before steps().
var own_look: PlayerLook
## Which toy gets which prize this time; goes up each time the title returns. Set before steps().
var turn := 0
## The show's clock. It stands while `resting`.
var time_s := 0.0
## Behind another page: nothing moves.
var resting := false:
	set(on):
		resting = on
		if _street != null:
			_street.rest(on)

var _camera: Camera3D
var _street: TitleStreet
var _toys: TitleToys
var _cars: TitleCars
var _show: TitleShow
var _built := false
## A show is running whose end has not been said yet.
var _owed := false
## The last lay_out(); no size before the first one.
var _area := Rect2()
var _lines := Vector2.ZERO


## What is left to build, one small piece each. After the last one it can be seen.
func steps() -> Array[Step]:
	visible = false
	_camera = Camera3D.new()
	_camera.name = "Camera"
	add_child(_camera)
	_make_parts()
	TitleAhead.ask()
	var out: Array[Step] = [Step.new("light", _light)]
	# The street and the show first, which need none of the code the thread reads; then a wait for it.
	out.append_array(_street.steps())
	out.append_array(_show.steps())
	var code := Step.new("title_code", TitleAhead.take)
	code.waits_for = TitleAhead.is_in
	out.append(code)
	out.append_array(_toys.steps())
	out.append_array(_cars.steps())
	out.append(Step.new("title", _finish, true))
	return out


func is_built() -> bool:
	return _built


## With `show` from the first picture on, else calm at once: every floor there and the name whole.
func begin(show: bool) -> void:
	time_s = 0.0 if show else SHOW_S
	_owed = show
	_pose()


func is_show_over() -> bool:
	return time_s >= SHOW_S


## Moves the clock on and everything with it.
func advance(delta_s: float) -> void:
	if resting or not _built:
		return
	time_s += delta_s
	_pose()
	if _owed and is_show_over():
		_owed = false
		show_over.emit()


## Whether nothing large moves now, so that a picture that comes late would not be seen.
func is_calm() -> bool:
	return TitleActs.at(time_s).calm


## Fits the street between the name and the buttons: `area` is the safe area, no tower, toy or car reaches over
## `name_bottom` or under `buttons_top` (px), except the road under the buttons.
func lay_out(area: Rect2, name_bottom: float, buttons_top: float) -> void:
	_area = area
	_lines = Vector2(name_bottom, buttons_top)
	if _built:
		_frame()
		_pose()


func _process(delta: float) -> void:
	advance(delta)


func _make_parts() -> void:
	var looks := TitleActs.looks(turn, own_look)
	var winner := TitleActs.winner(turn)
	_street = TitleStreet.new()
	_street.name = "Street"
	_street.configure(winner, TitleActs.floors(turn), looks)
	_toys = TitleToys.new()
	_toys.name = "Toys"
	_toys.configure(looks, winner, TitleActs.waver(turn))
	_cars = TitleCars.new()
	_cars.name = "Cars"
	_show = TitleShow.new()
	_show.name = "Show"
	_show.configure(TitleActs.prize(turn), looks[winner].ink())
	for part: Node3D in [_street, _toys, _cars, _show]:
		add_child(part)


func _light() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = HouseSky.SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AIR_COLOR
	env.ambient_light_energy = AIR_ENERGY
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.light_color = SUN_COLOR
	sun.light_energy = SUN_ENERGY
	sun.shadow_enabled = false
	sun.basis = Basis.looking_at(Plants.SUN_WAY.normalized())
	add_child(sun)


func _finish() -> void:
	_built = true
	visible = true
	_camera.make_current()
	_street.rest(resting)
	_frame()
	_pose()


func _view() -> Vector2:
	return get_viewport().get_visible_rect().size if is_inside_tree() else _area.end


# The camera, then the crown after the name.
func _frame() -> void:
	var view := _view()
	if _area.size == Vector2.ZERO:
		_area = Rect2(Vector2.ZERO, view)
		_lines = Vector2(view.y * NAME_FOOT, view.y * BUTTONS_TOP)
	var high := PackedVector3Array()
	var low := PackedVector3Array()
	var winner := TitleActs.winner(turn)
	for i in TitleActs.TOWERS:
		var x := TitleStreet.tower_x(i)
		var top := _street.top_of(i)
		high.append(Vector3(x, top + (CHEER_HIGH if i == winner else TOY_HIGH), TitleStreet.TOY_Z))
		for side: float in [-TOWER_HALF, TOWER_HALF]:
			high.append(Vector3(x + side, top, Sizes.DEEP * 0.5))
			low.append(Vector3(x + side, 0, Sizes.DEEP * 0.5))
	# The cars' wheels on the road, in the near lane.
	var near: float = TitleCars.LANES.max() + CAR_NEAR_SIDE
	for x: float in [-TitleStreet.APART, 0.0, TitleStreet.APART]:
		low.append(Vector3(x, TitleCars.ROAD_Y, near))
	var band := Rect2(_area.position.x, _lines.x, _area.size.x, _lines.y - _lines.x)
	TitleCamera.frame(_camera, view.aspect(), Rect2(band.position / view, band.size / view), high, low)
	_hang_crown(view)


func _hang_crown(view: Vector2) -> void:
	var room := _lines.x - _area.position.y
	var spot := Vector2(_area.position.x + _area.size.x * CROWN_ALONE.x, _area.position.y + room * CROWN_ALONE.y)
	var wide := room * CROWN_PER_NAME * 0.8
	if name_sign != null:
		var ink := name_sign.ink_rect()
		wide = ink.size.y * CROWN_PER_NAME
		spot = Vector2(minf(ink.end.x + wide * CROWN_GAP, _area.end.x - wide * 0.5), ink.get_center().y)
	var deep := _camera.position.length()
	var unit := deep * _camera.size / view.y
	_street.place_crown(_camera.project_position(spot, deep), wide * unit, deg_to_rad(TitleCamera.YAW_DEG))


func _pose() -> void:
	if name_sign != null:
		name_sign.pose(time_s)
	if not _built:
		return
	var acts := TitleActs.at(time_s)
	_street.pose(acts, time_s, time_s - TitleActs.LANDS_S)
	var spots: Array[Vector3] = []
	for i in TitleActs.TOWERS:
		spots.append(_street.toy_spot(i))
	_toys.pose(acts, time_s, spots)
	_cars.pose(acts.cars_s)
	_show.pose(acts, time_s, _street.new_floor(), _street.new_floor_high(), spots[TitleActs.winner(turn)])
