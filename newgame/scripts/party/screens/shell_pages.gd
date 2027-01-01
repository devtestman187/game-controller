## How every gate puts a page over the shell and takes it away. The gate keeps the page: it has it in hand before the
## page is opened, as the shell places what it finds there, and forgets it once it is closed.
extends RefCounted


## Over everything the shell has, as large as the screen.
static func open(shell: Control, page: Control) -> void:
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_child(page)


## The first of a gate's pages that is seen; null where none is. One that is not open is null.
static func in_front(pages: Array[Control]) -> Control:
	for page in pages:
		if page != null and page.is_visible_in_tree():
			return page
	return null


## Out of the tree at once, so that no press and no picture reaches it any more; freed after this one.
static func close(node: Node) -> void:
	node.get_parent().remove_child(node)
	node.queue_free()
