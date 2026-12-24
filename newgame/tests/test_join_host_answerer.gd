## The host answers the finding question, over real UDP sockets on loopback.
extends "res://tests/join_net_case.gd"

const Answerer := preload("res://scripts/join/host_answerer.gd")

## Turns of 1 ms given to a packet that should not come.
const QUIET_TICKS := 20

var _sockets: Array[PacketPeerUDP] = []


func unmount() -> void:
	for socket in _sockets:
		socket.close()
	super()


func _phone() -> PacketPeerUDP:
	var phone := PacketPeerUDP.new()
	eq(phone.bind(0, LOOPBACK), OK, "phone bound")
	eq(phone.set_dest_address(LOOPBACK, server.port()), OK, "phone aimed")
	_sockets.append(phone)
	return phone


func _ask(phone: PacketPeerUDP, text := "TPQ1") -> void:
	eq(phone.put_packet(text.to_ascii_buffer()), OK, "asked")


func _quiet() -> void:
	for i in QUIET_TICKS:
		tick(TICK_MS)


func _replies(phone: PacketPeerUDP) -> Array[String]:
	var out: Array[String] = []
	while phone.get_available_packet_count() > 0:
		out.append(phone.get_packet().get_string_from_ascii())
	return out


## Headless on a PC, so the kind of device is "Computer".
func _answer() -> String:
	return '{"t":"tp-host","v":1,"port":%d,"name":"Computer"}' % server.port()


func _counts() -> Array[int]:
	var answerer := server.answerer
	return [answerer.questions_heard, answerer.answers_sent, answerer.answers_held]


func _udp_bind_error(port: int) -> Error:
	var probe := PacketPeerUDP.new()
	var error := probe.bind(port, LOOPBACK)
	probe.close()
	return error


func test_the_question_is_answered_from_the_hosts_port() -> void:
	start()
	eq(server.answerer.is_open(), true, "open while hosting")
	var phone := _phone()
	_ask(phone)
	check(until(func() -> bool: return phone.get_available_packet_count() > 0), "answer came")
	eq(phone.get_packet().get_string_from_ascii(), _answer(), "answer")
	eq(phone.get_packet_port(), server.port(), "sent from the host's port")
	eq(_counts(), [1, 1, 0] as Array[int], "heard, sent, held")


func test_wrong_bytes_get_nothing() -> void:
	start()
	var phone := _phone()
	for wrong: String in ["TPQ2", "TPQ11", "tpq1", "hello"]:
		_ask(phone, wrong)
	_quiet()
	eq(_replies(phone), [] as Array[String], "replies")
	eq(_counts(), [0, 0, 0] as Array[int], "heard, sent, held")


func test_only_a_private_sender_is_answered() -> void:
	start()
	var answerer := server.answerer
	var question := "TPQ1".to_ascii_buffer()
	eq(answerer.answer_for(question, "192.168.0.7", 0).get_string_from_ascii(), _answer(), "private")
	eq(answerer.answer_for(question, "203.0.113.5", 0).get_string_from_ascii(), "", "public")


func test_loopback_counts_only_for_a_host_bound_to_loopback() -> void:
	eq(Answerer.loopback_allowed("127.0.0.1"), true, "loopback")
	eq(Answerer.loopback_allowed("*"), false, "all interfaces")
	eq(Answerer.loopback_allowed("192.168.0.2"), false, "a private address")


func test_a_flood_from_one_sender_is_held_back() -> void:
	start()
	var phone := _phone()
	for i in 5:
		_ask(phone)
	check(until(func() -> bool: return server.answerer.questions_heard == 5), "all heard")
	_quiet()
	# One sender's share is 2 answers a second, so 3 of the 5 are held.
	eq(_counts(), [5, 2, 3] as Array[int], "heard, sent, held")
	eq(_replies(phone).size(), 2, "replies")
	# A second of the host's time later the share is free again.
	server.step(1000)
	_ask(phone)
	check(until(func() -> bool: return server.answerer.answers_sent == 3), "answered again")


func test_one_step_reads_a_bounded_number_of_packets() -> void:
	start()
	var phone := _phone()
	for i in 17:
		_ask(phone)
	OS.delay_msec(5)
	server.step(TICK_MS)
	eq(server.answerer.questions_heard, 16, "first step")
	server.step(TICK_MS)
	eq(server.answerer.questions_heard, 17, "second step")


func test_no_answer_after_close_and_the_udp_port_is_free() -> void:
	start()
	var port := server.port()
	var phone := _phone()
	eq(_udp_bind_error(port) == OK, false, "held while hosting")
	server.close()
	eq(server.answerer.is_open(), false, "closed")
	_ask(phone)
	_quiet()
	eq(_replies(phone), [] as Array[String], "replies")
	eq(_udp_bind_error(port), OK, "UDP port free")


func test_leaving_the_tree_frees_the_udp_port() -> void:
	start()
	var port := server.port()
	tree.root.add_child(server)
	eq(server.answerer.is_open(), true, "open in the tree")
	tree.root.remove_child(server)
	eq(server.answerer.is_open(), false, "closed")
	eq(_udp_bind_error(port), OK, "UDP port free")


## The system gives a UDP number without looking at TCP, where another program may hold it.
func test_the_udp_holder_leaves_its_number_free_for_tcp() -> void:
	var other_program := TCPServer.new()
	eq(other_program.listen(0, LOOPBACK), OK, "another program's TCP number")
	var taken := other_program.get_local_port()
	var holder := udp_holder(taken)
	_sockets.append(holder)
	var got := holder.get_local_port()
	check(got != taken and port_is_free(got), "free for TCP: got %d, another program has %d" % [got, taken])
	eq(_udp_bind_error(got) == OK, false, "held for UDP")
	other_program.stop()


func test_a_taken_udp_port_does_not_stop_hosting() -> void:
	var blocker := udp_holder()
	_sockets.append(blocker)
	server = HostServer.new()
	eq(server.start(LOOPBACK, blocker.get_local_port()), OK, "host started")
	eq(server.answerer.is_open(), false, "no answerer")
	player()
	eq(server.connection_of(1) >= 0, true, "a player joined by address")


func test_the_kind_of_device_is_the_name() -> void:
	eq(Answerer.device_kind("iOS", false), "Phone", "iOS")
	eq(Answerer.device_kind("iOS", true), "Phone", "iOS, whatever the TV test says")
	eq(Answerer.device_kind("Android", true), "TV", "Android that is a TV")
	eq(Answerer.device_kind("Android", false), "Phone", "Android that is none")
	for other: String in ["Windows", "macOS", "Linux", ""]:
		eq(Answerer.device_kind(other, false), "Computer", other)
