## The stand-in work of the speed scene: a 4 ms busy loop and one 300-byte message out and back each picture.
extends "res://tests/case.gd"

const Flags := preload("res://scripts/flags.gd")


func _stand_in() -> RefCounted:
	return load("res://scripts/stand_in.gd").new()


func _scene(args: Array = []) -> Node:
	var scene: Node = load("res://scenes/speed.tscn").instantiate()
	scene.set("flags", Flags.parse(PackedStringArray(args)))
	await mount(scene, Vector2i(1280, 800))
	scene.set_process(false)
	return scene


## The middle value of the wall time of several calls, in ms.
func _median_ms(work: Callable) -> float:
	var took: Array[float] = []
	for i in 9:
		var start := Time.get_ticks_usec()
		work.call()
		took.append((Time.get_ticks_usec() - start) / 1000.0)
	took.sort()
	return took[4]


func test_a_busy_loop_of_4_ms_takes_4_to_5_ms() -> void:
	var load_script: GDScript = load("res://scripts/stand_in.gd")
	var took := _median_ms(func() -> void: load_script.busy(4))
	check(took >= 4.0 and took <= 5.0, "busy(4) took %.3f ms" % took)


func test_a_message_is_300_bytes_and_decodes() -> void:
	var load_script: GDScript = load("res://scripts/stand_in.gd")
	var packet: PackedByteArray = load_script.encode(7, 123456)
	eq(packet.size(), 300, "bytes")
	eq(load_script.decode(packet), {"seq": 7, "sent_usec": 123456}, "decoded")
	eq(load_script.decode(packet.slice(0, 299)), {}, "a short packet is refused")


func test_every_message_goes_out_and_comes_back() -> void:
	var link := _stand_in()
	eq(link.open(), true, "loopback sockets")
	for i in 120:
		link.exchange()
		await tree.process_frame
	eq(link.sent, 120, "sent")
	check(link.received >= 115 and link.received <= 120, "received %d of 120" % link.received)
	eq(link.bytes_out, 120 * 300, "bytes out")
	eq(link.bytes_back, link.received * 300, "bytes back")
	check(link.trip_ms() > 0.0 and link.trip_ms() < 100.0, "trip %.3f ms" % link.trip_ms())
	link.close()


func test_each_picture_does_the_work_and_one_message_by_default() -> void:
	var scene := await _scene()
	var before: int = scene.stand_in.sent
	var took := _median_ms(func() -> void: scene._process(0.016))
	check(took >= 4.0, "a picture took %.3f ms, under the 4 ms of work" % took)
	eq(scene.stand_in.sent - before, 9, "messages for 9 pictures")
	check(absi(scene.stand_in.sent - scene.stand_in.received) <= 5,
		"sent %d received %d" % [scene.stand_in.sent, scene.stand_in.received])


func test_work_ms_0_turns_the_busy_loop_off() -> void:
	var scene := await _scene(["--work-ms=0"])
	var took := _median_ms(func() -> void: scene._process(0.016))
	check(took < 4.0, "a picture without work took %.3f ms" % took)
