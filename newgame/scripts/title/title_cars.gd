## A stand-in for the title's cars, with the real file's names: it is dropped when the two branches are joined. A
## road and four blocks with a head on them, so that the street has something to fit its camera and pictures to.
extends Node3D

const Models := preload("res://scripts/models.gd")
const Kit := preload("res://scripts/speed_kit.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const Step := preload("res://scripts/town/town_step.gd")

## How long the pack is seen after it set off.
const LASTS_S := 3.5
## The road's far and near edge (z).
const ROAD := Vector2(7.6, 16.8)
## The road lies this far under the towers' ground.
const ROAD_Y := -2.5
const HIGH := 2.6
## Each car: its start along x, its lane's z and its color number.
const PACK: Array[Vector3] = [Vector3(-19, 14.0, 5), Vector3(-23.5, 10.8, 6), Vector3(-29, 14.0, 7),
	Vector3(-35, 10.8, 4)]
const SPEED := 16.0

var _kit := Kit.new()
var _cars: Array[Node3D] = []


func steps() -> Array[Step]:
	var out: Array[Step] = [Step.new("road", _road)]
	for data in PACK:
		out.append(Step.new("car", _car.bind(data)))
	return out


func pose(race_s: float) -> void:
	for i in _cars.size():
		var x := PACK[i].x + SPEED * race_s
		_cars[i].visible = race_s >= 0.0 and race_s <= LASTS_S
		_cars[i].position = Vector3(x, ROAD_Y, PACK[i].y)


func top_y() -> float:
	return ROAD_Y + HIGH


func _road() -> void:
	var m := Models.Mesher.new()
	var y := ROAD_Y
	m.quad([Vector3(-90, y, ROAD.x), Vector3(90, y, ROAD.x), Vector3(90, y, ROAD.y), Vector3(-90, y, ROAD.y)],
		Kit.ROAD)
	for i in 60:
		var color := Color("#e8574a") if i % 2 == 0 else Kit.WHITE
		var x := -60.0 + i * 2.0
		for edge: float in [ROAD.x, ROAD.y]:
			m.quad([Vector3(x, y + 0.04, edge - 0.25), Vector3(x + 2.0, y + 0.04, edge - 0.25),
				Vector3(x + 2.0, y + 0.04, edge + 0.25), Vector3(x, y + 0.04, edge + 0.25)], color)
	_kit.instance(m.mesh(_kit.material), "Road", false, self)


func _car(data: Vector3) -> void:
	var m := Models.Mesher.new()
	var color := PlayerColors.of(int(data.z))
	m.box(Vector3(0, 0.7, 0), Vector3(2.6, 0.8, 1.5), color)
	m.ball(Vector3(0, 1.85, 0), Vector3.ONE * 0.72, color.lightened(0.15), Vector2i(8, 5))
	for x: float in [-0.9, 0.9]:
		m.ball(Vector3(x, 0.38, 0.7), Vector3(0.38, 0.38, 0.2), Kit.INK, Vector2i(8, 4))
	var car := _kit.instance(m.mesh(_kit.material), "Car", false, self)
	car.visible = false
	_cars.append(car)
