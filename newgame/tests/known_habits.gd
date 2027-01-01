## What the checks of the coding rules let stand, each list with the reason or the day it was made.
extends RefCounted

## Stores that tests/kept_state.gd need not empty, each with why it stays small or who lets it go.
const NEED_NOT_BE_EMPTIED: Dictionary[String, String] = {
	"res://scripts/code_ahead.gd held": "the code files of one list",
	"res://scripts/effects_ahead.gd kept": "the effects' materials, each once",
	"res://scripts/house/house_end_burst.gd _shared": "one mesh",
	"res://scripts/house/house_free.gd _paint": "one paint",
	"res://scripts/house/house_paint.gd _holds": "ends with the last house",
	"res://scripts/house/house_paint.gd _houses": "each house takes itself off",
	"res://scripts/house/house_paint.gd _material": "one paint",
	"res://scripts/house/house_paint.gd _random": "one generator",
	"res://scripts/models.gd _rings": "a few numbers for each count of corners",
	"res://scripts/party/party_kinds.gd table": "the kinds of game, never added to",
	"res://scripts/party/party_names.gd _base64": "one pattern",
	"res://scripts/party/screens/color_pictures.gd kept": "one picture a color set; case.gd empties it",
	"res://scripts/party/screens/color_scene.gd _paints": "two paints",
	"res://scripts/party/screens/page_ahead.gd _files": "the font files",
	"res://scripts/race/race_driver_mesh.gd _built": "has a limit and forget()",
	"res://scripts/race/race_driver_mesh.gd _hand": "one hand",
	"res://scripts/race/race_kept_meshes.gd _kept": "has a limit and forget()",
	"res://scripts/race/race_kept_meshes.gd _kit": "one kit",
	"res://scripts/race/race_mark_icon.gd _painted": "a small picture a kind and size",
	"res://scripts/race/race_scenery.gd _begun": "two tracks; forget()",
	"res://scripts/race/race_scenery.gd _kept": "two tracks; forget()",
	"res://scripts/race/race_scenery.gd _kept_spots": "two tracks; forget()",
	"res://scripts/rally/rally_track.gd _loop_a": "one track",
	"res://scripts/rally/rally_track.gd _loop_b": "one track",
	"res://scripts/shape/shape_draw_log.gd said": "a word for each log line",
	"res://scripts/shape/shape_loader.gd _hex_color": "one pattern",
	"res://scripts/shape/worker_faces.gd _paint": "one paint",
	"res://scripts/shape/worker_meshes.gd _flat": "one paint",
	"res://scripts/shape/worker_meshes.gd _paint": "one paint",
	"res://scripts/sound/music_choices.gd _current": "one set of choices; case.gd empties it",
	"res://scripts/sound/music_list.gd _shared": "one list; case.gd empties it",
	"res://scripts/style.gd _files": "the font files",
	"res://scripts/title/title_ahead.gd _code": "one script",
	"res://scripts/title/title_name.gd _kept": "a new sheet drops the old one",
	"res://scripts/title/title_pieces.gd _cut_once": "one name's pieces",
	"res://scripts/town/town_toy.gd _paint": "one paint",
}

## Known on Jan 1, 2027, as all lists below: functions that stand in two scripts or more.
const COPIES: Array[String] = [
	"res://scripts/house_trial/trial.gd _enter_tree = res://scripts/title_trial.gd _enter_tree",
	"res://scripts/models.gd mesh = res://scripts/title/title_batch.gd mesh",
	"res://scripts/race/race_podium_view.gd _is_press = res://scripts/shape/shape_finale.gd _skips",
]


## One line for each case that is not on the list and for each on the list that is gone: a list only gets shorter.
static func changes(found: Array[String], known: Array[String]) -> Array[String]:
	var out: Array[String] = []
	var left := known.duplicate()
	for each in found:
		if left.has(each):
			left.erase(each)
		else:
			out.append("new: " + each)
	for each: String in left:
		out.append("gone, take it off the list: " + each)
	return out
