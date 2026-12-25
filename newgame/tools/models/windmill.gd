## The builder of the finished windmill of Shape Race, a carved toy. tools/build_model.gd saves what build() gives as
## data/shape/models/windmill.res, which is what the game loads; this file is not in the app.
extends RefCounted

const ModelData := preload("res://scripts/shape/models/model_data.gd")
const Mesher := preload("res://tools/models/kit/block_mesher.gd")
const Plan := preload("res://tools/models/windmill/windmill_plan.gd")
const Tower := preload("res://tools/models/windmill/windmill_tower.gd")
const Walls := preload("res://tools/models/windmill/windmill_walls.gd")
const Door := preload("res://tools/models/windmill/windmill_door.gd")
const Roof := preload("res://tools/models/windmill/windmill_roof.gd")
const Sails := preload("res://tools/models/windmill/windmill_sails.gd")
const Garden := preload("res://tools/models/windmill/windmill_garden.gd")

## The stones' and shingles' unevenness comes from this seed, so that every windmill is the same.
const DICE_SEED := 11
## The stand holds the model under its tower (x = -2 on the stage), a little above the board's middle so that the base
## and the trophy's flag both stay on a phone's screen.
const PIVOT := Vector3(-2.0, 2.6, 0.0)
## The picture's lower edge, the top of the model's round base, as the stand sees it.
const GROUND := -28.0
## Per part, in the order of Plan.PARTS: the height of its piece's back and how thick it gets, a little less than the
## model's part. The base has no piece.
const BACK_THICK: Array[Vector2] = [Vector2(-8, 16), Vector2(-7, 15.6), Vector2(3, 6.6), Vector2(3, 6.8), Vector2(3, 7),
	Vector2(3, 7.2), Vector2(4, 9), Vector2(2, 8.4), Vector2(-4, 8), Vector2(-2, 11), Vector2(-2, 11.4), Vector2.ZERO]
## Half the width of the box around the toy at every angle of the sails, and its height.
const REACH := 40.0
const HEIGHT := 76.0
## The sails start softly and then turn slowly on; by itself one whole turn takes SAIL_TURN_S.
const SAIL_DEG_PER_S := 27.0
const SAIL_TURN_S := 12.0
## The windows and the sails' cloth: the light in them by day and at dusk, as in the sketch.
const WINDOW_DAY := 0.35
const WINDOW_DUSK := 1.0
const CLOTH_DAY := 0.35
const CLOTH_DUSK := 0.12


static func build() -> ModelData:
	var out := ModelData.new()
	out.arrays = _mesh_arrays()
	var corners: PackedInt32Array = out.arrays[Mesh.ARRAY_INDEX]
	out.triangles = int(corners.size() / 3.0)
	for id in Plan.PARTS:
		out.parts.append(id)
		out.middles.append(Plan.PARTS[id])
	out.back_thick = PackedVector2Array(BACK_THICK)
	out.pivot = PIVOT
	out.ground = GROUND
	out.base_height = Plan.BASE_HEIGHT
	out.bounds = AABB(Vector3(-REACH, -Plan.BASE_HEIGHT, -REACH), Vector3(REACH * 2.0, HEIGHT, REACH * 2.0))
	_set_motion_and_light(out)
	return out


static func _set_motion_and_light(out: ModelData) -> void:
	for part: int in [Plan.SAIL_UP, Plan.SAIL_DOWN, Plan.SAIL_RIGHT, Plan.SAIL_LEFT, Plan.HUB_PART]:
		out.spin_parts |= 1 << part
	out.hub = Plan.HUB
	out.axle = Vector3.BACK.rotated(Vector3.RIGHT, deg_to_rad(-Plan.LEAN_DEG))
	out.spin_deg_per_s = SAIL_DEG_PER_S
	out.spin_turn_s = SAIL_TURN_S
	out.window_day = WINDOW_DAY
	out.window_dusk = WINDOW_DUSK
	out.cloth_day = CLOTH_DAY
	out.cloth_dusk = CLOTH_DUSK


static func _mesh_arrays() -> Array:
	var m := Mesher.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = DICE_SEED
	Tower.stones(m, dice)
	Tower.balcony(m)
	Walls.upper_walls(m)
	Roof.roof(m, dice)
	Sails.sails(m)
	Sails.hub(m)
	Door.door(m)
	Garden.sun(m)
	Garden.meadow_left(m)
	Garden.meadow_right(m)
	Garden.base(m)
	Roof.flag(m)
	return m.arrays(_shade)


## The baked soft shade: darker where the standing parts meet, and toward the hub on the sails.
static func _shade(at: Vector3, normal: Vector3, of: int) -> float:
	match of:
		Plan.TOWER:
			if at.y <= Plan.STONE_TOP:
				return lerpf(0.74, 1.0, smoothstep(0.4, 5.0, at.y)) * lerpf(1.0, 0.74, smoothstep(11.0, 15.4, at.y))
			return lerpf(1.0, 0.7, smoothstep(23.0, 28.0, at.y))
		Plan.SAIL_UP, Plan.SAIL_DOWN, Plan.SAIL_RIGHT, Plan.SAIL_LEFT:
			return lerpf(0.78, 1.0, smoothstep(6.0, 10.5, at.distance_to(Plan.HUB)))
		Plan.MEADOW_LEFT, Plan.MEADOW_RIGHT:
			return lerpf(0.78, 1.0, smoothstep(0.3, 4.0, at.y))
		Plan.DOOR:
			return lerpf(0.84, 1.0, smoothstep(0.4, 5.0, at.y))
		Plan.EXTRA:
			if normal.y > 0.7 and at.y > 0.3 and at.y < 0.6:
				return lerpf(0.66, 1.0, smoothstep(9.0, 20.0, Vector2(at.x, at.z).length()))
	return 1.0
