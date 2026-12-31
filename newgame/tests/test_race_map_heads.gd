## The small map after sketch A: a white road with a dark outline and no card, each car its player's animal head in the
## car's color, the own one larger and on top, and the start line.
extends "res://tests/case.gd"

const FakeRace := preload("res://tests/fake_race.gd")
const Hud := preload("res://scripts/race/race_hud.gd")
const Options := preload("res://scripts/race/race_options.gd")
const RacePlayer := preload("res://scripts/race/race_player.gd")
const RaceAhead := preload("res://scripts/party/screens/race_ahead.gd")
const Player := preload("res://scripts/party/party_player.gd")
const Cars := preload("res://scripts/race/race_cars.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const Steer := preload("res://scripts/rally/steer.gd")

## The least a face may be there (docs/kid-readability.md): 28 px on a phone, 4% of the height on tablet and TV.
const FLOORS: Dictionary[Vector2i, float] = {Vector2i(844, 390): 28.0, Vector2i(956, 440): 28.0,
	Vector2i(1280, 800): 32.0, Vector2i(1920, 1080): 43.2}
const NOTCH_PX := 47.0
const BAR_PX := 21.0


static func _safe(screen: Vector2i) -> Rect2:
	return Rect2(NOTCH_PX, 0, screen.x - 2.0 * NOTCH_PX, screen.y - BAR_PX)


func _race(track_id := "loop_b") -> FakeRace:
	var options := Options.new()
	options.track_id = track_id
	var lone: Array[RacePlayer] = [RacePlayer.new("s3", 2, "", "frog", "wink")]
	var race := FakeRace.new(options, 1, lone)
	race.order = []
	race.order.assign(race.sim.cars.keys())
	return race


func _hud(race: FakeRace, screen: Vector2i) -> Hud:
	var hud := Hud.new()
	hud.add_child(Camera3D.new())
	await mount(hud, screen)
	hud.lay_out(_safe(screen))
	hud.map.player_id = race.players[0].id
	hud.refresh(race, Steer.Kind.NONE, 0.0)
	await settle()
	return hud


func test_each_car_is_its_players_head_in_its_color() -> void:
	HeadPicture.forget()
	var race := _race()
	var hud: Hud = await _hud(race, Vector2i(844, 390))
	var ids: Array[String] = []
	ids.assign(race.sim.cars.keys())
	var looks := Cars.looks_for(ids, race.players)
	var own_seen := false
	for look in looks:
		var want := HeadPicture.paint(look.ink(), HeadLook.new(look.animal, look.face, look.hat))
		eq(hud.map.head_of(look.id), want, "head of %s" % look.id)
		own_seen = own_seen or (look.id == "s3" and look.animal == "frog")
	check(own_seen, "the player's frog is one of them")
	unmount()


func test_the_own_head_is_larger_and_on_top_and_all_meet_the_floor() -> void:
	for screen: Vector2i in FLOORS:
		var race := _race()
		race.order = ["cpu1", "s3", "cpu2", "cpu3"]
		var hud: Hud = await _hud(race, screen)
		for id in race.order:
			check(hud.map.dot_radius(id) * 2.0 >= FLOORS[screen] - 0.01,
				"head of %s is %s px at %s" % [id, hud.map.dot_radius(id) * 2.0, screen])
		check(hud.map.dot_radius("s3") >= hud.map.dot_radius("cpu1") * 1.25, "own larger at %s" % screen)
		eq(hud.map.draw_order(), ["cpu3", "cpu2", "cpu1", "s3"] as Array[String], "own on top at %s" % screen)
		unmount()


func test_the_start_line_crosses_the_road_at_the_start() -> void:
	var race := _race()
	var hud: Hud = await _hud(race, Vector2i(1280, 800))
	var line := hud.map.start_line()
	eq(line.size(), 2, "two ends")
	var at := race.sim.track.point_at(0.0)
	var way := race.sim.track.tangent_at(0.0)
	var middle: Vector2 = (line[0] + line[1]) / 2.0
	check(middle.distance_to(hud.map.on_map(Vector2(at.x, at.y))) < 0.5, "at the start")
	check(absf((line[1] - line[0]).normalized().dot(Vector2(way.x, way.y))) < 0.01, "across the road")
	check(line[0].distance_to(line[1]) >= hud.map.road_px(), "as wide as the road")
	unmount()


func test_the_heads_of_the_race_for_one_are_painted_ahead() -> void:
	HeadPicture.forget()
	var player := Player.new()
	player.number = 1
	player.seat = 1
	player.look.color = 2
	player.look.animal = "frog"
	var players: Array[Player] = [player]
	var ahead := RaceAhead.new(false, true, players)
	while ahead.left() > 0:
		ahead.step()
	var ids: Array[String] = ["p0", "cpu1", "cpu2", "cpu3"]
	var racing: Array[RacePlayer] = [RacePlayer.new("p0", players[0].look.color, players[0].look.hat,
		players[0].look.animal, players[0].look.face)]
	for look in Cars.looks_for(ids, racing):
		check(HeadPicture.has(look.ink(), HeadLook.new(look.animal, look.face, look.hat)), "head of %s" % look.id)
