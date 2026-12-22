## Base of every test file: checks, and scenes mounted at a given size.
extends RefCounted

const SIZES: Array[Vector2i] = [Vector2i(844, 390), Vector2i(1280, 800), Vector2i(1920, 1080)]

var tree: SceneTree
var checks := 0
var failures: Array[String] = []
var _mounted: Array[Node] = []


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures.append(what)


func eq(got: Variant, want: Variant, what: String) -> void:
	check(typeof(got) == typeof(want) and got == want, "%s: got %s, want %s" % [what, got, want])


## Adds the node to a viewport of that size and waits for the layout.
func mount(node: Node, size: Vector2i) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.add_child(node)
	tree.root.add_child(vp)
	_mounted.append(vp)
	await settle()
	return vp


func settle() -> void:
	for i in 3:
		await tree.process_frame


func unmount() -> void:
	for n in _mounted:
		# Out of the tree at once, so what a scene puts back on leaving cannot land in the next test.
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		n.queue_free()
	_mounted.clear()
