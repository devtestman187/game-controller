## What is wrong with one page at a tablet's size: a button outside the safe area, two buttons over each other, a
## button under 44 points, and what readability.gd finds in the words. Sizes are the screen's own px.
extends RefCounted

const Readability := preload("res://tests/readability.gd")

## 44 points on a screen of 2 px to the point, as every iPad has.
const LEAST_TOUCH_PX := 88.0
## A button over most of the screen is a "press anywhere" catcher, which may lie under other buttons.
const CATCHER_SHARE := 0.6
## What rounding may move an edge by.
const ROUNDING_PX := 2.0


static func faults(root: Node, screen: Vector2, safe: Rect2) -> Array[String]:
	var out: Array[String] = []
	out.assign(Readability.check(root, screen).faults)
	var seen: Array[BaseButton] = []
	for node: Node in root.find_children("*", "BaseButton", true, false):
		var button := node as BaseButton
		if button.is_visible_in_tree() and not button.is_queued_for_deletion():
			var box := _box(button)
			if box.get_area() < screen.x * screen.y * CATCHER_SHARE:
				seen.append(button)
	for i in seen.size():
		var box := _box(seen[i])
		var who := String(seen[i].name)
		if not safe.grow(ROUNDING_PX).encloses(box):
			out.append("%s: outside the safe area %s" % [who, box])
		if minf(box.size.x, box.size.y) < LEAST_TOUCH_PX:
			out.append("%s: button %s under %d px" % [who, box.size.round(), LEAST_TOUCH_PX])
		for j in range(i + 1, seen.size()):
			var other: BaseButton = seen[j]
			if box.grow(-ROUNDING_PX).intersects(_box(other).grow(-ROUNDING_PX)) \
					and not seen[i].is_ancestor_of(other) and not other.is_ancestor_of(seen[i]):
				out.append("%s: overlaps %s" % [who, other.name])
	return out


static func _box(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)
