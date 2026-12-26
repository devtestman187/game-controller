## What a race needs that can be made before it starts: the town, then every car's two faces, its driver in each pose
## and their outlines. The cars are these players' picked looks and the computer cars' in the colors left, so all of it
## is known before the get-ready card; follow() takes up a new pick. step() makes one small piece, so that a picture
## that makes one stays short; what was made before is taken as it is.
## Made with `before_card`, it is for the pictures with no game on the screen: of the faces only the players' own.
## Made with `for_one`, it is for the card before the race for one: its cars' drivers in each pose, hats as that race
## wears them, and their outlines.
extends RefCounted

const Kit := preload("res://scripts/speed_kit.gd")
const PartyView := preload("res://scripts/race/race_party_view.gd")
const Face := preload("res://scripts/race/race_party_face.gd")
const DriverMesh := preload("res://scripts/race/race_driver_mesh.gd")
const CarLook := preload("res://scripts/race/race_car_look.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const Poses := preload("res://scripts/race/race_party_poses.gd")
const Scenery := preload("res://scripts/race/race_scenery.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const RallyTrack := preload("res://scripts/rally/rally_track.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const Limits := preload("res://scripts/limits.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")

var _town := Scenery.new(Kit.new(), RallyTrack.by_id(RaceSession.TRACK_ID))
var _jobs: Array[Callable] = []
## Builds the drivers. Held here: a job bound to it does not keep it alive.
var _drivers := DriverMesh.new(Kit.new(), [] as Array[CarLook])
var _before_card: bool
var _for_one: bool
## The players' looks last taken up, as party_looks.gd tells them.
var _heads := ""
var _animals := ""
var _faces := ""
## The color set of the looks last taken up.
var _set := 0
## The drivers and faces already queued, by color set, color and hat.
var _queued: Dictionary[String, bool] = {}


func _init(before_card := false, for_one := false, players: Array[Player] = []) -> void:
	_before_card = before_card
	_for_one = for_one
	_queue(players)


## Queues what these players' looks still need. Asked in every picture: nothing is built while the looks are the same.
func follow(players: Array[Player]) -> void:
	if _set != PlayerColors.active() or not Looks.says(_heads, players) \
			or not Looks.says_toys(_animals, _faces, players):
		_queue(players)


## The pieces still to do.
func left() -> int:
	return _town.pieces_left() + _jobs.size()


## One piece; nothing once all are done.
func step() -> void:
	if _town.pieces_left() > 0:
		_town.keep_piece()
	elif not _jobs.is_empty():
		var job: Callable = _jobs.pop_front()
		job.call()


func _queue(players: Array[Player]) -> void:
	_heads = Looks.heads(players)
	_animals = Looks.animals(players)
	_faces = Looks.faces(players)
	_set = PlayerColors.active()
	var looks := _looks_of(players)
	for i in looks.size():
		var look := looks[i]
		var key := "%d %d %s %s %s" % [_set, look.color, look.hat, look.animal, look.face]
		# The card paints every head; before it, only the players' own, which come first.
		if not _for_one and (not _before_card or i < players.size()) and not _queued.has("face " + key):
			_queued["face " + key] = true
			for happy: bool in [false, true]:
				_jobs.append(Face.paint.bind(look.ink(), look.drawn_hat(), happy))
		if not _queued.has(key):
			_queued[key] = true
			_queue_driver(look)


func _queue_driver(look: CarLook) -> void:
	_jobs.append(DriverMesh.keep_head.bind(look))
	for slot in DriverMesh.SLOTS:
		_jobs.append(_drivers.mesh_in.bind(look, slot))
	# After its driver's meshes, which they then only read: a piece each pose, then the car's own.
	for pose in Poses.POSES:
		_jobs.append(_outline.bind(look, pose))
	_jobs.append(_outlines.bind(look))


# The players' cars first, then a computer car for each car of a race they leave, as that race's picture shows them.
func _looks_of(players: Array[Player]) -> Array[CarLook]:
	var ids: Array[String] = []
	var racing: Array[RacePlayer] = []
	for i in players.size():
		ids.append("p%d" % i)
		var own: PlayerLook = players[i].look
		racing.append(RacePlayer.new(ids[i], own.color, own.hat, own.animal, own.face))
	for i in range(players.size(), Limits.RACE_CARS):
		ids.append("cpu%d" % i)
	var looks := Cars.looks_for(ids, racing)
	if _for_one:
		return looks
	var shown: Array[CarLook] = []
	for look in looks:
		shown.append(PartyView.look_of(look))
	return shown


static func _outline(look: CarLook, pose: Vector2i) -> void:
	Poses.keep_pose(DriverMesh.new(Kit.new(), [look] as Array[CarLook]), look.id, pose)


static func _outlines(look: CarLook) -> void:
	Poses.keep(DriverMesh.new(Kit.new(), [look] as Array[CarLook]), look.id)
