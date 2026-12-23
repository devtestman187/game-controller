## What one row of the sliders panel stands for: a value of race_options.gd, the steps it can take and how each
## reads. The control itself is big_slider.gd.
extends RefCounted

const Options := preload("res://scripts/race/race_options.gd")

## The name of the value in race_options.gd and in the saved file.
var key: String
## The row's label.
var words: String
## Lowest first.
var values: PackedFloat64Array
var texts: PackedStringArray
## True when only one of the steps is a value: a saved number between two of them is a bad one, not a near one.
var picks_only := false


func _init(option_key: String, label_words: String, steps: PackedFloat64Array, step_texts: PackedStringArray) -> void:
	key = option_key
	words = label_words
	values = steps
	texts = step_texts


## The step nearest to the options' value.
func index_in(options: Options) -> int:
	var value: float = options.get(key)
	var nearest := 0
	for i in values.size():
		if absf(values[i] - value) < absf(values[nearest] - value):
			nearest = i
	return nearest


## Sets the options' value to that step; past either end it takes the end.
func put(options: Options, index: int) -> void:
	var value := values[clampi(index, 0, values.size() - 1)]
	# The help is one of the rules' numbered kinds, the other values are fractions.
	if typeof(options.get(key)) == TYPE_INT:
		options.set(key, int(value))
	else:
		options.set(key, value)
