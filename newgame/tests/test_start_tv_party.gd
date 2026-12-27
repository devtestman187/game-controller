## A TV never reads the phone's part: not behind its title, and not to open, host and end a party. A phone and a
## tablet read it as before and join with it.
extends "res://tests/case.gd"

const CodeAhead := preload("res://scripts/code_ahead.gd")
const TitleFront := preload("res://scripts/title/title_front.gd")
const NameFile := preload("res://scripts/party/name_file.gd")

## What a TV does not show: a phone's pages in a party, and the two test pages (read when opened).
const NOT_ON_A_TV: Array[String] = [
	"res://scripts/party/screens/phone_page.gd", "res://scripts/party/screens/phone_gate.gd",
	"res://scenes/join.tscn", "res://scenes/speed.tscn",
]


func unmount() -> void:
	super()
	TitleFront.default_kind = TitleFront.own_kind


func test_the_tvs_list_leaves_out_the_phones_part_and_the_test_pages() -> void:
	var tv: Array[String] = CodeAhead.pages(true)
	var want := CodeAhead.PAGES.filter(func(path: String) -> bool: return not NOT_ON_A_TV.has(path))
	eq(tv, want, "the TV's list")
	eq(CodeAhead.PAGES.size() - tv.size(), 4, "left out")
	eq(CodeAhead.pages(false), CodeAhead.PAGES, "phones and tablets keep the whole list")
	eq(CodeAhead.PAGES.has("res://scripts/party/screens/phone_gate.gd"), true, "the gate is read ahead for them")


func test_the_title_reads_the_list_of_its_kind_of_device() -> void:
	for kind: TitleFront.Kind in [TitleFront.Kind.TV, TitleFront.Kind.PHONE, TitleFront.Kind.BIG]:
		TitleFront.default_kind = func() -> TitleFront.Kind: return kind
		var reader: CodeAhead = TitleFront.own_reader.call()
		# The reader's paths are its own; no public way to ask.
		eq(reader.get("_paths"), CodeAhead.pages(kind == TitleFront.Kind.TV), "kind %d" % kind)


func test_a_tv_opens_hosts_and_ends_a_party_without_the_phones_part() -> void:
	var out: Array = []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--script", "res://tests/tv_party_probe.gd"], out, true)
	var said := "".join(out)
	eq(code, 0, "the probe ran")
	for step: String in ["before", "hosting", "ended"]:
		check(said.contains("PROBE %s done" % step), "step %s reached" % step)
	check(said.contains("PROBE hosting=true"), "a lobby that hosts")
	check(said.contains("PROBE ended=true"), "the party ended, back on the title")
	var loaded := said.split("\n", false)
	for line: String in loaded:
		check(not line.contains(" loaded "), line.strip_edges())
	check(not said.contains("SCRIPT ERROR"), "no script error:\n" + said)


func test_a_phone_and_a_tablet_still_join() -> void:
	for kind: NetPartyPage.Kind in [NetPartyPage.Kind.PHONE, NetPartyPage.Kind.BIG]:
		NameFile.new().keep("Ada")
		var page := NetPartyPage.new()
		page.kind = kind
		await mount(page, SIZES[0])
		page.asked.emit(&"join")
		await settle()
		check(joining(page).phone != null, "the phone's page is up, kind %d" % kind)
		unmount()
