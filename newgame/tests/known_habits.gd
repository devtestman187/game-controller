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

## Scripts that no scene reaches. The puzzle maker (tools/) and the tests use the ones in shape/rules/.
const UNREACHED: Array[String] = [
	"res://scripts/join/fake_finder.gd",
	"res://scripts/shape/rules/check_facts.gd",
	"res://scripts/shape/rules/checker.gd",
	"res://scripts/shape/rules/rule_issue.gd",
	"res://scripts/shape/rules/rules_colors.gd",
	"res://scripts/shape/rules/rules_levels.gd",
	"res://scripts/shape/rules/rules_listing.gd",
	"res://scripts/shape/rules/rules_picture.gd",
	"res://scripts/shape/rules/rules_pieces.gd",
	"res://scripts/shape/rules/rules_screen.gd",
	"res://scripts/shape/rules/rules_tray.gd",
	"res://scripts/shape/rules/screen_layout.gd",
	"res://scripts/shape/shape_tray_fit.gd",
	"res://scripts/town/town_moment.gd",
	"res://scripts/town/town_moment_headline.gd",
	"res://scripts/town/town_moment_lot.gd",
	"res://scripts/town/town_moment_signs.gd",
	"res://scripts/town/town_moment_time.gd",
	"res://scripts/town/town_moment_win.gd",
	"res://scripts/town/town_room.gd",
]
## Functions that only tests call.
const UNCALLED: Array[String] = [
	"res://scripts/big_slider.gd shown_text",
	"res://scripts/house/house_town.gd show_town",
	"res://scripts/join/phone_race_view.gd arrow_rects",
	"res://scripts/join/phone_race_view.gd card_font_px",
	"res://scripts/join/phone_race_view.gd card_rect",
	"res://scripts/join/phone_race_view.gd card_text",
	"res://scripts/join/phone_race_view.gd chip_rects",
	"res://scripts/join/phone_race_view.gd chip_texts",
	"res://scripts/join/phone_race_view.gd color_shown",
	"res://scripts/party/screens/card_art.gd art",
	"res://scripts/party/screens/phone_lot.gd shown_lot",
	"res://scripts/party/screens/shape_page.gd ready_for_match",
	"res://scripts/race/race_hud_map.gd dot_color",
	"res://scripts/race/race_podium.gd holder_of",
	"res://scripts/race/race_scene.gd use_options",
	"res://scripts/race/race_world.gd scenery_spots",
	"res://scripts/rally/rally_car.gd drift_charge",
	"res://scripts/rally/rally_car.gd drift_direction",
	"res://scripts/rally/rally_car.gd drift_seconds",
	"res://scripts/rally/rally_car_items.gd slow_remaining",
	"res://scripts/rally/rally_edges.gd depth_for",
	"res://scripts/rally/rally_rabbit.gd from_rng",
	"res://scripts/rally/rally_rabbit.gd warning_remaining_at",
	"res://scripts/rally/rally_sim.gd human_places",
	"res://scripts/rally/rally_sim.gd mark_dropped",
	"res://scripts/rally/rally_sim.gd place_order",
	"res://scripts/rally/rally_times.gd marks_kept",
	"res://scripts/rally/rally_track.gd road_cells",
	"res://scripts/sound/hosts_talk.gd talking",
	"res://scripts/sound/music_player.gd playing_path",
	"res://scripts/title/title_cars.gd top_y",
	"res://scripts/title/title_name.gd is_one_picture",
	"res://scripts/title/title_name.gd piece_colors",
	"res://scripts/title/title_name.gd piece_transforms",
	"res://scripts/title/title_name.gd shown_pieces",
	"res://scripts/title/title_world.gd is_built",
	"res://scripts/town/town_signs.gd show_signs",
	"res://scripts/town/town_view.gd show_town",
	"res://scripts/toys/head_picture.gd half_painted",
	"res://scripts/toys/head_picture.gd kept_bytes",
	"res://scripts/toys/toy_meshes.gd corners_built",
]
## Scripts that use a folder that stands above or beside theirs.
const AGAINST_THE_ORDER: Array[String] = [
	"res://scripts/join/host_rules.gd -> res://scripts/party/party_names.gd",
	"res://scripts/join/join_client.gd -> res://scripts/party/party_names.gd",
	"res://scripts/join/join_party.gd -> res://scripts/party/party_names.gd",
	"res://scripts/join/join_party.gd -> res://scripts/party/saved_json.gd",
	"res://scripts/join/party_checks.gd -> res://scripts/party/party_names.gd",
	"res://scripts/race/race_driver_mesh.gd -> res://scripts/shape/worker_faces.gd",
	"res://scripts/race/race_driver_mesh.gd -> res://scripts/shape/worker_skin.gd",
	"res://scripts/race/race_podium_sky.gd -> res://scripts/shape/shape_fireworks.gd",
	"res://scripts/race/race_podium_view.gd -> res://scripts/party/screens/rally_page.gd",
	"res://scripts/race/race_podium_view.gd -> res://scripts/shape/shape_evening.gd",
	"res://scripts/shape/shape_count.gd -> res://scripts/race/race_count.gd",
	"res://scripts/shape/shape_scene.gd -> res://scripts/join/join_party.gd",
]
## Scripts of the game that use one named as a trial's or a speed test's. speed_cars, speed_props, speed_town and
## speed_view are the game's own by now and only want another name.
const USING_TRIALS: Array[String] = [
	"res://scripts/join/finder.gd -> res://scripts/join/sweep_trial.gd",
	"res://scripts/join/host_page.gd -> res://scripts/join/host_rally.gd",
	"res://scripts/join/host_page.gd -> res://scripts/join/trial_log.gd",
	"res://scripts/join/join_page.gd -> res://scripts/speed_results.gd",
	"res://scripts/join/player_page.gd -> res://scripts/join/trial_log.gd",
	"res://scripts/join/search_result.gd -> res://scripts/speed_result.gd",
	"res://scripts/race/race_cars.gd -> res://scripts/speed_cars.gd",
	"res://scripts/race/race_driver_mesh.gd -> res://scripts/speed_cars.gd",
	"res://scripts/race/race_log.gd -> res://scripts/speed_log.gd",
	"res://scripts/race/race_party_frame.gd -> res://scripts/speed_view.gd",
	"res://scripts/race/race_party_light.gd -> res://scripts/speed_view.gd",
	"res://scripts/race/race_party_surround.gd -> res://scripts/speed_town.gd",
	"res://scripts/race/race_party_view.gd -> res://scripts/speed_view.gd",
	"res://scripts/race/race_pieces.gd -> res://scripts/speed_props.gd",
	"res://scripts/race/race_pieces.gd -> res://scripts/speed_view.gd",
	"res://scripts/race/race_scenery.gd -> res://scripts/speed_town.gd",
	"res://scripts/race/race_timers.gd -> res://scripts/speed_log.gd",
	"res://scripts/race/race_town_loop_b.gd -> res://scripts/speed_town.gd",
	"res://scripts/race/race_whale.gd -> res://scripts/speed_town.gd",
	"res://scripts/race/race_world.gd -> res://scripts/speed_view.gd",
	"res://scripts/results_view.gd -> res://scripts/speed_log.gd",
	"res://scripts/results_view.gd -> res://scripts/speed_result.gd",
	"res://scripts/shape/models/toy_model.gd -> res://scripts/speed_view.gd",
	"res://scripts/shape/shape_big_view.gd -> res://scripts/speed_view.gd",
	"res://scripts/shape/shape_draw_log.gd -> res://scripts/speed_log.gd",
	"res://scripts/shape/shape_evening.gd -> res://scripts/speed_view.gd",
	"res://scripts/shape/shape_view.gd -> res://scripts/speed_view.gd",
	"res://scripts/start.gd -> res://scripts/speed_results.gd",
	"res://scripts/title/title_drivers.gd -> res://scripts/speed_cars.gd",
	"res://scripts/town/town_crown.gd -> res://scripts/speed_cars.gd",
	"res://scripts/town/town_cup.gd -> res://scripts/speed_cars.gd",
	"res://scripts/town/town_toy.gd -> res://scripts/speed_cars.gd",
	"res://scripts/toys/doll_head.gd -> res://scripts/speed_cars.gd",
	"res://scripts/toys/head_mesh.gd -> res://scripts/speed_cars.gd",
	"res://scripts/toys/small_head.gd -> res://scripts/speed_cars.gd",
	"res://scripts/toys/toy_meshes.gd -> res://scripts/speed_cars.gd",
	"res://scripts/vehicles/vehicle_meshes.gd -> res://scripts/speed_cars.gd",
]
## Scripts of more than 370 lines and how many each has.
const FULL: Dictionary[String, int] = {
	"res://scripts/house/house_town.gd": 379,
	"res://scripts/join/join_client.gd": 395,
	"res://scripts/join/player_page.gd": 399,
	"res://scripts/party/party.gd": 400,
	"res://scripts/party/party_host.gd": 382,
	"res://scripts/party/screens/party_page.gd": 380,
	"res://scripts/party/screens/settings_page.gd": 380,
	"res://scripts/race/race_cars.gd": 386,
	"res://scripts/race/race_whale.gd": 391,
	"res://scripts/shape/shape_scene.gd": 393,
	"res://scripts/start.gd": 396,
}
## Waits for a fixed time without a reason, how many a file.
const BARE_WAITS: Dictionary[String, int] = {
	"res://tests/ahead_times.gd": 1,
	"res://tests/case.gd": 1,
	"res://tests/celebration_case.gd": 1,
	"res://tests/fixtures/slow/test_slow.gd": 1,
	"res://tests/join_client_case.gd": 1,
	"res://tests/join_net_case.gd": 1,
	"res://tests/join_page_case.gd": 1,
	"res://tests/join_player_case.gd": 1,
	"res://tests/measure_find.gd": 1,
	"res://tests/measure_join.gd": 3,
	"res://tests/measure_look.gd": 1,
	"res://tests/measure_page_steps.gd": 2,
	"res://tests/measure_party.gd": 1,
	"res://tests/measure_race.gd": 1,
	"res://tests/measure_rally_look.gd": 1,
	"res://tests/measure_shape.gd": 1,
	"res://tests/measure_speed.gd": 1,
	"res://tests/party_evening_case.gd": 1,
	"res://tests/party_evening_trouble_case.gd": 3,
	"res://tests/party_host_case.gd": 1,
	"res://tests/party_link_case.gd": 1,
	"res://tests/party_lobby_case.gd": 1,
	"res://tests/party_pull_case.gd": 2,
	"res://tests/party_random_case.gd": 2,
	"res://tests/party_shape_case.gd": 1,
	"res://tests/party_sounds_case.gd": 1,
	"res://tests/party_whole_case.gd": 3,
	"res://tests/puzzle_party_case.gd": 1,
	"res://tests/shape_page_case.gd": 1,
	"res://tests/shape_pages_case.gd": 2,
	"res://tests/test_hosts_shape_gate.gd": 1,
	"res://tests/test_house_motion.gd": 4,
	"res://tests/test_join_client_hostile.gd": 1,
	"res://tests/test_join_client_lost.gd": 2,
	"res://tests/test_join_client_party_on.gd": 1,
	"res://tests/test_join_counts.gd": 1,
	"res://tests/test_join_host_answerer.gd": 1,
	"res://tests/test_join_host_page.gd": 3,
	"res://tests/test_join_party_bye.gd": 1,
	"res://tests/test_join_party_host_gone.gd": 5,
	"res://tests/test_join_party_phone.gd": 1,
	"res://tests/test_join_player_play.gd": 2,
	"res://tests/test_join_race_states.gd": 1,
	"res://tests/test_join_race_view.gd": 2,
	"res://tests/test_join_server.gd": 2,
	"res://tests/test_join_whole_run.gd": 1,
	"res://tests/test_music_gate.gd": 1,
	"res://tests/test_party_board_town.gd": 1,
	"res://tests/test_party_evening_late.gd": 1,
	"res://tests/test_party_go_on.gd": 2,
	"res://tests/test_party_host_race.gd": 1,
	"res://tests/test_party_host_resume.gd": 1,
	"res://tests/test_party_host_save.gd": 2,
	"res://tests/test_party_hosting.gd": 1,
	"res://tests/test_party_link_counts.gd": 2,
	"res://tests/test_party_link_restart.gd": 1,
	"res://tests/test_party_lobby_town.gd": 2,
	"res://tests/test_party_look_flow.gd": 1,
	"res://tests/test_party_looks_messages.gd": 1,
	"res://tests/test_party_looks_phone.gd": 1,
	"res://tests/test_party_lost_page.gd": 2,
	"res://tests/test_party_phone_colors.gd": 1,
	"res://tests/test_party_phone_fresh.gd": 1,
	"res://tests/test_party_phone_timing.gd": 1,
	"res://tests/test_party_pull_closed.gd": 2,
	"res://tests/test_party_return.gd": 2,
	"res://tests/test_party_shape_endings.gd": 1,
	"res://tests/test_party_shape_page_ahead.gd": 1,
	"res://tests/test_party_still_ahead.gd": 2,
	"res://tests/test_party_version.gd": 1,
	"res://tests/test_party_whole_pages.gd": 1,
	"res://tests/test_shape_celebration_warm.gd": 1,
	"res://tests/test_speed_world.gd": 1,
	"res://tests/test_title_trial.gd": 1,
	"res://tests/test_town_signs_handover.gd": 1,
}


## How long each list may be: as on Jan 1, 2027.
## FOR THE REVIEWER: a line added to a list under NEED_NOT_BE_EMPTIED, or a number made larger there or here, is a fault.
## The new case is put right instead. NEED_NOT_BE_EMPTIED may grow, by a store whose reason is true.
const MOST: Dictionary[String, int] = {"COPIES": 3, "UNREACHED": 20, "UNCALLED": 41, "AGAINST_THE_ORDER": 12,
	"USING_TRIALS": 37, "FULL": 11, "FULL's lines": 4281, "BARE_WAITS": 106}


static func sizes() -> Dictionary[String, int]:
	return {"COPIES": COPIES.size(), "UNREACHED": UNREACHED.size(), "UNCALLED": UNCALLED.size(),
		"AGAINST_THE_ORDER": AGAINST_THE_ORDER.size(), "USING_TRIALS": USING_TRIALS.size(), "FULL": FULL.size(),
		"FULL's lines": listed(FULL).size(), "BARE_WAITS": listed(BARE_WAITS).size()}


## The lists that are longer than they may be.
static func over(lengths: Dictionary[String, int], most: Dictionary[String, int]) -> Array[String]:
	var out: Array[String] = []
	for list in lengths:
		if lengths[list] > most[list]:
			out.append("%s: %d, at most %d" % [list, lengths[list], most[list]])
	return out


## A list with numbers as changes() takes it: each path as often as its number says.
static func listed(counts: Dictionary[String, int]) -> Array[String]:
	var out: Array[String] = []
	for path in counts:
		for i in counts[path]:
			out.append(path)
	return out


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
