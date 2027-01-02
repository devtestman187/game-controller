## What the app reads before its title can be on the screen, and the names start.gd and the title front share. A file
## the list or the front brings in keeps the title waiting on a TV, so nothing of the party's pages, the race or Shape
## Race belongs here (test_start_title_list.gd).
extends RefCounted

## The title in front of the game, loaded by name once its code is in.
const FRONT := "res://scripts/title/title_front.gd"
## Read on a thread behind the faces, leaves first, so that the bar follows.
const PATHS: Array[String] = [
	"res://scripts/party/screens/title_page.gd",
	"res://scripts/title/title_name.gd",
	"res://scripts/title/title_world.gd",
	FRONT,
]
## The title's music, read on a thread once the title stands; not in PATHS, which are read before it.
const MUSIC := "res://scripts/title/title_music.gd"
## The two buttons of the title that are no way in: what the front says when one was pressed before the game was in.
const SETTINGS := &"settings"
const TEST_PAGES := &"test_pages"
