## User flags (after "--"): --scene=<name> --seconds=<n> --quit --scale=<0.5..1.0> --msaa=<0|2|4> --work-ms=<n>
## --shadows=<0|1> --rules=rally --fps=<60|max> --host-paces --timers --moves=<0|1> --shots=<folder>
## --parts=<a,b> --rest --shot=<folder> (the same as --shots). A bad value keeps the default and adds one line to errors.
extends RefCounted

const Flags := preload("res://scripts/flags.gd")

var scene := ""
var seconds := 300
var quit := false
var scale := 1.0
var msaa := 2
var work_ms := 4
var shadows := true
## "rally" runs the real Rally rules in place of the stand-in loop.
var rules := ""
## "60" or "max" from --fps; empty leaves the saved choice (graphics.gd).
var fps := ""
## The flags that were set on the command line with a good value, so they win over saved graphics choices.
var given: Array[String] = []
var errors: Array[String] = []
## True when the phone app started the pages (it passes its two feed flags).
var embedded := false
## True when the app around the game sets the display's frame rate itself (the iPhone host).
var host_paces := false
## True when the host's race prints its speed line every 5 s (race_timers.gd).
var timers := false
## Whether the trophy houses' prizes move (the speed trial measures both ways).
var moves := true
## Where the speed trial saves its pictures; empty for none.
var shots := ""
## The speed trial's parts to run; empty for all of them.
var parts := PackedStringArray()
## The title's speed trial measures the standing title, with no show.
var rest := false


static func parse(args: PackedStringArray) -> Flags:
	var f := Flags.new()
	for a in args:
		f._take(a)
	return f


# --feed-port and --feed-token: the phone app always passes them. There is no feed here, so only who started us is noted.
func _take(arg: String) -> void:
	var eq := arg.find("=")
	var key := arg if eq < 0 else arg.left(eq)
	var value := "" if eq < 0 else arg.substr(eq + 1)
	var errors_before := errors.size()
	match key:
		"--scene" when value != "":
			scene = value
		"--seconds" when value.is_valid_int() and value.to_int() > 0:
			seconds = value.to_int()
		# The switches without a value: each is the variable of the same name.
		"--quit", "--rest", "--host-paces", "--timers" when eq < 0:
			set(key.trim_prefix("--").replace("-", "_"), true)
		"--scale" when value.is_valid_float() and value.to_float() >= 0.5 and value.to_float() <= 1.0:
			scale = value.to_float()
		"--msaa" when value in ["0", "2", "4"]:
			msaa = value.to_int()
		"--work-ms" when value.is_valid_int() and value.to_int() >= 0:
			work_ms = value.to_int()
		"--shadows" when value in ["0", "1"]:
			shadows = value == "1"
		"--rules" when value == "rally":
			rules = value
		"--fps" when value in ["60", "max"]:
			fps = value
		"--moves" when value in ["0", "1"]:
			moves = value == "1"
		"--shots", "--shot" when value != "":
			shots = value
		"--parts" when value != "":
			parts = value.split(",", false)
		"--feed-port", "--feed-token":
			embedded = true
		_:
			errors.append("bad flag ignored: " + arg)
	if errors.size() == errors_before:
		given.append(key)
