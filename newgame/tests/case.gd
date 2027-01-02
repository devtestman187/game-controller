## Base of every test file: checks, and scenes mounted at a given size.
extends RefCounted

const PartyRules := preload("res://scripts/party/party.gd")
const NetPage := preload("res://scripts/join/join_page.gd")
const NetFinder := preload("res://scripts/join/finder.gd")
const NetFakeFinder := preload("res://scripts/join/fake_finder.gd")
const NetLastHost := preload("res://scripts/join/last_host_file.gd")
const NetFakeLastHost := preload("res://tests/fake_last_host_file.gd")
const NetGraphics := preload("res://scripts/graphics.gd")
const NetFakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const NetClient := preload("res://scripts/join/join_client.gd")
const NetSecretFile := preload("res://scripts/join/secret_file.gd")
const NetFakeSecretFile := preload("res://tests/fake_secret_file.gd")
const NetHostPage := preload("res://scripts/party/screens/host_page.gd")
const NetSetupFile := preload("res://scripts/party/party_setup_file.gd")
const NetSavedJson := preload("res://scripts/party/saved_json.gd")
const NetPartyPage := preload("res://scripts/party/screens/party_page.gd")
const NetRaceFile := preload("res://scripts/race/race_file.gd")
const NetFakeRaceFile := preload("res://tests/fake_race_file.gd")
const NetNameFile := preload("res://scripts/party/name_file.gd")
const NetSharingFile := preload("res://scripts/stats/sharing_file.gd")
const NetSharingPage := preload("res://scripts/party/screens/sharing_page.gd")
const NetSharingGate := preload("res://scripts/party/screens/sharing_gate.gd")
const NetAppWire := preload("res://scripts/stats/app_wire.gd")
const NetSettings := preload("res://scripts/party/screens/settings_gate.gd")
const RunFolder := preload("res://tests/run_folder.gd")
const NetPhoneGate := preload("res://scripts/party/screens/phone_gate.gd")
const NetFresh := preload("res://scripts/party/screens/fresh_guard.gd")
const NetJoinParty := preload("res://scripts/join/join_party.gd")
const NetPlayerColors := preload("res://scripts/player_colors.gd")
const NetColorHelp := preload("res://scripts/party/color_help.gd")
const NetColorPictures := preload("res://scripts/party/screens/color_pictures.gd")
const NetTitleGate := preload("res://scripts/party/screens/title_gate.gd")
const NetTitleWorld := preload("res://scripts/title/title_world.gd")
const NetMusicList := preload("res://scripts/sound/music_list.gd")
const NetMusicChoices := preload("res://scripts/sound/music_choices.gd")
const NetMusicLoader := preload("res://scripts/sound/music_loader.gd")
const NetFakeMusicLoader := preload("res://tests/fake_music_loader.gd")
const NetEffectsGate := preload("res://scripts/party/screens/effects_gate.gd")
const NetHostsGate := preload("res://scripts/party/screens/hosts_gate.gd")
const NetAskAhead := preload("res://scripts/sound/ask_ahead.gd")
const NetRallyRules := preload("res://scripts/rally/rally_rules.gd")
const NetPodium := preload("res://scripts/race/race_podium_clock.gd")

const SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1920, 1080)]
## Pictures of 100 ms for a party's one-lap race with its goal, card, count and podium. Half the time after which the
## rules stop a race: many times what the lap takes, and too short for that stop to pass for a finish.
const RACE_MOST_PICTURES := int((PartyRules.GOAL_MS + PartyRules.CARD_MS + NetPodium.LENGTH_MS) / 100.0) \
	+ int((NetRallyRules.COUNTDOWN_S + NetRallyRules.HARD_STOP_S / 2.0) * 10)
## The same for a race of a new player's five laps, from its count: every one has been stopped by then. The first car
## needs 80 to 90 s, so whoever waits this long asks whether the cars are home.
const WHOLE_RACE_PICTURES := (NetRallyRules.COUNTDOWN_S + NetRallyRules.HARD_STOP_S) * 10
## The most goes at a time measurement before its smallest counts as what the work costs.
const TIMING_TRIES := 12
## After the first few goes each next one waits this long: a neighbor's busy second would spoil all of them at once.
const TIMING_QUICK := 3
const TIMING_REST_MS := 200

var tree: SceneTree
var checks := 0
var failures: Array[String] = []
var not_looked: Array[String] = []
var _mounted: Array[Node] = []


static func run_path(file_name: String) -> String:
	return RunFolder.path.path_join(file_name)


## No test sweeps the real network or touches the device's last-host file, seat secret, saved party, party choices,
## saved name, wished look or saved picture settings: every Join scene, join client and party host gets these, however
## it is opened.
## Settings' own files are fresh and in the build folder too, as any test may tap its way there.
## The player color set is the first one again, whatever the test before chose, and "Colorblind mode" has nothing saved.
## No picture of a set is kept, and none can be read back: the headless runner draws nothing.
## No party page builds a street behind its title; a test of the street makes made-up ones.
func _init() -> void:
	_no_street()
	NetPlayerColors.use(0)
	NetColorPictures.kept.clear()
	NetColorPictures.grab = func(_view: SubViewport) -> Image: return null
	_own_run_folder()
	NetColorHelp.default_path = run_path("color_help.json")
	NetSavedJson.remove(NetColorHelp.default_path)
	NetColorHelp.follow_own()
	# No test reads the music or effect files or the player's choice of music, or what an earlier test read of either.
	NetMusicList.default_folder = run_path("no_music")
	NetMusicList._shared = null
	NetMusicChoices.default_path = run_path("music.json")
	NetSavedJson.remove(NetMusicChoices.default_path)
	NetMusicChoices._current = null
	_no_sounds()
	NetSettings.default_tuning_path = run_path("any_tuning.json")
	DirAccess.remove_absolute(NetSettings.default_tuning_path)
	NetSettings.default_graphics_path = run_path("any_graphics.json")
	DirAccess.remove_absolute(NetSettings.default_graphics_path)
	NetNameFile.default_path = run_path("phone_name.json")
	NetSavedJson.remove(NetNameFile.default_path)
	NetJoinParty.default_look_path = run_path("phone_look.json")
	NetSavedJson.remove(NetJoinParty.default_look_path)
	NetSetupFile.default_path = run_path("hosted_setup.json")
	# What one test chose must not be the next one's length.
	NetSavedJson.remove(NetSetupFile.default_path)
	NetPartyPage.default_race_file = func() -> NetRaceFile: return NetFakeRaceFile.new()
	NetHostPage.default_bind = "127.0.0.1"
	# A lobby must not read this device's real addresses; a test that wants the join number gives made-up ones.
	NetHostPage.default_addresses = func() -> PackedStringArray: return PackedStringArray()
	NetHostPage.default_port = 0
	NetHostPage.default_save_path = run_path("hosted_party.json")
	# A party left from an earlier test would be asked about.
	NetSavedJson.remove(NetHostPage.default_save_path)
	NetPage.default_finder = func(_interfaces: Callable) -> NetFinder: return NetFakeFinder.new()
	NetPage.default_interfaces = func() -> Array: return []
	NetPage.default_last_host = func() -> NetLastHost: return NetFakeLastHost.new()
	NetPage.default_graphics = func() -> NetGraphics: return NetGraphics.new(NetFakeGraphicsFile.new())
	NetClient.default_secret_file = func() -> NetSecretFile: return NetFakeSecretFile.new()


## This run's folder, and in it data sharing: the player's answers are never read or written.
static func _own_run_folder() -> void:
	DirAccess.make_dir_recursive_absolute(RunFolder.path)
	NetSharingFile.default_path = run_path("data_sharing.json")
	NetSavedJson.remove(NetSharingFile.default_path)
	# A build with crash reports, so that both questions are there to test.
	NetSharingPage.can_crash = func() -> bool: return true
	NetSharingPage.can_stats = func() -> bool: return true
	NetSharingPage.open_url = func(_url: String) -> void: pass
	# As after "Later": no test of another page meets "Data sharing" at its start.
	NetSharingGate.later_said = true
	# A test that opens the app's main scene reads none of the app's files and registers no logger.
	NetAppWire.opener = func() -> void: pass


static func _no_street() -> void:
	NetTitleGate.default_world = func() -> NetTitleWorld: return null
	# The saved look again, whatever the test before put in its place.
	NetTitleGate.default_look = NetJoinParty.saved_look


## No effect loads a real file, and the hosts find no recording; test_hosts_gate.gd gives them its own. What is loaded
## is asked for in one picture; test_hosts_ahead.gd has the real limit.
static func _no_sounds() -> void:
	NetAskAhead.picture_us = 60_000_000
	NetEffectsGate.default_loader = func() -> NetMusicLoader: return NetFakeMusicLoader.new()
	NetHostsGate.default_loader = func() -> NetMusicLoader: return NetFakeMusicLoader.new()
	NetHostsGate.default_exists = func(_path: String) -> bool: return false


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)


func eq(got: Variant, want: Variant, what: String) -> void:
	check(typeof(got) == typeof(want) and got == want, "%s: got %s, want %s" % [what, got, want])


## This device cannot show what the test looks at. The runner counts the test as skipped, never as passed.
func skip(why: String) -> void:
	not_looked.append(why)


## What work costs, not how busy the PC is: `measure` gives the costs of the parts of one go (always as many), and is
## asked again until every part has been within `limit`, at most TIMING_TRIES times. Returns each part's smallest. All in
## ms, and said in the log on a pass too. tools/newgame-tests.sh runs a file that calls this with nothing beside it.
func smallest(measure: Callable, limit: float) -> Array[float]:
	var best: Array[float] = []
	var goes := 0
	for attempt in TIMING_TRIES:
		goes += 1
		if attempt >= TIMING_QUICK:
			OS.delay_msec(TIMING_REST_MS)
		var took: Array[float] = await measure.call()
		if best.is_empty():
			best = took.duplicate()
		for i in best.size():
			best[i] = minf(best[i], took[i])
		if best.all(func(cost: float) -> bool: return cost <= limit):
			break
	var most: float = best.max() if not best.is_empty() else 0.0
	print("MEASURED %.2f ms at most of %d parts, limit %.2f, goes %d" % [most, best.size(), limit, goes])
	return best


## A page of the party that has just come up takes no press for a moment. Lets that moment pass, on the shell that
## holds `on`, for the longest wait there is; a node under no such shell has none.
func past_fresh(on: Node) -> void:
	var node := on
	while node != null and not node.has_method("pass_time"):
		node = node.get_parent()
	if node != null:
		# The first call sees the page in front, the second is its wait.
		node.call("pass_time", 0.0)
		node.call("pass_time", NetFresh.END_FRESH_S)


## Every hosted party and every party alone starts on the goal; this is the step a helper takes from it to the card,
## past the sides' page too, which a kind with teams has in between.
func past_goal(party: PartyRules) -> void:
	for page: int in [PartyRules.Phase.GOAL, PartyRules.Phase.TEAMS]:
		if party.phase == page:
			party.next_step()


## The Rally of this host's party is one fast lap. The race's file is taken away: "Start" reads it, which would set the
## race back to five laps at the normal speed.
func one_quick_lap(host: NetHostPage) -> void:
	host.party_host.race_file = null
	host.party_host.options.laps = 1
	host.party_host.options.car_speed = 5.0


## The Rally of this host's party is a new player's again, five laps at the normal speed, from the next "Start" on.
func whole_races(host: NetHostPage) -> void:
	host.party_host.race_file = NetFakeRaceFile.new()


## The phone's gate of a party page on a phone or tablet; the page itself names only its base, so that a TV reads none
## of the phone's part.
func joining(page: Node) -> NetPhoneGate:
	return page.get("joining")


## Adds the node to a viewport of that size and waits for the layout.
func mount(node: Node, size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.add_child(node)
	tree.root.add_child(vp)
	_mounted.append(vp)
	await settle()
	return vp


func settle() -> void:
	for i in 3:
		await tree.process_frame


func unmount() -> void:
	for n in _mounted:
		# Out of the tree at once, so what a scene puts back on leaving cannot land in the next test.
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		n.queue_free()
	_mounted.clear()
