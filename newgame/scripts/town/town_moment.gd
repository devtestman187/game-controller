## The moment after a game, as a function of one number, the time in seconds (0 to TOTAL_S): the camera goes to the
## winners' lots, older rewards move up, the new one drops in, the toy cheers while the points count, and the camera
## goes back. pose() is right after any other pose(); finish() leaves the town as if there had been no moment.
##
## Use: the town stands (or is being prepared) with the lots as they are after the game; run steps() after the view's
## own steps, then call pose(0) before it is seen, pose(t) each picture, and finish() at the end or to cut it short.
extends RefCounted

const Layout := preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Win := preload("res://scripts/town/town_moment_win.gd")
const Span := preload("res://scripts/town/town_moment_time.gd")
const LotShow := preload("res://scripts/town/town_moment_lot.gd")
const SignShow := preload("res://scripts/town/town_moment_signs.gd")
const Headline := preload("res://scripts/town/town_moment_headline.gd")

const GLIDE_S := Span.GLIDE_S
const SHIFT_S := Span.SHIFT_S
const DROP_S := Span.DROP_S
const CHEER_S := Span.CHEER_S
const HOLD_S := Span.HOLD_S
const BACK_S := Span.BACK_S
const TOTAL_S := Span.TOTAL_S

var _view: View
var _layout: Layout
var _winners: Array[int] = []
var _shows: Array[LotShow] = []
var _signs: SignShow
var _words := Headline.new()
var _lots: Array[ViewLot] = []
## The toys' crowns, by lot; null for a free lot.
var _crowns: Array[Node3D] = []
var _whole := Transform3D.IDENTITY
var _close := Transform3D.IDENTITY
## What is kept free above (x) and below (y), as the view was told.
var _kept := Vector2.ZERO
var _over := false


func _init(view: View, lots: Array[ViewLot], wins: Array[Win], above_px: float, below_px: float) -> void:
	_view = view
	_lots = lots
	_layout = Layout.new(lots.size())
	_kept = Vector2(above_px, below_px)
	for win in wins:
		_winners.append(win.lot)
		_shows.append(LotShow.new(view, lots[win.lot], win, _layout))


## What must be built and read before the first pose. Once it is over they do nothing, and if the queue throws one out
## before it ran, the moment ends as by finish(): it is never left half built and silent.
func steps() -> Array[Step]:
	var out: Array[Step] = []
	for show in _shows:
		out.append_array(show.steps())
	out.append(Step.new("moment", _take_places))
	for step in out:
		# A Callable does not hold its object; the bound self does, so a step can run after its page let the moment go.
		step.run = _unless_over.bind(step.run, self)
		step.dropped = finish
	return out


func _unless_over(run: Callable, _keeps: RefCounted) -> void:
	if not _over:
		run.call()


func _take_places() -> void:
	var screen := _view.get_viewport().get_visible_rect().size
	_whole = _view.camera.transform
	_close = _layout.camera(screen, _kept.x, _kept.y, _winners)
	for show in _shows:
		show.fit_drop(_close)
	_signs = SignShow.new(_view.signs, _layout, _view.camera)
	for i in _layout.count:
		_crowns.append(_view.get_node_or_null("Built/Lot%d/Toy/Crown" % i) as Node3D)
	_place_words()


# The words are placed for what is seen from close up, so the camera stands there while they are.
func _place_words() -> void:
	_view.camera.transform = _close
	_signs.follow(_view.camera)
	_words.place(_view, _shows, _winners, _lots, _kept)
	_view.camera.transform = _whole
	_signs.follow(_view.camera)


## The town at `time_s`. Nothing before the steps have run, or after finish().
func pose(time_s: float) -> void:
	if _over or _signs == null:
		return
	var near := Span.eased(time_s, 0.0, GLIDE_S) - Span.eased(time_s, Span.BACK_AT_S, BACK_S)
	_view.camera.transform = Transform3D(_whole.basis, _whole.origin.lerp(_close.origin, near))
	_signs.follow(_view.camera)
	for show in _shows:
		show.pose(time_s)
	_pose_crowns(time_s)
	_words.pose(time_s)
	_view.ahead.set_moving(time_s > 0.0 and time_s < TOTAL_S)


## Who wears a crown: while it runs, whoever leads by the points on the cards, above 0; at its end, as the lots say.
func _pose_crowns(time_s: float) -> void:
	var shown: Array[int] = []
	for i in _crowns.size():
		shown.append(0 if _lots[i].free else _lots[i].points)
	for k in _shows.size():
		shown[_winners[k]] = _shows[k].shown_points(time_s)
	var most: int = shown.max()
	for i in _crowns.size():
		if _crowns[i] != null:
			_crowns[i].visible = _lots[i].leads if time_s >= TOTAL_S else most > 0 and shown[i] == most


## Whether it has ended: nothing moves it any more.
func is_over() -> bool:
	return _over


## Ends it at once, at any time: the town stands as after the game.
func finish() -> void:
	if _over:
		return
	# Before its last step nothing on the standing town has been moved; pose() does nothing then.
	pose(TOTAL_S)
	for show in _shows:
		show.drop_extras()
	_words.drop()
	_over = true
