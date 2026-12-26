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
var _key: Array = []
var _built := false
var _puzzle: Puzzle
var _match: Match
var _size := Vector2.ZERO


## Asked in every picture: starts over when the game's plan, the sides or a look changed, else runs one step.
func follow(host: HostPage) -> void:
	var shape := host.party_host.shape
	var id := shape.planned_puzzle() if shape.game_match == null else shape.game_match.boards[0].puzzle.id
	if id == "":
		drop()
		return
	var players := host.party_host.party.players
	var looks: Array[PlayerLook] = []
	for player in players:
		looks.append(player.look)
	var sides := _sides_of(host)
	var painted := looks.map(func(look: PlayerLook) -> String: return "%s %s" % [look.paint_key(), look.hat])
	var key: Array = [shape.plans_made, id, sides, painted, shape.view, shape.safe, shape.phone]
	if key != _key:
		drop()
		_key = key
		_size = shape.view
		_begin(host, id, sides, looks)
	step()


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
	_key = []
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


# By player, as the match will have them: the party's, or one and one while it has none to tell.
func _sides_of(host: HostPage) -> PackedInt32Array:
	var shape := host.party_host.shape
	var party := host.party_host.party
	var out := PackedInt32Array()
	out.resize(party.players.size())
	var game_match := shape.game_match
	if game_match != null:
		for i in out.size():
			out[i] = game_match.boards.find(game_match.board_of(i))
	elif not shape.one_team and out.size() > 1:
		if party.sides.size() == out.size() and party.sides.has(0) and party.sides.has(1):
			return party.sides.duplicate()
		for i in out.size():
			out[i] = i % 2
	return out


func _begin(host: HostPage, id: String, sides: PackedInt32Array, looks: Array[PlayerLook]) -> void:
	var shape := host.party_host.shape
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
