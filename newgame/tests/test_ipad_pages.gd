## Every page a player's iPad and the big screen show, laid out at the three iPad sizes in their own px: nothing
## outside the safe area, no button on another, no button under 44 points, and words over the readability floors.
extends "res://tests/ipad_pages_case.gd"

const HostPage := preload("res://scripts/party/screens/host_page.gd")
const Graphics := preload("res://scripts/graphics.gd")
const FakeGraphicsFile := preload("res://tests/fake_graphics_file.gd")
const FunPage := preload("res://scripts/party/screens/fun_page.gd")

const PHASE_NAMES: Array[String] = ["lobby", "card", "game", "results", "board", "end", "reward", "goal", "teams"]
## A walk ends when the party does, or after this many steps.
const MOST_STEPS := 30

var _port := 0
var _save := ""
var _big: Shell


func unmount() -> void:
	super()
	if _big != null:
		HostPage.default_port = _port
		HostPage.default_save_path = _save
		_big = null
		server = null


func _open_big(screen: Array) -> void:
	_port = HostPage.default_port
	_save = HostPage.default_save_path
	HostPage.default_port = 0
	HostPage.default_save_path = run_path("ipad_big.json")
	NetSavedJson.remove(HostPage.default_save_path)
	_big = (load("res://scenes/party.tscn") as PackedScene).instantiate()
	_big.kind = Shell.Kind.BIG
	_big.safe = screen[1]
	_big.graphics = Graphics.new(FakeGraphicsFile.new(""))
	_big.has_touch = func() -> bool: return true
	await mount(_big, screen[0])


## The phones' base lets the host's pictures run on settle; the big screen's walk has no such host.
func settle(pictures := SETTLE_PICTURES) -> void:
	if hosting != null:
		super(pictures)


func _steps(count: int) -> void:
	for i in count:
		_big.host.picture(100)
	await _frames()


## Settings, its credits and licenses and its data sharing page, over the title.
func _settings(root: Shell, screen: Array, who: String) -> void:
	(root.title.settings as Button).pressed.emit()
	await _look(root, screen, who + "-settings")
	var credits := root.find_child("Credits", true, false) as Button
	check(credits != null, "the Credits button")
	if credits != null:
		credits.pressed.emit()
		await _look(root, screen, who + "-credits")
		root.settings.credits.licenses_chosen.emit()
		await _look(root, screen, who + "-licenses")
		check(root.go_back() and root.go_back(), "back to Settings")
		await _frames()
	var sharing := root.find_child("DataSharing", true, false) as Button
	check(sharing != null, "the data sharing button")
	if sharing != null:
		sharing.pressed.emit()
		await _look(root, screen, who + "-sharing")


func _walk_big(screen: Array) -> void:
	_at_ipad_floor()
	await _open_big(screen)
	await _look(_big, screen, "big-title")
	await _settings(_big, screen, "big")
	_big.get_parent().remove_child(_big)
	_big.free()
	await _open_big(screen)
	_big.title.main.pressed.emit()
	_big.host.set_process(false)
	var party := _big.host.party_host.party
	party.join(1, 1)
	party.player(1).name = "Leo"
	party.join(2, 2)
	party.player(2).name = "WWWWWWWWWW"
	_big.lobby.refresh()
	await _look(_big, screen, "big-lobby")
	(_big.lobby.find_child("Start", true, false) as Button).pressed.emit()
	await _steps(1)
	await _look(_big, screen, "big-setup")
	var more := _big.setup.find_child("More", true, false) as Button
	check(more != null, "the More button")
	if more != null:
		more.pressed.emit()
		await _look(_big, screen, "big-more")
		_big.more.back_chosen.emit()
		await _steps(1)
	(_big.setup.find_child("Start", true, false) as Button).pressed.emit()
	await _steps(1)
	await _walk_phases(party, screen, func() -> void: await _steps(1), _big, "big")
	_report(8)


## Looks at every kind of page the party goes through, and at the Pause card in its first game.
func _walk_phases(party: Party, screen: Array, step: Callable, root: Shell, who: String) -> void:
	var seen: Dictionary[int, bool] = {}
	var games := 0
	for i in MOST_STEPS:
		var phase := party.phase
		# Each of the party's two games has its own controls, so each is looked at.
		var key := phase * 10 + (games if phase == Party.Phase.GAME else 0)
		if not seen.has(key):
			seen[key] = true
			if phase == Party.Phase.GAME:
				await step.call()
			var number := str(games + 1) if phase == Party.Phase.GAME else ""
			await _look(root, screen, "%s-%s%s" % [who, PHASE_NAMES[phase], number])
		if phase == Party.Phase.END:
			break
		if phase == Party.Phase.GAME:
			games += 1
			if games == 1:
				Asks.take(party, Party.SCREEN if who == "big" else 1, Asks.What.PAUSE, party.turn)
				await step.call()
				await _look(root, screen, who + "-pause")
				Asks.take(party, Party.SCREEN if who == "big" else 1, Asks.What.GO_ON, party.turn)
				await step.call()
			# A game played to its end, so that the results stand.
			var result := Result.new()
			result.places.assign([1, 2])
			check(party.game_done(result), "the game is done")
		elif phase == Party.Phase.REWARD:
			party.next_step()
		elif phase == Party.Phase.CARD:
			for tick_i in CARD_PICTURES:
				await step.call()
				if party.phase != Party.Phase.CARD:
					break
		elif phase == Party.Phase.LOBBY:
			break
		else:
			party.next_step()
		await step.call()


func _walk_phone(screen: Array) -> void:
	_at_ipad_floor()
	NameFile.new().keep("Mia")
	shell = Shell.new()
	shell.kind = Shell.Kind.PHONE
	shell.safe = screen[1]
	await mount(shell, screen[0])
	await _look(shell, screen, "phone-title")
	await _settings(shell, screen, "phone")
	super.unmount()
	_at_ipad_floor()
	await _in_lobby(screen, 2, true, false)
	await _look(shell, screen, "phone-picker")
	var rename := _seen("ChangeName") as Button
	check(rename != null, "the button to change the name")
	if rename != null:
		rename.pressed.emit()
		await _look(shell, screen, "phone-name")
		(_seen("Back") as Button).pressed.emit()
		await _frames()
	await _done_picking()
	await _look(shell, screen, "phone-lobby")
	var step := func() -> void: await _heard()
	hosting.ask(Asks.What.START, hosting.party.turn)
	await _heard()
	await _walk_phases(hosting.party, screen, step, shell, "phone")
	_report(8)


func test_the_big_screen_on_an_ipad() -> void:
	await _walk_big(IPADS[0])


func test_the_big_screen_on_an_ipad_pro() -> void:
	await _walk_big(IPADS[1])


func test_the_big_screen_on_an_ipad_mini() -> void:
	await _walk_big(IPADS[2])


func test_a_players_ipad() -> void:
	await _walk_phone(IPADS[0])


func test_a_players_ipad_pro() -> void:
	await _walk_phone(IPADS[1])


func test_a_players_ipad_mini() -> void:
	await _walk_phone(IPADS[2])


func test_was_that_fun_on_an_ipad() -> void:
	_at_ipad_floor()
	for screen: Array in IPADS:
		var page := FunPage.new()
		await mount(page, screen[0])
		page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		page.lay_out(screen[1])
		page.show_page()
		page.set_process(false)
		await _look(page, screen, "phone-fun")
	_report(3)
