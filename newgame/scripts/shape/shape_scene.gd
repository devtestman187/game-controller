## The Shape Race screen and its play loop: choose a puzzle, 3-2-1, play, the end card. It connects the parts that
## show a round (shape_view, shape_marks, shape_clock), the controls (shape_pad) and the other screens, all placed by
## the round's shape_fit (shape_layout before the first round); shape_flow says which screen shows.
extends Node3D

## The start page's contract (scripts/start.gd): finished is sent when a round's end card shows. back_requested asks
## for the start page, from the Back on the choice; the Back on the end card goes to the choice.
signal finished
signal back_requested
## A party's round: its "Pause", and whether the picture was finished in time, as the round ends and again once its end
## card has stood.
signal pause_asked
signal party_decided(finished: bool)
signal party_over(finished: bool)

## How long a party's end card stands before the results, in seconds: time to read its two lines.
const PARTY_CARD_S := 3.0

const Flags := preload("res://scripts/flags.gd")
const Graphics := preload("res://scripts/graphics.gd")
const SafeArea := preload("res://scripts/safe_area.gd")
const Puzzle := preload("res://scripts/shape/shape_puzzle.gd")
const Loader := preload("res://scripts/shape/shape_loader.gd")
const Layout := preload("res://scripts/shape/shape_layout.gd")
const Fit := preload("res://scripts/shape/shape_fit.gd")
const ShapeDevice := preload("res://scripts/shape/shape_device.gd")
const Device := preload("res://scripts/device.gd")
const Round := preload("res://scripts/shape/shape_round.gd")
const Pad := preload("res://scripts/shape/shape_pad.gd")
const ShapeButton := preload("res://scripts/shape/shape_button.gd")
const View := preload("res://scripts/shape/shape_view.gd")
const Marks := preload("res://scripts/shape/shape_marks.gd")
const Clock := preload("res://scripts/shape/shape_clock.gd")
const Flow := preload("res://scripts/shape/shape_flow.gd")
const Choice := preload("res://scripts/shape/shape_choice.gd")
const Count := preload("res://scripts/shape/shape_count.gd")
const End := preload("res://scripts/shape/shape_end.gd")
const Finale := preload("res://scripts/shape/shape_finale.gd")
const Done := preload("res://scripts/shape/shape_done.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const JoinParty := preload("res://scripts/join/join_party.gd")
const Constants := preload("res://scripts/shape/shape_constants.gd")
const GraphicsFile := preload("res://scripts/graphics_file.gd")
const Tuning := preload("res://scripts/shape/shape_tuning.gd")
const TuningPage := preload("res://scripts/shape/shape_tuning_page.gd")
const Style := preload("res://scripts/style.gd")
const Celebration := preload("res://scripts/shape/shape_celebration.gd")
const FarText := preload("res://scripts/shape/shape_far_text.gd")

## Back's word as a share of its height: over the readability floor on a phone and a TV, and narrow enough for it.
const BACK_FONT_SHARE := 0.42

## Where the sliders' values are kept; tests put a fake in its place before the scene enters the tree.
var tuning_file: GraphicsFile
var tuning := Tuning.new()
var tuning_page := TuningPage.new()
var flags: Flags
## The graphics choices; set before the scene enters the tree, else the saved ones are read.
var graphics: Graphics
## Replaces the safe area (safe_area.gd) in tests.
var safe: Variant = null
## Replaces the phone test (shape_device.gd) in tests and pictures.
var phone: Variant = null
## Replaces the TV test (device.gd) in tests.
var tv: Variant = null
## The player's toy, set before entering the tree where a party has one; else the look kept on this device, or a new
## player's.
var player_look: PlayerLook
## A party's Shape Race when set before entering the tree: this puzzle straight to its count, in this many seconds,
## with no choice, Again or Back, and party_over once its end card has stood.
var party_puzzle := ""
var party_time_s := 0.0
## In a party: whether a finger can press this screen, so that it gets a "Pause".
var finger := false
## The scene's own time, for what moves on the screen.
var time_s := 0.0
## While on, no time passes for the round or its count and no press counts; the picture stays. A new round, and
## leaving, end it.
var paused := false:
	set(on):
		paused = on
		pad.touch.paused = on
		pad.keys.paused = on
		finale.paused = on
## The round on the screen, or null before the first pick.
var game: Round
## That round's frames and zoom, fitted once when it is dealt.
var fit: Fit
## Built on entering, once the shadows choice is known.
var view: View
## Built on entering, in the player's look.
var marks: Marks
var clock := Clock.new()
var pad := Pad.new()
var flow := Flow.new()
var choice := Choice.new()
var count := Count.new()
var ending := End.new()
var finale := Finale.new()
var celebration := Celebration.new()
## A running puzzle's own way out, for a phone with no system Back. The other screens have theirs.
var back := Style.button("Back")
## What is left of a party's end card; 0 or less once the party was told.
var _card_left_s := 0.0


func _ready() -> void:
	if phone == null:
		phone = ShapeDevice.here()
	if tv == null:
		tv = Device.is_tv()
	pad.tv = tv
	_add_pad_ok()
	if tuning_file == null:
		tuning_file = GraphicsFile.new("user://shape_tuning.json")
	tuning = Tuning.from_text(tuning_file.read())
	_see_through()
	if graphics == null:
		graphics = Graphics.new()
	graphics.use_flags(flags if flags != null else Flags.parse([]))
	graphics.apply(get_viewport())
	view = View.new(graphics.shadows())
	if player_look == null:
		player_look = _kept_look()
	marks = Marks.new(player_look)
	for node: Node in [view, marks, clock, pad, count, ending, choice, tuning_page, finale, celebration, back]:
		add_child(node)
	# No focus: the remote's and the keys' OK grabs, and cannot leave by accident.
	back.name = "BackFromPuzzle"
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(choose if party_puzzle == "" else pause_asked.emit)
	choice.picked.connect(pick)
	choice.back.pressed.connect(back_requested.emit)
	choice.tune.pressed.connect(_open_tuning)
	tuning_page.changed.connect(func() -> void: tuning_file.write(tuning.to_text()))
	tuning_page.back_pressed.connect(_close_tuning)
	ending.again_pressed.connect(func() -> void: pick(game.board.puzzle.id))
	ending.back_pressed.connect(choose)
	finale.over.connect(_show_card)
	_layout()
	if party_puzzle == "":
		choose()
		return
	back.text = "Pause"
	ending.drop_buttons()
	pick(party_puzzle)


func _enter_tree() -> void:
	get_viewport().size_changed.connect(_layout)


func _exit_tree() -> void:
	get_viewport().size_changed.disconnect(_layout)
	graphics.restore()


func choose() -> void:
	paused = false
	flow.choose()
	_show_screen()
	celebration.join()
	choice.focus("" if game == null else game.board.puzzle.id)


func _open_tuning() -> void:
	flow.tune()
	_show_screen()
	tuning_page.open(tuning)


func _close_tuning() -> void:
	choose()
	choice.tune.grab_focus()


## For the start page's Back (start.gd): does what the screen's own Back does, and true when it did. The choice's
## Back leaves, so that is left to the start page. The ending's short animation goes back to the choice, as play does.
func go_back() -> bool:
	if flow.screen == Flow.Screen.TUNE:
		_close_tuning()
		return true
	if flow.screen in [Flow.Screen.COUNT, Flow.Screen.PLAY, Flow.Screen.ENDING, Flow.Screen.END]:
		choose()
		return true
	return false


## A new round of this puzzle, after the count. A puzzle whose file cannot be read gives the next one that can; with
## none, nothing starts and the choice page stays up.
func pick(puzzle_id: String) -> void:
	var puzzle := Loader.new().load_next(puzzle_id)
	if puzzle == null:
		return
	_deal(puzzle)
	flow.count_down()
	count.show_number(flow.number())
	_show_screen()


## A new round that plays at once, with no count.
func start(puzzle: Puzzle) -> void:
	_deal(puzzle)
	flow.play()
	_show_screen()


func _process(delta: float) -> void:
	# Under a party's Pause the ending and its card wait as well.
	if paused and party_puzzle != "":
		return
	time_s += delta
	# Before the ending's own step, so that a skip at its end starts from this picture.
	celebration.step(delta)
	# After time up the toy still claps beside the card.
	if flow.screen == Flow.Screen.END and marks.visible:
		marks.show_round(game, time_s)
	if flow.screen == Flow.Screen.COUNT and not paused:
		if flow.step(delta):
			_show_screen()
		else:
			count.show_number(flow.number())
			show_state()
	elif flow.screen == Flow.Screen.ENDING:
		finale.step(delta)
	elif flow.screen == Flow.Screen.END and _card_left_s > 0.0:
		_card_left_s -= delta
		if _card_left_s <= 0.0:
			# The results come up over this screen, and the card would lie on them.
			ending.hide()
			party_over.emit(game.phase == Round.Phase.FINISHED)
	elif flow.screen == Flow.Screen.PLAY and not paused:
		game.step(delta, pad.read(delta))
		show_state()
		if game.phase != Round.Phase.PLAYING:
			_end()


func show_state() -> void:
	# After a finished picture the reveal stands on the board, and no flat piece may come back under it.
	if not celebration.owns_board():
		view.show_lies(game.board, game.phase == Round.Phase.PLAYING)
	marks.show_round(game, time_s)
	if game.board.held >= 0 and not celebration.owns_board():
		view.lift(game.board.held, marks.toy.piece_scale, marks.toy.shadow_offset)
	if not celebration.owns_board():
		# No inks, no frame: nobody takes a piece after the round.
		var inks := [player_look.ink()] if game.phase == Round.Phase.PLAYING else []
		view.show_shelf(game.board, PackedColorArray(inks), time_s)
	clock.show_time(game.time_left_s, game.warning(), time_s)
	pad.show_state(game.board.held >= 0)


func _deal(puzzle: Puzzle) -> void:
	paused = false
	var size := get_viewport().get_visible_rect().size
	# A copy, so that a slider moved later counts from the next puzzle on.
	var values := Tuning.from_text(tuning.to_text())
	if party_time_s > 0.0:
		values.clock_s = party_time_s
	# A TV draws no stick, so it keeps no room for one.
	fit = Fit.of(puzzle, size, SafeArea.of(get_viewport(), safe), phone, 1.0 if tv else values.stick_size)
	# One of the starts the puzzle checker proves, so no round gets a layout nobody has checked.
	var rng := RandomNumberGenerator.new()
	rng.seed = randi_range(0, Constants.TRAY_START_COUNT - 1)
	game = Round.new(puzzle, rng, fit, values)
	print(game.board.tuning.log_line(puzzle.id))
	# Before the board is built anew, so that the last picture leaves the old one.
	celebration.prepare(puzzle.id, fit.board_frame.get_center())
	view.show_puzzle(puzzle, fit)
	_layout()


## A finished picture goes through the ending step; time up has no winner and no ending.
func _end() -> void:
	party_decided.emit(game.phase == Round.Phase.FINISHED)
	marks.end(Marks.PLAYER if game.phase == Round.Phase.FINISHED else -1)
	if game.phase != Round.Phase.FINISHED:
		_show_card()
		return
	flow.celebrate()
	_show_screen()
	var done := Done.of(game, Marks.PLAYER, player_look.ink())
	celebration.begin(done, game.board.puzzle, view)
	_keep_model_in_view()
	finale.begin(done)


## The finished model may reach past the picture: it keeps to what both the round's view and the closest one show.
func _keep_model_in_view() -> void:
	var size := get_viewport().get_visible_rect().size
	var home := Rect2(-fit.layout.origin / fit.layout.px_per_unit, size / fit.layout.px_per_unit)
	celebration.reveal.keep_in(view.close_shows().intersection(home))


## The results are up over this screen: a finale still running and the card are gone, and take no press and no time.
func leave_ending() -> void:
	if flow.screen == Flow.Screen.ENDING:
		_show_card()
	_card_left_s = 0.0
	ending.hide()


func _show_card() -> void:
	celebration.skip()
	flow.finish()
	_show_screen()
	var done := game.phase == Round.Phase.FINISHED
	ending.show_end(done, game.finish_time_s if done else game.limit_s)
	_card_left_s = PARTY_CARD_S if party_puzzle != "" else 0.0
	finished.emit()


## Shows the parts of the screen flow is on. Whatever was held on the last one is let go, so that no press crosses
## from one screen to the next.
func _show_screen() -> void:
	var screen := flow.screen
	var playing := screen == Flow.Screen.PLAY
	pad.touch.release_all()
	pad.keys.release_all()
	pad.visible = playing
	choice.visible = screen == Flow.Screen.CHOOSE
	tuning_page.visible = screen == Flow.Screen.TUNE
	count.visible = screen == Flow.Screen.COUNT
	ending.visible = screen == Flow.Screen.END
	if screen != Flow.Screen.ENDING:
		finale.cancel()
	view.visible = screen != Flow.Screen.CHOOSE and screen != Flow.Screen.TUNE
	# The end card stands in the tray's place, and the tray's frame would show round it. In the ending the tray is
	# already empty and only the picture stays.
	view.tray.visible = screen != Flow.Screen.ENDING and screen != Flow.Screen.END
	# The celebration takes a finished board over; after time up the toy stays on it.
	marks.visible = playing or screen == Flow.Screen.COUNT or (
		screen == Flow.Screen.END and game.phase == Round.Phase.TIME_UP)
	clock.visible = playing
	# A party's "Pause" also stays over the end card and the results on it.
	var over := party_puzzle != "" and screen == Flow.Screen.END
	back.visible = (playing or screen == Flow.Screen.COUNT or over) and not tv and (party_puzzle == "" or finger)
	celebration.show_screen(screen)
	if game != null:
		show_state()


static func _kept_look() -> PlayerLook:
	var kept := JoinParty.saved_look()
	return PlayerLook.new() if kept == null else kept.own_look()


## The controls lie over the picture and its shelf, so their faces let both through. Back is a card button.
func _see_through() -> void:
	for button: ShapeButton in [pad.grab, pad.turn_ccw, pad.turn_cw]:
		button.see_through()
	clock.see_through(ShapeButton.SEE_ALPHA)
	for state: String in ["normal", "hover", "pressed"]:
		var box := back.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		box.bg_color.a = ShapeButton.HELD_ALPHA if state == "pressed" else ShapeButton.SEE_ALPHA
		back.add_theme_stylebox_override(state, box)


## A TV remote or pad's OK can arrive as joypad button A, which the engine's own list may lack (as start.gd).
func _add_pad_ok() -> void:
	var ok := InputEventJoypadButton.new()
	ok.button_index = JOY_BUTTON_A
	ok.device = -1
	if not InputMap.action_has_event("ui_accept", ok):
		InputMap.action_add_event("ui_accept", ok)


func _layout() -> void:
	var size := get_viewport().get_visible_rect().size
	var area := SafeArea.of(get_viewport(), safe)
	if fit != null:
		fit.relay(size, area)
	var layout := Layout.of(size, area) if fit == null else fit.layout
	var far_px := 0 if party_puzzle == "" else FarText.least_px(size, area, phone)
	FarText.grow(layout, far_px, BACK_FONT_SHARE)
	# Back may have grown over the clock under it.
	if fit != null:
		layout.clock_under_back(Layout.MARGIN * layout.back.size.y)
	view.fit(size, layout, area)
	celebration.frame(size, layout)
	clock.place(layout.clock)
	pad.touch.floating = game == null or game.board.tuning.floating_stick
	pad.place(layout)
	if far_px > pad.grab.label.get_theme_font_size("font_size"):
		pad.grab.label.add_theme_font_size_override("font_size", far_px)
	choice.place(size, area)
	tuning_page.place(size, area)
	count.lay_out_count(size, area)
	ending.place(layout.tray)
	back.add_theme_font_size_override("font_size", maxi(far_px, roundi(layout.back.size.y * BACK_FONT_SHARE)))
	back.position = layout.back.position
	back.size = layout.back.size
