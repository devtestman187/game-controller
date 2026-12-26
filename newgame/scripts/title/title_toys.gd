## The four toys on the towers: they breathe and look around, one of them waves, and the winner cheers.
extends Node3D

const Kit := preload("res://scripts/speed_kit.gd")
const Toy := preload("res://scripts/town/town_toy.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const Step := preload("res://scripts/town/town_step.gd")
const Plants := preload("res://scripts/town/town_plants.gd")
const TitleActs := preload("res://scripts/title/title_acts.gd")

const BREATH_HIGH := 0.06
const LOOK_AROUND := 0.14
const HOP_HIGH := 0.55

var _kit := Kit.new()
var _maker := Toy.new(_kit)
var _looks: Array[PlayerLook] = []
var _winner := 0
var _waver := 1
var _standing: Array[Node3D] = []
var _cheering: Node3D


## Set before steps().
func configure(looks: Array[PlayerLook], winner: int, waver: int) -> void:
	_looks = looks
	_winner = winner
	_waver = waver


func steps() -> Array[Step]:
	var out: Array[Step] = []
	for i in _looks.size():
		out.append_array(_maker.ready_steps(_looks[i], false, false))
		out.append(Step.new("toy", _stand.bind(i)))
	out.append_array(_maker.ready_steps(_looks[_winner], true, false))
	out.append(Step.new("cheering toy", _cheer_toy))
	return out


## Stands every toy at its spot and moves it as `acts` and the clock say.
func pose(acts: TitleActs, time_s: float, spots: Array[Vector3]) -> void:
	for i in _standing.size():
		var toy := _standing[i]
		toy.position = spots[i] + Vector3(0, absf(sin(time_s * 1.9 + i * 1.3)) * BREATH_HIGH, 0)
		toy.rotation.y = sin(time_s * 0.8 + i * 2.0) * LOOK_AROUND
		_pose_arm(toy, acts.wave if i == _waver else 0.0, time_s)
	var cheers := acts.cheer_s >= 0.0
	_standing[_winner].visible = not cheers
	_cheering.visible = cheers
	var hop := absf(sin(acts.cheer_s * 5.0)) * HOP_HIGH * acts.cheer if cheers else 0.0
	_cheering.position = spots[_winner] + Vector3(0, hop, 0)
	for side in 2:
		var arm := _cheering.get_node("ArmRight" if side == 0 else "ArmLeft") as Node3D
		arm.transform = Toy.arm_at(side, acts.cheer * (0.88 + 0.12 * sin(time_s * 10.0 + side * 2.0)), true)


func _pose_arm(toy: Node3D, wave: float, time_s: float) -> void:
	var arm := toy.get_node("ArmLeft") as Node3D
	var reach := Toy.arm_at(1, wave * 0.85, false)
	var swing := Basis(Vector3.BACK, sin(time_s * 9.0) * 0.35 * wave)
	arm.transform = Transform3D(swing * reach.basis, reach.origin)


func _stand(i: int) -> void:
	var toy := _maker.make(_looks[i])
	toy.name = "Toy%d" % i
	add_child(toy)
	_standing.append(toy)


func _cheer_toy() -> void:
	_cheering = _maker.make(_looks[_winner], true)
	_cheering.name = "Cheering"
	_cheering.visible = false
	add_child(_cheering)
