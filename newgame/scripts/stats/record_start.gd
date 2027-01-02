## The record of a party as it begins: what is known of the host, the party and its settings before the first game.
extends RefCounted

const PartyHost := preload("res://scripts/party/party_host.gd")
const Party := preload("res://scripts/party/party.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const MusicChoices := preload("res://scripts/sound/music_choices.gd")
const TextFile := preload("res://scripts/text_file.gd")


## Without its schema, date and the time since the last party, which the recorder puts in. `host_type` "" leaves it to
## the screen.
static func of(host: PartyHost, party: Party, alone: bool, host_type: String, device: Dictionary) -> Dictionary:
	var phone: bool = host.is_phone.call()
	var info := {
		"length": party.length, "played": party.games_played, "way": "alone" if alone else "phone" if phone else "screen",
		"players": party.players.size(), "settings": _settings(host, party),
	}
	var on := {"type": host_type if host_type != "" else "phone" if phone else "pc",
		"app": "new %s" % ProjectSettings.get_setting("application/config/version", "")}
	if not device.is_empty():
		on["device"] = device
	return {
		"id": Crypto.new().generate_random_bytes(16).hex_encode(), "durationS": 0, "host": on, "party": info, "rounds": [],
	}


## The settings of the players on this device.
static func own_settings(host: PartyHost, tuning_path: String) -> Dictionary:
	var tuning := Tuning.from_text(TextFile.new(tuning_path).read())
	return {
		"camera": host.options.camera_view, "tilt": snappedf(host.options.camera_tilt_deg, 0.01),
		"stick": snappedf(tuning.stick_size, 0.01), "floating": tuning.floating_stick,
	}


static func _settings(host: PartyHost, party: Party) -> Dictionary:
	var setup := host.setup
	var sound := MusicChoices.load_from(MusicChoices.default_path)
	var options := host.options
	return {
		"laps": options.laps, "speed": snappedf(options.car_speed, 0.01),
		"bump": snappedf(options.bump_strength, 0.01), "drift": options.drift, "puzzles": setup.puzzles(),
		"puzzleTimeS": setup.puzzle_time_s(), "games": setup.game_choice(), "oneTeam": party.one_team,
		"music": sound.volume, "sounds": sound.sounds, "voices": sound.voices,
	}
