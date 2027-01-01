## The end page stays open for as long as the players like. Once its show is over and the town stands, a picture works
## nothing out again; a town that changes is dressed for the end again.
extends "res://tests/case.gd"

const HouseTown := preload("res://scripts/house/house_town.gd")
const HouseEndShow := preload("res://scripts/house/house_end_show.gd")
const Burst := preload("res://scripts/house/house_end_burst.gd")
const Entry := preload("res://scripts/party/party_entry.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

const PICTURE_S := 1.0 / 60.0
## The crown sits after 1.8 s, the fireworks last 6 s and the day takes 0.8 s to come back: 8.6 s.
const OVER_S := 9.0
## Somewhere no show puts a crown: one that is still there was not placed again.
const MOVED := Vector3(0, -50, 0)

var _town: HouseTown
var _show: HouseEndShow
var _lots: Array[ViewLot] = []


func test_after_the_end_a_picture_places_no_crown_again() -> void:
	await _end()
	_play_out()
	_crown().position = MOVED
	_show.play(OVER_S + PICTURE_S)
	eq(_crown().position, MOVED, "the crown's place after one more picture")


func test_while_the_fireworks_are_up_every_picture_is_worked_out() -> void:
	await _end()
	_play_out()
	_crown().position = MOVED
	_show.play(OVER_S - 1.0)
	check(_crown().position != MOVED, "the crown is placed at 8 s")


func test_a_new_setup_places_the_crown_again() -> void:
	await _end()
	_play_out()
	_crown().position = MOVED
	_show.setup(_town, _lots, [1] as Array[int])
	_show.play(OVER_S)
	check(_crown().position != MOVED, "placed after setup()")


## The town hangs its crown anew when it is aimed, and nobody asked it for one: the winner's would be gone for good.
func test_a_town_aimed_after_the_end_gives_the_winner_their_crown_back() -> void:
	await _end()
	_play_out()
	var sat := _crown().position
	_town.aim_if_due()
	_show.play(OVER_S + PICTURE_S)
	eq([_crown().visible, _crown().position], [true, sat], "the crown seen and its place, one picture after the aim")


## A player who leaves late hangs their arms: their toy is another one, built after the show was over.
func test_a_toy_built_after_the_end_is_dressed_for_it() -> void:
	await _end()
	_play_out()
	var old := _town.toy_of(0).get_instance_id()
	_lots[0].look = PlayerLook.new(0, "party")
	_town.ahead.build(_town.steps(_lots, 0, 0))
	var pictures := 0
	while _town.ahead.left() > 0 and pictures < 200:
		_show.play(OVER_S + pictures * PICTURE_S)
		_town.ahead._process(PICTURE_S)
		pictures += 1
	_show.play(OVER_S + pictures * PICTURE_S)
	check(_town.toy_of(0).get_instance_id() != old, "another toy")
	check(_town.toy_of(0).has_meta(HouseEndShow.POSED), "the new toy is posed")


func test_the_nine_bursts_share_their_sparks_and_keep_their_own_paint() -> void:
	await _end()
	var sparks: Dictionary[int, bool] = {}
	var paints: Dictionary[int, bool] = {}
	for node in _show.get_node("Fireworks").get_children():
		var burst := node as Burst
		sparks[burst.multimesh.get_instance_id()] = true
		paints[burst.material_override.get_instance_id()] = true
		# 88 and 28 stars of the two balls, 26 of the rocket's litter, the rocket and the core.
		eq(burst.multimesh.instance_count, 144, "sparks of " + burst.name)
	eq([sparks.size(), paints.size()], [1, 9], "spark meshes and materials of nine bursts")


func _play_out() -> void:
	_show.play(0.0)
	# The meshes for the winners' and the others' poses are made one a picture.
	for i in 60:
		_show.play(OVER_S - 60 * PICTURE_S + i * PICTURE_S)
	_show.play(OVER_S)


func _crown() -> Node3D:
	return _town.get_node("Built/Surroundings/Crown") as Node3D


func _end() -> void:
	_town = HouseTown.new()
	await mount(_town, Vector2i(1280, 720))
	_lots = []
	for seat in 3:
		var lot := ViewLot.new()
		lot.seat = seat + 1
		lot.name = "Player %d" % (seat + 1)
		lot.look = PlayerLook.of_color(seat)
		lot.entries.append(Entry.of("", 3))
		_lots.append(lot)
	_town.show_town(_lots, 0, 0)
	_show = HouseEndShow.new()
	_town.add_child(_show)
	_show.setup(_town, _lots, [1] as Array[int])
