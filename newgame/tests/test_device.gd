## What the release Android apps (phone, tablet, TV: their GameActivity) do apart from the test apps: Back on the title
## puts them in the background, and "Test pages" stands in Settings. Java is a fake of the few calls made.
extends "res://tests/case.gd"

const Device := preload("res://scripts/device.gd")
const Start := preload("res://scripts/start.gd")

const RELEASE := "com.thumbparty.godothost.GameActivity"
const STEP0 := "com.thumbparty.godothost.TestGodotActivity"
const HOSTED := "com.thumbparty.godothost.HostGodotActivity"


class FakeRunnable extends RefCounted:
	var work: Callable

	func run() -> void:
		work.call()


class FakeActivity extends RefCounted:
	var class_said := ""
	## What Android answers to moveTaskToBack.
	var moves := true
	var asked: Array[bool] = []
	var on_ui := 0

	func getLocalClassName() -> String:
		return class_said

	func runOnUiThread(runnable: Object) -> void:
		on_ui += 1
		runnable.call("run")

	func moveTaskToBack(non_root: bool) -> bool:
		asked.append(non_root)
		return moves


class FakeRuntime extends RefCounted:
	var activity: FakeActivity

	func getActivity() -> Object:
		return activity

	func createRunnableFromGodotCallable(work: Callable) -> Object:
		var runnable := FakeRunnable.new()
		runnable.work = work
		return runnable


var _real: Callable = Device.android_runtime
var _quits := 0


func unmount() -> void:
	super()
	Device.android_runtime = _real
	_quits = 0


func _in_app(activity_class: String, moves := true) -> FakeActivity:
	var runtime := FakeRuntime.new()
	runtime.activity = FakeActivity.new()
	runtime.activity.class_said = activity_class
	runtime.activity.moves = moves
	Device.android_runtime = func() -> Object: return runtime
	return runtime.activity


func _quit() -> void:
	_quits += 1


func test_the_release_app_goes_to_the_background_on_the_ui_thread() -> void:
	var activity := _in_app(RELEASE)
	Device.leave(_quit)
	await settle()
	# true: also where the activity is not the task's first.
	eq(activity.asked, [true] as Array[bool], "moveTaskToBack")
	eq(activity.on_ui, 1, "on the UI thread")
	eq(_quits, 0, "and the engine stays")


func test_the_test_apps_quit_as_before() -> void:
	for activity_class: String in [STEP0, HOSTED]:
		var activity := _in_app(activity_class)
		_quits = 0
		Device.leave(_quit)
		await settle()
		eq(_quits, 1, "quits, " + activity_class)
		eq(activity.asked.size(), 0, "not moved, " + activity_class)


func test_off_android_it_quits() -> void:
	Device.android_runtime = func() -> Object: return null
	Device.leave(_quit)
	eq(_quits, 1, "quits at once")


func test_a_refused_move_quits_as_before() -> void:
	var activity := _in_app(RELEASE, false)
	Device.leave(_quit)
	await settle()
	eq(activity.asked.size(), 1, "it was asked")
	eq(_quits, 1, "quits")


func test_test_pages_stand_in_settings_in_the_release_app_only() -> void:
	for activity_class: String in [RELEASE, STEP0, HOSTED]:
		_in_app(activity_class)
		eq(Device.test_pages_in_settings.call(), activity_class == RELEASE, activity_class)


func test_back_with_nothing_behind_puts_the_release_app_in_the_background() -> void:
	var activity := _in_app(RELEASE)
	var page: Start = (load("res://scenes/start.tscn") as PackedScene).instantiate()
	page.args = PackedStringArray()
	await mount(page, Vector2i(844, 390))
	page.quit_app = _quit
	page.go_back()
	await settle()
	eq(activity.asked.size(), 1, "moved to the background")
	eq(_quits, 0, "no quit")
