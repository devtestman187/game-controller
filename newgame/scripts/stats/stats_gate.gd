## Wires the play stats into the game: one node for the whole app, which holds the outbox, the sender and the shared
## page times, gives every party host its recorder, and empties all of it on a no. Without one (begin() is not called)
## join() does nothing, so nothing is recorded.
extends Node

const PartyRecord := preload("res://scripts/stats/party_record.gd")
const PartyAlone := preload("res://scripts/party/party_alone.gd")
const Party := preload("res://scripts/party/party.gd")
const Outbox := preload("res://scripts/stats/outbox.gd")
const Sender := preload("res://scripts/stats/sender.gd")
const Store := preload("res://scripts/stats/record_store.gd")
const AppFile := preload("res://scripts/stats/app_file.gd")
const SharingFile := preload("res://scripts/stats/sharing_file.gd")
const SharingPage := preload("res://scripts/party/screens/sharing_page.gd")
const PageTimes := preload("res://scripts/stats/page_times.gd")
const PhoneStats := preload("res://scripts/stats/phone_stats.gd")
const HostStats := preload("res://scripts/stats/host_stats.gd")
const TitleSeen := preload("res://scripts/stats/title_seen.gd")
const HandedCut := preload("res://scripts/stats/handed_cut.gd")

## After the recorder (100), so that a record handed over in this picture is in the outbox when the lobby sends.
const AFTER_THE_RECORDER := 200

## The app's one, or null.
static var current: Node = null

## Tests replace the folder, the store's address (sender.base) and the store's name, before the gate enters the tree.
var folder := "user://stats"
var target: Callable = AppFile.target
var outbox := Outbox.new()
var sender := Sender.new()
## The app's page times, which every party's record takes from.
var times := PageTimes.new()
## Whether the host that joins next is a TV's.
var tv := false

var _host: Node
var _record: PartyRecord
var _title_up := false
var _phase := -1
var _answers_seen := -1


## At the app's start.
static func begin() -> void:
	if current != null:
		return
	current = (load("res://scripts/stats/stats_gate.gd") as GDScript).new()
	SharingPage.can_stats = func() -> bool: return not AppFile.target().is_empty()
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(current)


## A party host page that has started.
static func join(page: Node) -> void:
	if current != null and page.get("party_host") != null:
		current.call("_join", page)


func _init() -> void:
	process_priority = AFTER_THE_RECORDER
	outbox.allowed = _may
	sender.outbox = outbox
	sender.allowed = _may


func _ready() -> void:
	outbox.folder = folder.path_join("out")
	add_child(sender)
	# An answer that became unclear while the app was closed leaves nothing behind.
	if not _may():
		_forget()


func _process(delta: float) -> void:
	if _answers_seen != SharingFile.changes:
		_answers_seen = SharingFile.changes
		if not _may():
			_forget()
	if is_instance_valid(_host) and _host.is_inside_tree():
		_title_up = false
		_follow_party()
		return
	if _phase != -1:
		_phase = -1
		sender.set_game_running(false)
	_follow_title(delta)


func _join(page: Node) -> void:
	_host = page
	var server: Object = page.get("server")
	var record := PartyRecord.attach(page.get("party_host")) as PartyRecord
	_record = record
	record.folder = folder
	record.allowed = _may
	record.times = times
	record.times_shared = true
	record.errors = PhoneStats.errors
	record.host_type = "tv" if tv else ""
	var stats: HostStats = server.get("stats")
	record.gather = _gather.bind(record, stats)
	record.finished.connect(outbox.add)
	stats.before_clear = record.collect
	stats.withdrawn = record.withdraw
	if page.has_signal("fun_said"):
		page.connect("fun_said", func(value: int) -> void: record.set_player(PartyAlone.SEAT, {"fun": value}))


## What the record asks for before it saves or is handed over: the app's facts and what each player has said.
func _gather(record: PartyRecord, stats: HostStats) -> void:
	if _may():
		record.install = SharingFile.new().install()
		record.device = AppFile.device()
		record.host_facts = _host_facts()
	for number in record.numbers():
		var said := stats.of(number)
		var handed := {}
		for key: String in said:
			var value: Variant = said[key]
			# After the host has cleared a party's counts, the empty ones must not replace what was collected.
			if typeof(value) != TYPE_DICTIONARY or value != {}:
				handed[key] = HandedCut.touch(value) if key == "touch" else value
		record.set_player(number, handed)


## The app's build, and the battery's level in percent.
static func _host_facts() -> Dictionary:
	var out := {}
	var app := AppFile.app()
	if app.has("build"):
		out["build"] = app["build"]
	var battery := AppFile.battery()
	if battery.has("level"):
		out["battery"] = battery["level"]
	return out


func _follow_party() -> void:
	var host: Node = _host.get("party_host")
	var party: Party = host.get("party")
	if party == null or party.phase == _phase:
		return
	_phase = party.phase
	sender.set_game_running(party.phase == Party.Phase.GAME)
	if party.phase == Party.Phase.LOBBY or party.phase == Party.Phase.END:
		_send()


func _follow_title(delta: float) -> void:
	var up := is_instance_valid(TitleSeen.page) and TitleSeen.page.is_visible_in_tree()
	if up and not _title_up:
		# The first sight of the title ends the start: the time since the engine began.
		if times.state()["load"] < 0:
			times.step(Time.get_ticks_msec())
			times.title_shown()
		times.open("title")
		_send()
	elif up:
		times.step(roundi(delta * 1000.0))
	_title_up = up


func _send() -> void:
	if not _may():
		return
	sender.target = target.call()
	sender.send_pending()


# A no, or no clear yes: nothing that was kept stays.
func _forget() -> void:
	sender.cancel()
	outbox.empty()
	Store.remove(folder, Store.OPEN)
	Store.remove(folder, Store.LAST)
	times.take_pages()
	times.take_scenes()
	if is_instance_valid(_record):
		_record.forget()


func _may() -> bool:
	return SharingFile.new().may_stats()
