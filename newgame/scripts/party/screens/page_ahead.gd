## What the next page of the party would make in its first picture that costs only the first time: the glyphs of its
## text at its own sizes and its heads as pictures. The page before it queues them and makes a little a picture. What
## is not done by then, the next page makes itself, so it never comes up with anything missing.
extends RefCounted

const Heads := preload("res://scripts/party/screens/player_heads.gd")
const HeadPicture := preload("res://scripts/toys/head_picture.gd")
const HeadLook := preload("res://scripts/toys/head_picture_look.gd")
const PlayerLook := preload("res://scripts/player_look.gd")

## One picture stops starting new work after this long. A piece takes under 0.6 ms on the PC this was measured on, so
## a picture's share stays under 1.5 ms there; a slower device does one piece a picture.
const BUDGET_US := 800
## Letters shaped as one piece: a new letter's first shape costs about 0.2 ms.
const LETTERS := 3


## Words a page will show, in the font and size it will show them in.
class Text:
	var font: Font
	var px: int
	var words: String

	func _init(text_font: Font, text_px: int, text_words: String) -> void:
		font = text_font
		px = text_px
		words = text_words


## The glyphs are kept with the font file, which the engine lets go with its last user; held here, the number font's
## are not lost between two pages that show numbers. By the file's path.
static var _files: Dictionary[String, Font] = {}

var _jobs: Array[Callable] = []
## Drops, for each head begun here, what of it is half painted.
var _begun: Array[Callable] = []


func add_texts(texts: Array[Text]) -> void:
	for text in texts:
		for at in range(0, text.words.length(), LETTERS):
			_jobs.append(_shape.bind(text.font, text.px, text.words.substr(at, LETTERS)))


## Words that are worked out as a piece of their own: working out a page's sizes measures text too, which the page
## that queues them is not to pay for in its first picture. `make` returns an Array[Text].
func add_later(make: Callable) -> void:
	_jobs.append(func() -> void:
		var texts: Array[Text] = make.call()
		add_texts(texts))


## The head of this look, `times` as large, gray for somebody away.
func add_head(look: PlayerLook, away: bool, times: int) -> void:
	_jobs.append(_queue_head.bind(look, away, times))


func left() -> int:
	return _jobs.size()


## One picture's share of what is queued.
func step() -> void:
	var from := Time.get_ticks_usec()
	while not _jobs.is_empty():
		var job: Callable = _jobs.pop_front()
		job.call()
		if Time.get_ticks_usec() - from >= BUDGET_US:
			return


## The page is going: what is queued is let go, and no head stays half painted. A finished head is kept.
func drop() -> void:
	_jobs.clear()
	for abandon in _begun:
		abandon.call()
	_begun.clear()


static func _shape(font: Font, px: int, letters: String) -> void:
	var file := (font as FontVariation).base_font
	_files[file.resource_path] = file
	font.get_string_size(letters, HORIZONTAL_ALIGNMENT_LEFT, -1, px)


# The bands of the picture go to the front, ahead of what was queued after this head. None where it is kept already.
func _queue_head(look: PlayerLook, away: bool, times: int) -> void:
	# As player_heads.for_look paints it, so that the page finds this very picture.
	var color := Heads.AWAY_COLOR if away else look.ink()
	var drawn := HeadLook.new(look.animal, look.face, look.hat)
	var steps := HeadPicture.steps(color, drawn, false, times)
	if not steps.is_empty():
		_begun.append(HeadPicture.abandon.bind(color, drawn, false, times))
	for i in range(steps.size() - 1, -1, -1):
		_jobs.push_front(steps[i].run)
