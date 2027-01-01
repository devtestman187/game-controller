## The ending's picture in the game. It has the model built during the round, draws what needs a first draw before the
## play, and from a finished picture on it owns the board: the reveal shows in the pieces' place until the board is
## left, on the end card too. The scene says when; shape_finale.gd times the ending and its skip.
extends Node

const Done := preload("res://scripts/shape/shape_done.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const Reveal := preload("res://scripts/shape/shape_reveal.gd")
const ModelJob := preload("res://scripts/shape/shape_model_job.gd")
const ToyModel := preload("res://scripts/shape/models/toy_model.gd")
const Fireworks := preload("res://scripts/shape/shape_fireworks.gd")
const Glow := preload("res://scripts/shape/shape_glow.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const DrawLog := preload("res://scripts/shape/shape_draw_log.gd")

## How far under the board's surface the warm-up lies: covered by the plate, and well inside the camera's reach.
const WARM_DEPTH := 5.0
## The choice page is drawn this many frames by itself before the first warm-up node joins it, so that a wait for a
## first draw cannot make the tap that opened the game look dead.
const PAGE_ALONE_FRAMES := 2

var job := ModelJob.new()
## The ending's picture, from the start of the ending until the board is left; else null.
var reveal: Reveal
## The warm-up nodes in the tree, drawn under the board on the choice page and during the count.
var warm: Array[Node3D] = []

## Warm-up nodes made and not yet in the tree. Nodes and no step queue (step_queue.gd): one that is never drawn has to be
## freed.
var _waiting: Array[Node3D] = []
## The process frame in which the choice page was opened; below 0 on every other screen.
var _chosen_at := -1
var _draws := DrawLog.new()

## The reveal's own clock, which runs on over the end card.
var _t_s := 0.0
var _view: View
var _screen_size: Vector2
var _layout: Layout
## A field point of the board that the screen shows; before the first round, the whole board's middle.
var _warm_at := Constants.BOARD.get_center()


## A new round: the last one's picture goes, and this puzzle's model is built beside the play.
func prepare(puzzle_id: String, warm_at: Vector2) -> void:
	_drop()
	_warm_at = warm_at
	job.start(puzzle_id)


## Waits for the model's task, when the round is left.
func join() -> void:
	job.join()


## True while the reveal shows in the flat pieces' place.
func owns_board() -> bool:
	return reveal != null


## Follows the flow's screen.
func show_screen(screen: Flow.Screen) -> void:
	if screen != Flow.Screen.ENDING and screen != Flow.Screen.END:
		_drop()
	_chosen_at = -1
	if screen == Flow.Screen.COUNT:
		_warm_up_all()
		_draws.mark("count")
		return
	_cool()
	if screen == Flow.Screen.CHOOSE:
		_chosen_at = Engine.get_process_frames()
		_draws.mark("choice")


## On the choice page, one more warm-up node a frame once the page has been drawn by itself.
func _process(_delta: float) -> void:
	_draws.tick()
	if _chosen_at >= 0 and Engine.get_process_frames() >= _chosen_at + PAGE_ALONE_FRAMES:
		if warm.is_empty() and _waiting.is_empty():
			_make_warm_up()
		if not _waiting.is_empty():
			_add_warm_up()


## A model that is not built by now is not waited for: the thick pieces do the ending.
func begin(done: Done, puzzle: Puzzle, view: View) -> void:
	# A reveal still here holds the dusk; the new one must find the day's light.
	_drop()
	_view = view
	_t_s = 0.0
	reveal = Reveal.new()
	add_child(reveal)
	reveal.setup(done, puzzle, view.pieces[0].mesh.surface_get_material(0))
	reveal.add_model(job.data_for_reveal())
	reveal.take_over(view)
	# After take_over: the fireworks fit what the closer view shows too.
	reveal.frame(_screen_size, _layout)
	for piece in view.pieces:
		piece.visible = false
	reveal.pose(0.0)


## The screen's size and layout, now and after every change.
func frame(screen_size: Vector2, layout: Layout) -> void:
	_screen_size = screen_size
	_layout = layout
	if reveal != null:
		reveal.frame(screen_size, layout)


## One picture. A stall counts as one short step, as in the ending's own time.
func step(dt_s: float) -> void:
	if reveal == null:
		return
	_t_s += clampf(dt_s, 0.0, Constants.MAX_STEP_S)
	reveal.pose(_t_s)


## The card has come: from here the picture shows its end.
func skip() -> void:
	if reveal != null:
		reveal.skip(_t_s)


func _exit_tree() -> void:
	_drop()
	_cool()
	join()


## Takes the reveal away, and gives back the day's light, the board's lines and the flat pieces.
func _drop() -> void:
	if reveal == null:
		return
	reveal.leave()
	reveal.visible = false
	reveal.queue_free()
	reveal = null
	for piece in _view.pieces:
		if is_instance_valid(piece):
			piece.visible = true


## A first draw can wait for the graphics card to get ready for a kind of mesh, on a new install for much longer. So
## one of each kind is drawn under the choice page, and again under the board in the count, which takes whatever is
## still missing at once.
func _warm_up_all() -> void:
	if warm.is_empty() and _waiting.is_empty():
		_make_warm_up()
	while not _waiting.is_empty():
		_add_warm_up()
	# Placed again each time: the count's board is this round's.
	for node in warm:
		node.position = View.world_at(_warm_at, -WARM_DEPTH)


func _make_warm_up() -> void:
	_waiting = [ToyModel.warm_up_node(), Fireworks.warm_up_node(), Glow.warm_up_node()]
	_waiting.append_array(Marks.warm_up_nodes())
	# The fireworks' stage is flat on the board, as in the reveal.
	_waiting[1].rotation.x = -PI / 2.0


func _add_warm_up() -> void:
	var node: Node3D = _waiting.pop_front()
	node.position = View.world_at(_warm_at, -WARM_DEPTH)
	add_child(node)
	warm.append(node)
	_draws.mark(node.name)


## Frees every warm-up node, in the tree or waiting. Those in the tree leave it at once, so that new ones can take
## their names in the same frame.
func _cool() -> void:
	for node in warm:
		remove_child(node)
		node.queue_free()
	for node in _waiting:
		node.free()
	warm.clear()
	_waiting.clear()
