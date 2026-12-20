/// The host side of Thumb Party (PRD v2 M12, design B1): everything a device
/// needs to host games, shared by the TV app and the phone app's host mode.
///
/// Exports its public surface only; fakes and sample values for tests live in
/// `package:party_host/testing.dart`, which shipped code never imports.
library;

// The look itself (M13): both apps wrap their MaterialApp in a ToyLookScope
// with the look their providers build and take toyTheme(look), and the phone
// app gets the scope and the theme from here because it depends on this
// package rather than on toy_look.
export 'package:toy_look/toy_look.dart';

export 'src/abandon_signal.dart';
export 'src/advertiser.dart';
export 'src/best_times.dart';
// The City Rush map and shop pieces a joined phone draws from the `city` and `choices` messages (opening1b).
export 'src/city/art/city_bench_scene.dart' show CityBenchScene, cityBenchEnabled;
export 'src/city/art/city_camera_solver.dart' show cityRoadCamera, cityWholeCamera;
export 'src/city/art/city_grid.dart' show CityCamera;
export 'src/city/art/city_map_view.dart' show CityMapView;
export 'src/city/art/city_opening_layer.dart' show CityOpeningMarks;
export 'src/city/art/city_plan.dart' show CityPlan;
export 'src/city/art/city_scene.dart' show CityColorOf, CitySnapshot;
export 'src/city/art/city_snapshot_wire.dart' show citySnapshotOfMessage;
// The frame timing probe, for the TV app's benchmark scenes.
export 'src/city/art/frame_probe.dart' show FrameProbe;
export 'src/city/art/frame_stats.dart' show FrameStats;
export 'src/city/gate_round.dart' show gateCardPrefix, gateTargetOfCard;
export 'src/city/stop_cards.dart' show stopBuildId, stopRoadworksId, stopSaveId;
// This instance's own consent answers (M14): the two questions each app asks
// for itself, the prompts that ask them, and the wording they use.
export 'src/consent/consent_prompts.dart';
export 'src/consent/consent_state.dart';
export 'src/controls.dart' show Controls, ControlsClaims;
// Crash reports (M14): the reporter the apps start after the crash answer,
// the static helper the app's own code reports through, the pure scrubber the
// report passes on its way out, and the real Sentry reporter.
export 'src/crash/crash_names.dart';
export 'src/crash/crash_reporter.dart';
export 'src/crash/crash_start.dart';
export 'src/crash/scrub.dart';
export 'src/crash/sentry_app_hang.dart';
export 'src/crash/sentry_reporter.dart';
export 'src/device_sampler.dart';
export 'src/godot/godot_home_driver.dart' show GodotTaps, attachGodotHome;
export 'src/godot/godot_map_home.dart' show GodotMapHome, GodotMapHomePrepare, GodotPrepareSurface, GodotSurface;
export 'src/godot/godot_open_vote.dart' show GodotOpenVote, godotOpenVoteProvider;
export 'src/godot/godot_run_record.dart'
    show
        GodotStep,
        GodotRecordLine,
        GodotRunVerdict,
        verdictOf,
        GodotBlock,
        godotAllowed,
        filterReport,
        buildProblemReport;
export 'src/godot/godot_run_store.dart' show GodotRunStore;
export 'src/godot/godot_start_registry.dart' show GodotStartRegistry, godotStartRegistryProvider;
export 'src/host_device_monitor.dart';
export 'src/host_directories.dart';
export 'src/host_identity.dart';
export 'src/host_log_export.dart';
export 'src/host_presence.dart';
export 'src/host_service.dart';
export 'src/host_start_log.dart';
export 'src/host_view_state.dart';
export 'src/keep_awake.dart';
export 'src/live_stats.dart';
export 'src/local_player_source.dart';
export 'src/look_providers.dart';
export 'src/look_settings.dart';
export 'src/music_loop.dart';
export 'src/network_addresses.dart' show orderedAddresses;
export 'src/night/city_board_time_root.dart';
export 'src/night/night_award_results.dart';
export 'src/night/night_awards.dart';
export 'src/night/night_settings.dart' show NightSettings, nightSettingsProvider;
export 'src/night/night_state.dart';
export 'src/night/party_night.dart';
export 'src/players_away.dart';
export 'src/prefs.dart';
export 'src/providers.dart';
export 'src/race_bar_opacity.dart';
export 'src/rally_art_provider.dart' show RallyClayScopeRoot;
export 'src/saved_pairings.dart';
export 'src/screen_awake.dart';
export 'src/session_uploader.dart';
export 'src/sound.dart';
export 'src/sound_settings.dart';
export 'src/sound_wish.dart';
export 'src/stats_service.dart';
export 'src/stats_state.dart';
export 'src/text/arena_text.dart';
export 'src/text/consent_text.dart';
export 'src/text/host_text.dart';
export 'src/text/night_setup_text.dart';
export 'src/text/night_text.dart';
export 'src/text/opening_text.dart' show OpeningText;
export 'src/text/phone_text.dart';
export 'src/text/record_text.dart';
export 'src/text/settings_text.dart';
export 'src/text/shop_text.dart';
// The start sequence's title scene (startseq): the map under the app name, day or dusk by the look.
export 'src/title/title_scene.dart' show TitleScene, TitleStage;
export 'src/ui/arena_results.dart';
export 'src/ui/award_tile.dart';
export 'src/ui/best_times_screen.dart';
export 'src/ui/controller_menus.dart';
export 'src/ui/game_debug_overlay.dart';
export 'src/ui/game_picture.dart';
export 'src/ui/game_screen.dart';
export 'src/ui/games_screen.dart';
export 'src/ui/host_button.dart';
export 'src/ui/host_card_focus.dart';
export 'src/ui/host_corner.dart' show hostCornerInsetProvider;
export 'src/ui/host_focus_ring.dart';
export 'src/ui/host_focus_scope.dart';
export 'src/ui/host_frame.dart';
export 'src/ui/host_frame_screen.dart';
export 'src/ui/host_map_shop.dart' show hostMapMenuProvider;
export 'src/ui/host_screen.dart';
export 'src/ui/host_shortcuts.dart';
export 'src/ui/join_screen.dart';
export 'src/ui/lobby_music.dart';
export 'src/ui/look_and_sound_screen.dart';
export 'src/ui/look_and_sound_section.dart';
export 'src/ui/map_screen_provider.dart' show LobbyScreenMark, MapScreenMark, lobbyScreenProvider, mapScreenProvider;
export 'src/ui/map_shop/map_shop_body.dart' show MapShopBody, MapShopMenuBuilder, NamePill, WaitingPill;
export 'src/ui/map_shop/map_shop_cards.dart' show choiceCardLabel;
export 'src/ui/map_shop/map_shop_round.dart' show MapShopActions, MapShopRound;
export 'src/ui/map_shop/map_shop_text.dart' show MapShopText;
export 'src/ui/night/night_home_route.dart' show NightHomeRoute;
export 'src/ui/night/night_lobby_screen.dart' show NightLobbyScreen;
export 'src/ui/night_end_ask.dart' show askToEndNight;
export 'src/ui/night_footer_buttons.dart';
export 'src/ui/night_game_rows.dart' show NightGameRows;
export 'src/ui/night_game_settings_screen.dart' show NightGameSettingsScreen;
export 'src/ui/night_reveal_screen.dart';
export 'src/ui/night_scoreboard_screen.dart';
export 'src/ui/night_setup_screen.dart';
export 'src/ui/night_start_screen.dart';
export 'src/ui/night_widgets.dart';
export 'src/ui/pause_menu.dart';
export 'src/ui/player_badge.dart';
export 'src/ui/puzzle_choice.dart';
export 'src/ui/puzzle_photo.dart';
export 'src/ui/puzzle_screen.dart';
export 'src/ui/puzzle_settings_screen.dart';
export 'src/ui/ready_card.dart';
export 'src/ui/round_phase.dart';
export 'src/ui/round_segment.dart';
export 'src/ui/score_row.dart';
export 'src/ui/shop_demo_screen.dart';
export 'src/ui/stats_screen.dart';
