## Where a set can be chosen at a big screen while a party exists: nowhere. Back from the lobby ends hosting and leads to
## the title's Settings, and the next lobby there tells its phones the choice.
extends "res://tests/party_whole_case.gd"

const ColorHelp := preload("res://scripts/party/color_help.gd")


func test_the_way_to_the_setting_closes_the_party_and_the_next_one_tells_the_choice() -> void:
	await open_big(Page.Kind.TV)
	eq(seen(big, "Settings"), null, "no Settings in the lobby")
	var first := await add_phone("Mia")
	eq(first.joining.phone.player.client.party().colors, 0, "off at first")
	check(big.go_back(), "from the lobby to the title")
	await settle()
	eq(big.host, null, "the party is closed")
	(seen(big, "Settings") as Button).pressed.emit()
	await settle()
	(seen(big, "color_help_2") as Button).pressed.emit()
	await settle()
	check(big.go_back(), "from Settings to the title")
	await settle()
	phones.clear()
	(seen(big, "Host") as Button).pressed.emit()
	await settle()
	check(big.host != null, "a lobby again")
	big.host.set_process(false)
	var again := await add_phone("Leo")
	eq(again.joining.phone.player.client.party().colors, 2, "the choice")
	eq(ColorHelp.saved(), 2, "saved at the big screen")
