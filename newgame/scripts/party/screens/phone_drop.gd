## The winner's newest reward falling onto this phone's own lot while the toy cheers: the town moment's own drop and
## cheer, on its times, counted from the message that began the reward. The camera stays where the lot is framed.
extends RefCounted

const Layout := preload("res://scripts/town/town_layout.gd")
const Step := preload("res://scripts/town/town_step.gd")
const View := preload("res://scripts/town/town_view.gd")
const ViewLot := preload("res://scripts/town/town_view_lot.gd")
const Win := preload("res://scripts/town/town_moment_win.gd")
const Span := preload("res://scripts/town/town_moment_time.gd")
const LotShow := preload("res://scripts/town/town_moment_lot.gd")

## Once the cheer is over nothing on the lot moves any more.
const END_S := Span.CHEER_AT_S + Span.CHEER_S

var time_s := 0.0

var _show: LotShow
## Whether the show's steps have all run, so that it can be posed.
var _posing := false


## To be run after the view's own steps for this one lot. Whatever an earlier list built of the drop is freed first.
func steps(view: View, lot: ViewLot) -> Array[Step]:
	close()
	_show = LotShow.new(view, lot, Win.new(0, lot.points), Layout.new(1))
	var out := _show.steps()
	out.append(Step.new("drop", _begin.bind(view)))
	return out


func is_over() -> bool:
	return time_s >= END_S


## Moves the time on and shows the lot as it is then; before the steps have run only the time moves.
func advance(delta_s: float) -> void:
	time_s = minf(time_s + delta_s, END_S)
	if _posing:
		_show.pose(time_s)


## Leaves the lot as after the drop, with nothing of it left over.
func close() -> void:
	if _show == null:
		return
	if _posing:
		_show.pose(END_S)
	_show.drop_extras()
	_show = null
	_posing = false


func _begin(view: View) -> void:
	_show.fit_drop(view.camera.transform)
	_posing = true
	_show.pose(time_s)
