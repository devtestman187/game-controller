## The seconds a record spends on each page, the scenes it shows and skips, and the app's start. The party's pictures
## drive it (picture); outside a party, main calls open and step. Whole seconds only, rounded at output. No static state.
## The party and podium are read by name (get, call), so a stub can stand in for them in tests.
extends RefCounted

const Party := preload("res://scripts/party/party.gd")
const HouseEnd := preload("res://scripts/house/house_end.gd")
const StatList := preload("res://scripts/stats/stat_list.gd")
const TitleSeen := preload("res://scripts/stats/title_seen.gd")

var _page := ""
## Milliseconds per page, and {shown, skipped} per scene; a key appears once it has any time or any count.
var _pages_ms: Dictionary = {}
var _scenes: Dictionary = {}
var _elapsed_ms := 0
## The app's start to the title and to the first game, in ms; -1 until known.
var _load_ms := -1
var _first_ms := -1
var _given := false
## The party phase seen last (-1 none), the ms spent in it, and the goal's and reward's times as last seen.
var _seen := -1
var _phase_ms := 0
var _goal_seen := 0
var _reward_seen := 0
var _podium_up := false
var _podium_over := false


## The page a picture of the party is on: the pause, or the page of its phase. The game counts no page.
static func page_of(party: Object) -> String:
	if party.get("paused"):
		return "pause"
	var phase := int(party.get("phase"))
	if phase == Party.Phase.LOBBY:
		var setup := is_instance_valid(TitleSeen.setup) and TitleSeen.setup.is_visible_in_tree()
		return "setup" if setup else "lobby"
	if phase == Party.Phase.TEAMS:
		return "setup"
	if phase == Party.Phase.GOAL:
		return "goal"
	if phase == Party.Phase.CARD:
		return "card"
	if phase == Party.Phase.RESULTS:
		return "results"
	if phase == Party.Phase.REWARD:
		return "trophy"
	if phase == Party.Phase.BOARD:
		return "town"
	if phase == Party.Phase.END:
		return "end"
	return ""


## A page outside a party ("title", "setup"). A name that is not a page counts nothing.
func open(page: String) -> void:
	_page = page if StatList.other_keys(StatList.Other.PAGES).has(page) else ""


## Time passes on the current page.
func step(delta_ms: int) -> void:
	_elapsed_ms += delta_ms
	if _page != "":
		_pages_ms[_page] = _pages_ms.get(_page, 0) + delta_ms


## The title is on the screen: the start to the title is known, once.
func title_shown() -> void:
	if _load_ms < 0:
		_load_ms = _elapsed_ms


## The first game has started, once.
func game_started() -> void:
	if _first_ms < 0:
		_first_ms = _elapsed_ms


## One picture of a party, after the host's: its page, the time of the picture, and the scenes it shows.
## `podium` is the host's podium or null. Nothing is allocated here beyond the first use of a page or scene.
func picture(party: Object, podium: Object, delta_ms: int) -> void:
	_page = page_of(party)
	step(delta_ms)
	_look(party, podium, delta_ms)
	if int(party.get("phase")) == Party.Phase.GAME:
		game_started()


## The start as the record gets it: loadS and firstGameS, given once. Empty until the title has shown.
func take_start() -> Dictionary:
	if _given or _load_ms < 0:
		return {}
	_given = true
	var out := {"loadS": _seconds(_load_ms)}
	if _first_ms >= 0:
		out["firstGameS"] = _seconds(_first_ms)
	return out


## The seconds per page since the last take, whole numbers. Starts from zero.
func take_pages() -> Dictionary:
	var out := {}
	for page: String in _pages_ms:
		out[page] = _seconds(_pages_ms[page])
	_pages_ms = {}
	return out


## The scenes since the last take, {shown, skipped} each. Starts from zero.
func take_scenes() -> Dictionary:
	var out := _scenes
	_scenes = {}
	return out


## Everything that is counted, for the unfinished record (open.json). Plain values, so it survives a save.
func state() -> Dictionary:
	return {
		"page": _page, "pages": _pages_ms, "scenes": _scenes, "elapsed": _elapsed_ms, "load": _load_ms,
		"first": _first_ms, "given": _given, "seen": _seen, "phaseMs": _phase_ms, "goal": _goal_seen,
		"reward": _reward_seen, "podiumUp": _podium_up, "podiumOver": _podium_over,
	}


## Takes back what state() gave; a save's numbers come back as floats, so they are made whole here.
func set_state(saved: Dictionary) -> void:
	_page = str(saved["page"])
	_pages_ms = {}
	for page: String in saved["pages"]:
		_pages_ms[page] = int(saved["pages"][page])
	_scenes = {}
	for name: String in saved["scenes"]:
		var scene: Dictionary = saved["scenes"][name]
		_scenes[name] = {"shown": int(scene["shown"]), "skipped": int(scene["skipped"])}
	_elapsed_ms = int(saved["elapsed"])
	_load_ms = int(saved["load"])
	_first_ms = int(saved["first"])
	_given = bool(saved["given"])
	_seen = int(saved["seen"])
	_phase_ms = int(saved["phaseMs"])
	_goal_seen = int(saved["goal"])
	_reward_seen = int(saved["reward"])
	_podium_up = bool(saved["podiumUp"])
	_podium_over = bool(saved["podiumOver"])


func _look(party: Object, podium: Object, delta_ms: int) -> void:
	var phase := int(party.get("phase"))
	if phase != _seen:
		_leave(party, delta_ms)
		_seen = phase
		_phase_ms = 0
		_enter(phase)
	_phase_ms += delta_ms
	if phase == Party.Phase.GOAL:
		_goal_seen = int(party.get("goal_ms"))
	elif phase == Party.Phase.REWARD:
		_reward_seen = int(party.get("reward_ms"))
	_look_podium(podium)


func _enter(phase: int) -> void:
	if phase == Party.Phase.GOAL:
		_count("town", "shown")
	elif phase == Party.Phase.REWARD:
		_count("trophy", "shown")
	elif phase == Party.Phase.END:
		_count("end", "shown")


# The party zeroes its goal and reward times on leaving, so the last seen values and this picture's time make the total.
func _leave(party: Object, delta_ms: int) -> void:
	if _seen == Party.Phase.GOAL:
		if _goal_seen + delta_ms < int(party.get("goal_length_ms")):
			_count("town", "skipped")
	elif _seen == Party.Phase.REWARD:
		if _reward_seen + delta_ms < int(party.get("reward_length_ms")):
			_count("trophy", "skipped")
	elif _seen == Party.Phase.END:
		var sits := roundi(HouseEnd.SITS_S * 1000.0)
		if _phase_ms + delta_ms < sits:
			_count("end", "skipped")


func _look_podium(podium: Object) -> void:
	var up := podium != null
	if up and not _podium_up:
		_count("podium", "shown")
	elif not up and _podium_up and not _podium_over:
		_count("podium", "skipped")
	_podium_up = up
	if up:
		_podium_over = bool(podium.call("over"))


func _count(scene: String, key: String) -> void:
	var counts: Dictionary = _scenes.get_or_add(scene, {"shown": 0, "skipped": 0})
	counts[key] += 1


static func _seconds(ms: int) -> int:
	return roundi(ms / 1000.0)
