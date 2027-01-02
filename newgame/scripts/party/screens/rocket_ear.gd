## The sounds of the fireworks that are seen: each show's rockets, by the picture's own clock and the picture's own
## constants, each start its sound as they leave.
extends RefCounted

const List := preload("res://scripts/sound/effects_list.gd")
const Watch := preload("res://scripts/sound/rocket_watch.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const PodiumSky := preload("res://scripts/race/race_podium_sky.gd")
const Finale := preload("res://scripts/house/house_end_sky.gd")

## Shape Race's three, as the shader draws them: a ball, a ball with a ring and crackle, and hanging golden trails.
const VOLLEY: Array[StringName] = [List.FIREWORK, List.CRACKLE, List.RAIN]

## (kind: StringName) starts one sound.
var _play: Callable
var _podium := Watch.new()
var _shape := Watch.new()
var _end := Watch.new()


func _init(play: Callable) -> void:
	_play = play


## The Rally's ending, `t_s` on its clock; `view` names the picture, so that a new one catches nothing up.
func podium(view: int, t_s: float) -> void:
	_volley(_podium, view, t_s, PodiumSky.PLACES)


## A Shape Race's ending, `t_s` on its reveal's clock.
func shape(match_id: int, t_s: float) -> void:
	_volley(_shape, match_id, t_s, Fireworks.PLACES)


## The party's end, `t_s` since the crown sat. Its first five are balls; the four that open together share one sound.
func party_end(party_id: int, t_s: float) -> void:
	var leaves: Array[float] = []
	for n in Finale.FINALE_FROM + 1:
		leaves.append(Finale.opens_s(n) - Finale.CLIMB_S)
	var n := _end.due(party_id, t_s, leaves)
	if n >= 0:
		_play.call(List.FINALE if n == Finale.FINALE_FROM else List.FIREWORK)


func shape_unseen() -> void:
	_shape.unseen()


func end_unseen() -> void:
	_end.unseen()


## The party's end is over: the next one is heard from its start.
func end_over() -> void:
	_end.forget()


## The party is left.
func forget() -> void:
	_podium.forget()
	_shape.forget()
	_end.forget()


func _volley(watch: Watch, key: int, t_s: float, places: Array[Vector4]) -> void:
	var leaves: Array[float] = []
	for n in places.size():
		leaves.append(places[n].z - Fireworks.MORES[n].z)
	var n := watch.due(key, t_s, leaves)
	if n >= 0:
		_play.call(VOLLEY[n])
