## One sheet of the picking page's folder: the tiles of one choice, four in a row. Each tile shows its choice on the
## player's own head, or the color itself.
extends Control

signal tapped(index: int)

const Cell := preload("res://scripts/party/screens/look_cell.gd")
const Builder := preload("res://scripts/party/screens/look_builder.gd")
const PlayerLook := preload("res://scripts/player_look.gd")
const PlayerColors := preload("res://scripts/player_colors.gd")
const CarParts := preload("res://scripts/car_hats_and_places.gd")
const Limits := preload("res://scripts/limits.gd")

## What a sheet picks, in the tabs' order.
enum Kind { COLOR, ANIMAL, FACE, HAT }

const NAMES: Array[String] = ["Color", "Animal", "Face", "Hat"]
const COLUMNS := 4
## The largest a head is painted, in heads' own sizes.
const MOST_TIMES := 3

var kind: Kind
var cells: Array[Cell] = []


func _init(sheet_kind := Kind.COLOR) -> void:
	kind = sheet_kind
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in count(kind):
		var cell := Cell.new()
		cell.name = "%s%d" % [NAMES[kind], i]
		cell.pressed.connect(tapped.emit.bind(i))
		add_child(cell)
		cells.append(cell)


static func count(sheet_kind: Kind) -> int:
	return [Limits.PLAYER_COLORS, PlayerLook.ANIMALS.size(), PlayerLook.FACES.size(),
		CarParts.PICKABLE_HATS.size()][sheet_kind]


## Which tile of this kind the look has chosen.
static func chosen_of(sheet_kind: Kind, look: PlayerLook) -> int:
	match sheet_kind:
		Kind.COLOR:
			return look.color
		Kind.ANIMAL:
			return PlayerLook.ANIMALS.find(look.animal)
		Kind.FACE:
			return PlayerLook.FACES.find(look.face)
	return maxi(CarParts.PICKABLE_HATS.find(look.hat), 0)


## The look with this kind's choice number `index`.
static func with_choice(sheet_kind: Kind, look: PlayerLook, index: int) -> PlayerLook:
	var out := look.copy()
	match sheet_kind:
		Kind.COLOR:
			out.color = index
		Kind.ANIMAL:
			out.animal = PlayerLook.ANIMALS[index]
		Kind.FACE:
			out.face = PlayerLook.FACES[index]
		Kind.HAT:
			out.hat = CarParts.PICKABLE_HATS[index]
	return out


## The head that stands for a choice: animals smile with no hat, faces wear none, hats sit on the own animal and face.
static func head_of(sheet_kind: Kind, look: PlayerLook, index: int) -> PlayerLook:
	var out := with_choice(sheet_kind, look, index)
	if sheet_kind == Kind.ANIMAL:
		out.face = PlayerLook.FACES[0]
	if sheet_kind == Kind.ANIMAL or sheet_kind == Kind.FACE:
		out.hat = CarParts.NO_HAT
	return out


## Puts the tiles into `inside`, all of one size whether the sheet has six or eight.
func place(inside: Rect2, gap: Vector2, area: Rect2) -> void:
	var rows := ceili(float(Limits.PLAYER_COLORS) / COLUMNS)
	var tile := ((inside.size - gap * Vector2(COLUMNS - 1, rows - 1)) / Vector2(COLUMNS, rows)).floor()
	for i in cells.size():
		var at := inside.position + (tile + gap) * Vector2(i % COLUMNS, i / COLUMNS)
		cells[i].place(Rect2(at, tile), area)


## `holders` says for each color the look of the other player who has it, or null. Colors show only those heads. The
## heads come from `builder`; a sheet that is not open yet gets theirs after everything else, at their own small size.
func show_choices(look: PlayerLook, holders: Array[PlayerLook], high: float, builder: Builder) -> void:
	for i in cells.size():
		var cell := cells[i]
		var taken := kind == Kind.COLOR and holders[i] != null
		if kind == Kind.COLOR:
			cell.show_swatch(PlayerColors.of(i), high)
			if taken:
				_want(holders[i], cell, builder)
			else:
				cell.show_head(null)
		else:
			_want(head_of(kind, look, i), cell, builder)
		cell.mark_state(i == chosen_of(kind, look), taken, high)


func _want(look: PlayerLook, cell: Cell, builder: Builder) -> void:
	if not visible:
		builder.want(look, 1, cell.show_head, Builder.Turn.LATER)
		return
	builder.want(look, clampi(ceili(cell.head_side() / Builder.HeadPicture.SIDE), 1, MOST_TIMES), cell.show_head)
