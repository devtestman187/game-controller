## The big screen's party race built before its page is up, on the get-ready card, in short steps, one a picture: the
## track with what stands on it, the cars of these players and the computer's, and the overlay. The race's session is
## there only once the game starts, so it is built for a stand-in with the same players: who starts where is read from
## the real one. A player who comes, goes or changes their look starts it over. Its nodes are its owner's to free:
## drop() must be called when it is let go.
extends RefCounted

const PartyView := preload("res://scripts/race/race_party_view.gd")
const Hud := preload("res://scripts/race/race_party_hud.gd")
const PartyPicture := preload("res://scripts/race/race_party_picture.gd")
const RaceSession := preload("res://scripts/race/race_session.gd")
const Options := preload("res://scripts/race/race_options.gd")
const HostRace := preload("res://scripts/join/host_race.gd")
const Message := preload("res://scripts/join/message.gd")
const PartyRally := preload("res://scripts/party/party_rally.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Looks := preload("res://scripts/party/party_looks.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const FirstDraw := preload("res://scripts/race/race_dirt_first_draw.gd")
const PodiumAhead := preload("res://scripts/race/race_podium_ahead.gd")

## Whether the dirt's first draw was made, once for all races: its shapes are kept, and so what the driver made for them.
static var warmed := false

## The Rally's ending, built after the race; null until its step has run, and once taken over.
var podium: PodiumAhead
## Null until its step has run, and once handed over.
var view: PartyView
var hud: Hud

## The overlay is laid out in the tree, unseen, under the shell.
var _holder: Control
var _steps: Array[Callable] = []
## Null until its step has run; the ending is built for it too.
var _stand_in: RaceSession
## The players last taken up, as party_looks.gd tells them, their seats and the color set.
var _heads := ""
var _animals := ""
var _faces := ""
var _seats := PackedInt32Array()
var _set := -1


## Asked in every picture: starts over when the players changed, else runs one step.
func follow(shell: Control, players: Array[Player], area: Rect2) -> void:
	if _set != PlayerColors.active() or not Looks.says(_heads, players) \
			or not Looks.says_toys(_animals, _faces, players) or not _seated(players):
		drop()
		_begin(shell, players, area)
	step()


## One step; nothing once all are done.
func step() -> void:
	if view != null and view.left() > 0:
		view.step()
	elif not _steps.is_empty():
		var next: Callable = _steps.pop_front()
		next.call()
	else:
		_step_podium()


## The ending comes after the race, so that the race never waits for it: left() does not count it.
func _step_podium() -> void:
	if podium != null:
		podium.step()
	elif view != null and _stand_in != null:
		podium = PodiumAhead.new(null, view, _stand_in, PodiumAhead.FOV)


## The ending as far as it is built, now the caller's to free.
func take_podium() -> PodiumAhead:
	var out := podium
	podium = null
	return out


## The steps still to run, as far as they are known.
func left() -> int:
	return _steps.size() + (0 if view == null else view.left())


## Gives the picture what is built, before it opens: it builds what is missing, and owns both from here on.
func hand_over(picture: PartyPicture) -> void:
	if hud != null and _holder != null and hud.get_parent() == _holder:
		_holder.remove_child(hud)
	picture.take(view, hud)
	view = null
	hud = null
	drop()


## Frees what was built and not handed over.
func drop() -> void:
	_steps.clear()
	_stand_in = null
	_set = -1
	if podium != null:
		podium.drop()
	podium = null
	# Never in the tree: nothing else would free it.
	if is_instance_valid(view):
		view.free()
	view = null
	if is_instance_valid(hud) and hud.get_parent() == null:
		hud.free()
	hud = null
	if is_instance_valid(_holder):
		_holder.queue_free()
	_holder = null


func _seated(players: Array[Player]) -> bool:
	if players.size() != _seats.size():
		return false
	for i in players.size():
		if players[i].seat != _seats[i]:
			return false
	return true


func _begin(shell: Control, players: Array[Player], area: Rect2) -> void:
	_heads = Looks.heads(players)
	_animals = Looks.animals(players)
	_faces = Looks.faces(players)
	_set = PlayerColors.active()
	_seats.clear()
	for player in players:
		_seats.append(player.seat)
	_steps = [_make_view, _make_stand_in.bind(players.duplicate()), _plan, _make_hud, _put_up.bind(shell),
		_queue_lay_out.bind(area), _faces_up, _count_up, _fill, _draw_dirt_once]


func _make_view() -> void:
	view = PartyView.new(false)


func _make_stand_in(players: Array[Player]) -> void:
	_stand_in = _session_of(players)


func _plan() -> void:
	if _stand_in != null:
		view.plan(_stand_in)


func _make_hud() -> void:
	hud = Hud.new()
	hud.places_card = false


# The overlay's own pieces come next.
func _queue_lay_out(area: Rect2) -> void:
	var pieces := hud.lay_out_steps(area)
	pieces.append_array(_steps)
	_steps = pieces


# The race as the party starts it, so that the cars have the ids, seats and looks the real one will give them. No phone
# hears of it.
static func _session_of(players: Array[Player]) -> RaceSession:
	var race := HostRace.new(func(_seat: int, _message: Message) -> bool: return false)
	PartyRally.new().start(race, Options.new(), 0, players)
	return race.session


func _put_up(shell: Control) -> void:
	_holder = Control.new()
	_holder.visible = false
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_child(_holder)
	_holder.add_child(hud)


# The faces are painted and the words shaped once, so that the page's first picture only looks them up.
func _faces_up() -> void:
	if _stand_in != null:
		hud.take_up(_stand_in)


func _count_up() -> void:
	if _stand_in != null:
		hud.count_up(_stand_in)


func _fill() -> void:
	if _stand_in != null:
		hud.refresh(_stand_in, 0.0)


# Under the holder, which shows on no screen; its own steps come next.
func _draw_dirt_once() -> void:
	if warmed:
		return
	var first := FirstDraw.new()
	_holder.add_child(first)
	var pieces := first.steps()
	pieces.append(func() -> void: warmed = true)
	pieces.append_array(_steps)
	_steps = pieces
