## What a town shows, as plain data by node path, so that two towns can be compared; and its queue run by hand.
## Meshes are told by what is in them, so that a mesh built twice for the same thing reads the same.
extends RefCounted

const Ahead := preload("res://scripts/town/town_ahead.gd")

const PAST_FADE_S := 1.0

static var _meshes: Dictionary[int, int] = {}


## Runs `pieces` pictures' worth of the view's queue, all of it when below 0. Either town: the lawns or the houses.
static func run(view: Node3D, pieces := -1) -> void:
	var ahead: Ahead = view.get("ahead")
	var left := pieces
	while left != 0 and ahead.is_processing():
		# One call is one picture's piece; by hand, so that a test can stop at any step without waiting.
		ahead._process(0.0)
		left -= 1


## Steps a page's fade of its standing town (0.4 s) to its end, so that the town is read as it stays, with no second
## waited. That the fade runs by itself is held by test_party_board_town.gd and test_party_lobby_town.gd.
static func faded(tree: SceneTree) -> void:
	# A town that stood in this picture starts its fade by the next.
	await tree.process_frame
	await tree.process_frame
	for tween: Tween in tree.get_processed_tweens():
		tween.custom_step(PAST_FADE_S)
	await tree.process_frame


static func of(view: Node3D) -> Dictionary:
	var camera: Camera3D = view.get("camera")
	var signs: Control = view.get("signs")
	var out := {"camera": camera.transform}
	_walk(view.get_node("Built"), "Built", out)
	for sign: Control in signs.get_children():
		# A sign no longer wanted stays hidden, to be used again.
		if sign.visible:
			var words: Array[String] = []
			for label: Label in sign.find_children("*", "Label", true, false):
				words.append(label.text)
			out["sign " + sign.name] = [sign.position, sign.size, words]
	return out


static func _walk(node: Node, path: String, out: Dictionary) -> void:
	# The warming specks stay deep under the ground, in whatever paint was warmed first.
	if node.name.begins_with("Warm"):
		return
	# The end's square stays hidden, to be used again.
	if node.name == "Square" and not (node as Node3D).visible:
		return
	var said: Array = []
	if node is Node3D:
		var at := node as Node3D
		said.append_array([at.transform, at.visible])
	if node is MeshInstance3D:
		said.append(_mesh((node as MeshInstance3D).mesh))
	if node is MultiMeshInstance3D:
		var many := (node as MultiMeshInstance3D).multimesh
		var shown := many.visible_instance_count if many.visible_instance_count >= 0 else many.instance_count
		for i in shown:
			said.append(many.get_instance_transform(i))
	if node is GeometryInstance3D and (node as GeometryInstance3D).material_override is ShaderMaterial:
		var paint := (node as GeometryInstance3D).material_override as ShaderMaterial
		said.append(paint.get_shader_parameter("winner"))
	out[path] = said
	for child in node.get_children():
		_walk(child, path + "/" + child.name, out)


static func _mesh(mesh: Mesh) -> int:
	# A house with no older floors has a part with nothing in it.
	if mesh == null:
		return 0
	var id := mesh.get_instance_id()
	if not _meshes.has(id):
		var all: Array = []
		for i in mesh.get_surface_count():
			all.append(mesh.surface_get_arrays(i))
		_meshes[id] = hash(all)
	return _meshes[id]


## Whether any corner of any mesh under the node is painted `ink`, or a statue's paint is told that winner color.
static func painted(node: Node, ink: Color) -> bool:
	# A house keeps empty nodes for the parts it does not show.
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var part := node as MeshInstance3D
		if part.material_override is ShaderMaterial:
			var told: Variant = (part.material_override as ShaderMaterial).get_shader_parameter("winner")
			return told == Vector4(ink.r, ink.g, ink.b, ink.a)
		var colors: PackedColorArray = part.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
		for color in colors:
			# Vertex colors are kept in 8 bits a channel.
			if absf(color.r - ink.r) < 0.01 and absf(color.g - ink.g) < 0.01 and absf(color.b - ink.b) < 0.01:
				return true
	return node.get_children().any(func(child: Node) -> bool: return painted(child, ink))


## Where the two differ, a few lines; none when they are the same.
static func differences(got: Dictionary, want: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in want:
		if not got.has(key):
			out.append("missing " + key)
		elif not _same(got[key], want[key]):
			out.append("other " + key)
	for key: String in got:
		if not want.has(key):
			out.append("extra " + key)
	return out.slice(0, 4)


# Places within the engine's rounding are the same place.
static func _same(got: Variant, want: Variant) -> bool:
	if got is Transform3D and want is Transform3D:
		var here: Transform3D = got
		var there: Transform3D = want
		return here.is_equal_approx(there)
	if got is Array and want is Array:
		var a: Array = got
		var b: Array = want
		return a.size() == b.size() and range(a.size()).all(func(i: int) -> bool: return _same(a[i], b[i]))
	return got == want
