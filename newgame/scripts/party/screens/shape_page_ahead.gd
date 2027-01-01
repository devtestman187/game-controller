## The big screen's picture of a Shape Race, built in small steps, one a picture: the boards, pieces, signs and hands
## (shape_big_view.gd) and the celebration's node, whose first draws it warms. Before there is a match it builds for a
## match of the same picture, sides and looks, laid as the real one will be. A new plan of the game starts it over. Its
## nodes are its owner's to free: drop() must be called when it is let go.
extends RefCounted

const BigView := preload("res://scripts/shape/shape_big_view.gd")
const Big := preload("res://scripts/shape/shape_big_layout.gd")
const Match := preload("res://scripts/shape/shape_match.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const BoardNode := preload("res://scripts/shape/shape_board_node.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Celebration := preload("res://scripts/shape/shape_celebration.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Stage := preload("res://scripts/party/screens/shape_page_stage.gd")
const LooksStamp := preload("res://scripts/party/screens/looks_stamp.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const HostPage := preload("res://scripts/party/screens/host_page.gd")

## Null until its step has run.
var view: BigView
var celebration: Celebration
## What the celebration stands on; never in the tree.
var stage: Stage
## The layout while the game has none, and so where the words stand; made with the view.
var nominal: Big

var _steps: Array[Step] = []
var _built := false
var _puzzle: Puzzle
var _match: Match
## What it was begun for: the puzzle ("" for nothing), the game's plan, the players' looks and sides, and the screen.
var _id := ""
var _plan := 0
var _worn := LooksStamp.new()
var _sides := PackedInt32Array()
var _size := Vector2.ZERO
var _safe := Rect2()
var _phone := false


## Asked in every picture: starts over when the game's plan, the sides or a look changed, else runs one step.
func follow(host: HostPage) -> void:
	var shape := host.party_host.shape
	var id := shape.planned_puzzle() if shape.game_match == null else shape.game_match.boards[0].puzzle.id
	if id == "":
		drop()
		return
	if not _still_for(host, id):
		drop()
		_take(host, id)
		_begin(host)
	step()


# Whether what is built, or being built, is for what the host has now. Compared in place: it is asked in every picture
# of the game, and builds nothing while nothing changed.
func _still_for(host: HostPage, id: String) -> bool:
	var shape := host.party_host.shape
	var players := host.party_host.party.players
	if _id != id or _plan != shape.plans_made or _size != shape.view or _safe != shape.safe \
			or _phone != shape.phone or not _worn.says(players) or _sides.size() != players.size():
		return false
	var told := _sides_told(host)
	for i in _sides.size():
		if _sides[i] != _side_of(host, i, told):
			return false
	return true


func _take(host: HostPage, id: String) -> void:
	var shape := host.party_host.shape
	var players := host.party_host.party.players
	_id = id
	_plan = shape.plans_made
	_size = shape.view
	_safe = shape.safe
	_phone = shape.phone
	_worn.take(players)
	var told := _sides_told(host)
	_sides.resize(players.size())
	for i in _sides.size():
		_sides[i] = _side_of(host, i, told)


## One step; nothing once all are done.
func step() -> void:
	if not _steps.is_empty():
		var next: Step = _steps.pop_front()
		next.run.call()
		if view != null and not _built:
			_hide()


## The steps still to run, as far as they are known.
func left() -> int:
	return _steps.size()


## Whether the picture can show a match.
func built() -> bool:
	return _built


## Shows the pieces, as the match is there.
func show_pieces() -> void:
	for node in view.boards:
		for piece in node.pieces:
			piece.visible = true


## Frees everything that was built, in the tree or not.
func drop() -> void:
	_steps.clear()
	_id = ""
	_built = false
	if is_instance_valid(celebration):
		# Out of the tree it never hears that it leaves, so its worker task is joined here.
		celebration.join()
		_free(celebration)
	if is_instance_valid(view):
		view.visible = false
		_free(view)
	# After the celebration, which still reaches for it as it leaves the tree: both wait for the frame's end then.
	if is_instance_valid(stage):
		stage.queue_free()
	stage = null
	celebration = null
	view = null
	_match = null
	_puzzle = null


static func _free(node: Node) -> void:
	if node.is_inside_tree():
		node.queue_free()
	else:
		node.free()


# Whether the party has sides to tell: one for each player, and both with somebody.
static func _sides_told(host: HostPage) -> bool:
	var party := host.party_host.party
	return party.sides.size() == party.players.size() and party.sides.has(0) and party.sides.has(1)


# A player's side as the match has it or will have it: the party's (`told`), or one and one while it has none to tell.
static func _side_of(host: HostPage, at: int, told: bool) -> int:
	var shape := host.party_host.shape
	var party := host.party_host.party
	if shape.game_match != null:
		return shape.game_match.boards.find(shape.game_match.board_of(at))
	if shape.one_team or party.players.size() < 2:
		return 0
	return party.sides[at] if told else at % 2


func _begin(host: HostPage) -> void:
	var shape := host.party_host.shape
	var id := _id
	var sides := _sides.duplicate()
	var looks: Array[PlayerLook] = []
	for player in host.party_host.party.players:
		looks.append(player.look)
	_match = shape.game_match
	_steps = [
		Step.new("puzzle", func() -> void: _puzzle = shape.loader.load_puzzle(id)),
		Step.new("room", func() -> void: nominal = Big.of(_puzzle, shape.view, shape.safe,
			2 if sides.has(1) else 1, shape.phone)),
		Step.new("match", func() -> void: _make_match(sides)),
		Step.new("view", func() -> void: _plan_view(looks))]


# The seed only turns the pieces in their cells, which show_match() takes from the real match.
func _make_match(sides: PackedInt32Array) -> void:
	if _match == null:
		_match = Match.new(_puzzle, 0, sides, null, nominal.frames)


func _plan_view(looks: Array[PlayerLook]) -> void:
	view = BigView.new()
	_steps = view.plan(_match, nominal, _size, looks)
	_steps.append(Step.new("celebration", _make_celebration))
	_steps.append(Step.new("stage", func() -> void: stage = Stage.new()))
	_steps.append(Step.new("built", func() -> void: _built = true))
	# After "built": the page does not wait for the model, which the celebration only needs at the end.
	_steps.append(Step.new("model", _make_model))


# The winner's model as a mesh, once its worker has loaded it; until then this step comes round again.
func _make_model() -> void:
	var data := celebration.job.ready_data()
	if data != null:
		data.mesh()
	elif celebration.job.working():
		_steps.append(Step.new("model", _make_model))


# Nothing is shown before a match is there but the plates.
func _hide() -> void:
	for node in view.boards:
		for piece in node.pieces:
			piece.visible = false
	for hand in view.hands:
		hand.visible = false


func _make_celebration() -> void:
	celebration = Celebration.new()
	celebration.prepare(_puzzle.id, Vector2.ZERO)
